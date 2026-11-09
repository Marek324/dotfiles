# VM test plan (pending, no date)

As of 2026-06-23, planned but NOT yet run: a VM-based test of the dotfiles
profile split (`any-linux` ⊂ `any-hyprland` ⊂ `omarchy`) to confirm the
split is reasonable and each layer works on its target. Plan was approved
in concept; execution paused ("continue later").

**Goal:** validate `any-linux` is truly distro-portable (Ubuntu + Fedora),
`any-hyprland` works on a non-omarchy Hyprland box (expect it to surface
the omarchy leak listed under Known caveats in `CLAUDE.md`), and omarchy full stack (host is ground truth).

**Decisions locked in:**
- Real VMs via **qemu + KVM** (host has `/dev/kvm`, world-accessible, so VMs run unprivileged once qemu is installed). NOT containers.
- Use **cloud images (qcow2) + cloud-init**, not ISOs (headless, scriptable). Ubuntu 24.04 server cloudimg, Fedora Cloud Base, official Arch arch-boxes cloudimg.
- Repo mounted into guests read-only over **9p/virtfs**, clone via `file://` mount (tests committed state, no GitHub auth).
- non-omarchy Hyprland target = **Arch base + `pacman -S hyprland`**, tested with headless wlroots backend (`WLR_BACKEND=headless WLR_RENDERER=pixman`) to see if `hyprland.conf` loads without omarchy.
- omarchy = **host reference + throwaway-`$HOME` fresh-clone test** (no full graphical VM install).

**Constraints (this box):** agents have no passwordless sudo, so you must
run the one-time install themselves:
`sudo pacman -S --needed qemu-base cloud-image-utils` (optional `edk2-ovmf`).
Disk tight (~22G free, 91% used) and RAM tight (2G avail) → run VMs **one
at a time, delete each overlay before the next**.

**Phases:** (0) host fresh-clone test — needs nothing installed, can run
immediately; (1) Ubuntu VM any-linux; (2) Fedora VM any-linux; (3) Arch+Hyprland VM any-hyprland. Per-VM harness: fresh clone has oh-my-zsh present + no `.gitmodules`; `setup.sh <profile>` exits 0; symlinks resolve (`.zshrc`, `.oh-my-zsh/oh-my-zsh.sh`, `.local/bin/update-all`); `zsh -ic` sources omz without fatal; idempotent rerun (no `*.pre-dotfiles.*`); portability scan for unguarded `pacman`/`omarchy-*` calls. (A June draft harness in `/tmp` is gone; rewrite it from this list.)

**Next action when resuming:** run Phase 0; for the VM phases, install qemu first. Re-check the disk and RAM numbers above, they are from June.
