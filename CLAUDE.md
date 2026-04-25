# Working with this repo (agent guide)

You are working inside `~/dotfiles`, a layered dotfiles repo. Before
making changes, read this file and `README.md`. The architecture has a
few non-obvious invariants — violate them and the live system breaks.

## Mental model

- **Three profiles, cumulative.** `any-linux` (universal) ⊂ `hyprland`
  (adds Hyprland stack) ⊂ `omarchy` (adds omarchy-distro extras). Each
  profile lives under its own top-level subdirectory.
- **Each profile contains a `home/` subtree** whose paths mirror `$HOME`.
  `any-linux/home/.zshrc` → `~/.zshrc`. `any-hyprland/home/.config/hypr/hyprland.conf`
  → `~/.config/hypr/hyprland.conf`. There is **no** separate `xdg/` tree;
  XDG configs live under `home/.config/...`.
- **Files in `home/` are the source of truth.** They are symlinked into
  `$HOME` by `setup.sh`. Editing the symlink at `~/.zshrc` edits the file
  in this repo (because the symlink resolves through). Either path is
  fine to edit.
- **`setup.sh` is idempotent and content-aware.** Re-running it never
  creates spurious backups: if the live target already has identical
  bytes, it's silently replaced with a symlink (no `.pre-dotfiles` files
  litter the system).

## When the user asks to add a config

1. Decide which profile the file belongs to:
   - Generic, distro-portable → `any-linux/`
   - Requires Hyprland or the Wayland-tiling stack → `any-hyprland/`
   - Specific to omarchy distro paths/scripts → `omarchy/`
2. Place the file at the correct path under that profile's `home/`
   subtree, mirroring its `$HOME` location.
3. Run `./setup.sh <profile>` (typically `omarchy` on this machine, since
   it's cumulative and links everything).
4. Commit.

## When the user asks to stop tracking a config

1. `rm` the symlink at `$HOME/<path>` (this only removes the link, not
   the file in the repo).
2. `rm` (or `git rm`) the file under `<profile>/home/<path>`.
3. If the user wants to keep the live config, copy the file back from
   the repo to `$HOME` *before* the second step. Or just leave the
   symlink-resolved file in place and only remove it from the repo.

## Common pitfalls — don't do these

- **Do not `cp -a` from `~/.config/<dir>` into a profile.** `cp -a`
  ignores `.gitignore` and will drag in `node_modules`, caches, etc.
  Use targeted copies, or move files individually.
- **Do not introduce a separate `xdg/` tree.** The single `home/`
  pattern handles XDG via `home/.config/...`. Splitting them
  complicates `setup.sh` for no benefit.
- **Do not put the same file in multiple profiles.** Profiles are
  cumulative; a duplicate in `omarchy/home/.zshrc` would overwrite the
  one from `any-linux/home/.zshrc` during `setup.sh omarchy`. If the
  zshrc needs omarchy-specific lines, add a conditional block to the
  one `any-linux/home/.zshrc`:
  `if command -v omarchy-menu >/dev/null; then ...; fi`.
- **Do not commit secrets.** See `SECRETS.md` for the exclusion list.
  The repo is intended to be pushable to GitHub.
- **Do not edit `.config/.gitignore` or look for it.** The repo
  previously lived at `~/.config/.git`; that has been migrated. There
  is no git repo at `~/.config/` anymore.
- **Do not inline external repos that have an upstream.** `oh-my-zsh`
  is intentionally cloned separately by `setup.sh` (see
  `EXTERNAL_REPOS` in `setup.sh`) so upstream sync remains possible.
  `nvim/` is inlined as a one-time decision documented in
  `any-linux/home/.config/nvim/README.md` (it's a kickstart.nvim fork).

## Operations cheat sheet

| Goal | Command |
|---|---|
| Apply links on this machine | `./setup.sh omarchy` |
| Preview without writing | `./setup.sh --dry-run omarchy` |
| Skip cloning oh-my-zsh | `./setup.sh --no-clone omarchy` |
| Refresh package lists | `manifest/update-manifest.sh` |
| Reinstall packages on fresh box | `manifest/restore.sh` |

## Verifying state

- `git status` from anywhere in the repo shows config drift (since live
  files are symlinks, edits to `~/.zshrc` show up here).
- A correctly-linked file: `readlink ~/.zshrc` should print
  `/home/marek/dotfiles/any-linux/home/.zshrc` (or whichever profile).
- A correctly-linked dir (rare — most dirs are real, only files inside
  are symlinks): same idea.

## What the repo is **not**

- Not a chezmoi/yadm-style templated dotfiles manager. No `{{ if … }}`
  templating. Conditional behavior happens at runtime in shell rcs.
- Not a backup of every dotfile in `$HOME`. App state, browser
  profiles, secret stores, IDE caches are deliberately left out.
- Not the source of `~/.config/nvim/.git` or `~/.oh-my-zsh/.git` —
  those remain separate repos with their own upstreams.
