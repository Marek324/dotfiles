# Testing the profiles

`test/run.sh` checks that each profile installs cleanly on a fresh system:
a fresh clone, `setup.sh <profile>`, then checks on the result. Run it after
moving files between profiles, changing `setup.sh`, or before trusting the
repo on a new machine. Its `omarchy` target goes further and rebuilds a whole
machine with `manifest/restore.sh`; run that after changing `restore.sh` or
the manifests' format.

```sh
test/run.sh              # all targets, one after another (~20 min)
test/run.sh host         # just the omarchy profile on this machine (~10 s)
test/run.sh ubuntu arch  # pick targets
test/run.sh omarchy      # full rebuild with restore.sh (~1 h, GBs of downloads)
test/run.sh --clean      # delete the downloaded images and logs
```

It tests the **working tree** as it is on disk, committed or not, untracked
files included (`.gitignore`d ones excluded), through a throwaway git index.
It exits non-zero if any target fails.

| Target | Profile | System |
|---|---|---|
| `host` | `omarchy` | this machine, fresh clone into an empty `$HOME` (skipped off omarchy) |
| `ubuntu` | `any-linux` | Ubuntu 24.04 cloud image |
| `fedora` | `hyprland` | latest Fedora Cloud release, found automatically |
| `arch` | `hyprland` | Arch cloud image, with the `hyprland` package installed |
| `omarchy` | `omarchy` + `restore.sh` | Arch cloud image turned into omarchy by restoring the manifests (not in `all`) |

Fedora gets no Hyprland: it is not in Fedora's repos since F43 (COPR only),
and the `hyprland` profile doesn't need it to be installed.

## What it checks

Per target (`test/check.sh`):

- the clone has oh-my-zsh inlined and no `.gitmodules`
- `setup.sh <profile>` exits 0, and the key links resolve (`.zshrc`, oh-my-zsh,
  `update-all` on omarchy, the portable `hypr/` files on hyprland)
- the `hyprland` profile links no `hyprland.lua` (that config needs omarchy)
- on omarchy, `Hyprland --verify-config` accepts `hyprland.lua`
- no dangling symlinks in `~`
- `zsh -i` starts with a clean environment, and what it prints on stderr
- a second `setup.sh` run links nothing and backs nothing up
- `any-hyprland` calls no `pacman`, `yay`, `paru` or `omarchy-*`; the known
  harmless ones in `any-linux` are listed per file

### The `omarchy` target (`test/check-restore.sh`)

`vm-omarchy-setup.sh` first gives the VM omarchy's pacman setup, copied from
this machine: its repo, pinned stable mirror and signing keys (signatures
stay checked). Because omarchy 4 is packaged and in the manifest, restoring
the manifest turns the VM into an omarchy install. Then, as `tester`: fresh
clone, `setup.sh omarchy`, and the full `manifest/restore.sh`. It checks:

- `restore.sh` exits 0 (otherwise the tail of its log is shown)
- every package in `pacman-explicit.txt` and `pacman-aur.txt` is installed
- the login shell is zsh; every uv, pipx, cargo and mise tool is installed
- the groups in `system/groups.txt`; no other machine's hardware fixes
- every user timer in the repo is enabled
- every setting in `dconf.ini` reads back; `omarchy-state/` matches
- the git themes are installed; the theme and the font are the manifest's

So `restore.sh` can run unattended, the VM (only) gives `tester`
passwordless sudo, lets `chsh` run without a password, and enables
lingering for a systemd user manager and session bus. It needs an omarchy
machine to copy the pacman setup from, about 20 GB free disk while it runs
(the `-snapshot` overlay in `/var/tmp`) and 2 GB RAM for the VM.

## Requirements

- KVM (`/dev/kvm` writable by you) and `qemu-system-x86_64`. No sudo.
- About 2 GB free disk for the three images (cached in
  `~/.cache/dotfiles-test/img`, kept between runs) and 1.3 GB free RAM per VM.
- Internet: the images, then each guest's own packages (git, zsh, ...).

## How it works

`run.sh` bundles the working tree into `repo.bundle` and serves it, with
`check.sh` and a cloud-init config, over HTTP on the host's loopback.
`run-vm.sh` boots the cloud image with `-snapshot` (nothing is written back),
and points cloud-init at that server through the SMBIOS serial
(`ds=nocloud;s=http://10.0.2.2:8000/`). In the guest, cloud-init creates the
user `tester`, installs the packages, runs `check.sh` and prints the result
on the serial console, which `run-vm.sh` collects before the VM powers off.

The Arch image's 2 GB disk is too small for Hyprland, so its VM also gets a
sparse 8 GB disk, which `bootcmd` adds to the btrfs root before packages
install.

Logs per target are in `~/.cache/dotfiles-test/`: `<target>.result` (the
check output) and `<target>.serial` (the full boot log, for when cloud-init
itself fails, e.g. a missing package).

## Last run

2026-12-30: `host`, `ubuntu`, `fedora` and `arch` pass. `omarchy` passes 17
of 18 checks: `restore.sh` rebuilds the VM in about 17 minutes, but the AUR
package `ttf-vista-fonts` fails to build, because the pinned snapshot's
`fontforge` (built 2025-12-31) still links `woff2` 1.0.2 while the snapshot
ships 1.0.3. That is outside this repo; `restore.sh` reports it and carries
on. It should clear once the snapshot gets a rebuilt `fontforge`.

The tests found and fixed: a tracked btop theme symlink pointing at
`/home/<user>`, `.zshrc` sourcing machine-only files and zoxide unguarded,
the titlebar rule loading without its plugin, the Hyprland Lua config living
in `any-hyprland` although it needs omarchy (moved to `omarchy/`), and in
`restore.sh`: no Rust toolchain before cargo builds, one failed AUR package
aborting the whole restore, a pipx library (no command) in the manifest, and
`omarchy theme set` failing outside a desktop session (no `$OMARCHY_PATH`).
