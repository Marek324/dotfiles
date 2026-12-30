#!/usr/bin/env bash
# Test the profiles on fresh systems. See docs/testing.md.
#
# usage: test/run.sh [host|ubuntu|fedora|arch|all ...]   (default: all)
#        test/run.sh --clean                              delete images + logs
#
#   host    omarchy profile, fresh clone into an empty $HOME on this machine
#   ubuntu  any-linux profile, Ubuntu 24.04 cloud image
#   fedora  hyprland profile, latest Fedora Cloud (Hyprland is COPR-only there)
#   arch    hyprland profile, Arch cloud image, with Hyprland installed
#   omarchy full rebuild: Arch cloud image with omarchy's repos, then
#           setup.sh omarchy + manifest/restore.sh with packages (~1 h,
#           several GB of downloads; not part of "all")
#
# Tests the working tree as it is on disk, committed or not, untracked files
# included (ignored ones excluded). The VMs need KVM and
# qemu-system-x86_64, no sudo. They run one at a time; each downloads its
# image once (about 0.6 GB) into $WORK and boots it with -snapshot.
set -u
REPO=$(cd "$(dirname "$0")/.." && pwd)
WORK=${DOTFILES_TEST_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles-test}
export WORK

if [[ ${1:-} == --clean ]]; then
  rm -rf -- "$WORK" && echo "removed $WORK"
  exit 0
fi

targets=("$@")
((${#targets[@]})) && [[ ${targets[0]} != all ]] || targets=(host ubuntu fedora arch)

mkdir -p "$WORK/www" "$WORK/img"

# Bundle the working tree as it is on disk (tracked and untracked files,
# minus .gitignore'd ones) as branch "vmtest". A throwaway index keeps the
# real one untouched.
index=$(mktemp)
trap 'rm -f "$index"' EXIT
cp "$REPO/.git/index" "$index"
GIT_INDEX_FILE=$index git -C "$REPO" add -A
tree=$(GIT_INDEX_FILE=$index git -C "$REPO" write-tree) &&
  sha=$(git -C "$REPO" commit-tree "$tree" -p HEAD -m "dotfiles test: working tree") || {
  echo "could not snapshot the working tree" >&2
  exit 1
}
git -C "$REPO" branch -f vmtest "$sha" >/dev/null
git -C "$REPO" bundle create -q "$WORK/www/repo.bundle" vmtest
git -C "$REPO" branch -D -q vmtest
cp "$REPO/test/check.sh" "$REPO/test/check-restore.sh" "$REPO/test/vm-omarchy-setup.sh" "$WORK/www/"

image() { # name url
  local file=$WORK/img/$1
  [[ -s $file ]] || { echo "downloading $1 ..."; curl -fL --progress-bar -o "$file.part" "$2" && mv "$file.part" "$file"; } || return 1
  echo "$file"
}

fedora_url() {
  local base=https://download.fedoraproject.org/pub/fedora/linux/releases
  local rel file
  rel=$(curl -fsSL "$base/" | grep -oE 'href="[0-9]+/"' | grep -oE '[0-9]+' | sort -n | tail -1)
  file=$(curl -fsSL "$base/$rel/Cloud/x86_64/images/" | grep -oE 'Fedora-Cloud-Base-Generic[^"]*\.qcow2' | head -1)
  [[ -n $rel && -n $file ]] && echo "$base/$rel/Cloud/x86_64/images/$file"
}

extra_disk() { # name [size]: a sparse disk (default 8G); bootcmd adds it to a btrfs root.
  local file=$WORK/img/$1-extra.raw
  [[ -e $file ]] || truncate -s "${2:-8G}" "$file"
  echo "$file"
}

run_host() {
  if ! command -v omarchy-version >/dev/null; then
    echo "INFO  not an omarchy machine, skipping the omarchy profile"
    return 0
  fi
  local home=$WORK/home-host
  rm -rf -- "$home" && mkdir -p "$home"
  env -i HOME="$home" USER="$USER" PATH=/usr/local/bin:/usr/bin:/bin TERM=xterm-256color \
    bash "$REPO/test/check.sh" "$WORK/www/repo.bundle" omarchy 2>&1 | tee "$WORK/host.result"
  rm -rf -- "$home"
  grep -q '^RESULT fails=0' "$WORK/host.result"
}

run_target() {
  local img
  case $1 in
    host) run_host ;;
    ubuntu)
      img=$(image ubuntu.img https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img | tail -1) &&
        "$REPO/test/run-vm.sh" ubuntu "$img" any-linux git zsh curl ;;
    fedora)
      img=$(image fedora.qcow2 "$(fedora_url)" | tail -1) &&
        EXTRA=$(extra_disk fedora) "$REPO/test/run-vm.sh" fedora "$img" hyprland git zsh ;;
    arch)
      img=$(image arch.qcow2 https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2 | tail -1) &&
        EXTRA=$(extra_disk arch) "$REPO/test/run-vm.sh" arch "$img" hyprland git zsh hyprland ;;
    omarchy)
      # omarchy's pacman setup, taken from this machine (an omarchy install):
      # its repo, pinned mirror and signing keys.
      mkdir -p "$WORK/www/omarchy"
      cp /etc/pacman.conf /etc/pacman.d/mirrorlist "$WORK/www/omarchy/" &&
        cp /usr/share/pacman/keyrings/omarchy{.gpg,-trusted,-revoked} "$WORK/www/omarchy/" || {
        echo "FAIL  needs an omarchy machine to copy pacman's omarchy setup from"; return 1; }
      img=$(image arch.qcow2 https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2 | tail -1) &&
        EXTRA=$(extra_disk omarchy 60G) MEM=${MEM:-2048} CPUS=${CPUS:-4} TIMEOUT=${TIMEOUT:-10800} \
          PKG_UPDATE=false SETUP=vm-omarchy-setup.sh CHECK=check-restore.sh "$REPO/test/run-vm.sh" omarchy "$img" omarchy ;;
    *) echo "unknown target: $1" >&2; return 2 ;;
  esac
}

if [[ " ${targets[*]} " != " host " ]]; then
  [[ -r /dev/kvm && -w /dev/kvm ]] || { echo "no access to /dev/kvm" >&2; exit 1; }
  command -v qemu-system-x86_64 >/dev/null || { echo "qemu-system-x86_64 not installed" >&2; exit 1; }
fi

declare -A status
for t in "${targets[@]}"; do
  printf '\n\033[1;34m==> %s\033[0m\n' "$t"
  if run_target "$t"; then status[$t]=PASS; else status[$t]=FAIL; fi
done

printf '\n\033[1m==> summary\033[0m (logs in %s)\n' "$WORK"
rc=0
for t in "${targets[@]}"; do
  echo "  ${status[$t]}  $t"
  [[ ${status[$t]} == PASS ]] || rc=1
done
exit $rc
