# dotfiles

Personal config + reproducibility manifest. One repo, three layered
profiles: `any-linux`, `any-hyprland` (= `any-linux` + Hyprland stack),
`omarchy` (= `any-hyprland` + omarchy distro extras).

## Layout

```
dotfiles/
├── any-linux/      universal: shells, editors, terminals, TUI tools, fonts
│   └── home/       mirror of $HOME — every file here is symlinked back
├── any-hyprland/   Hyprland-stack WM configs
│   └── home/.config/{hypr,waybar,walker,mako,swayosd,...}
├── omarchy/        omarchy-distro-specific extras
│   └── home/.config/omarchy/
├── manifest/       pacman package lists + restore.sh / update-manifest.sh
├── setup.sh        idempotent symlinker, takes a profile arg
├── SECRETS.md      checklist of secret files to restore manually
└── CLAUDE.md       agent instructions for this repo
```

Each profile's `home/` subtree mirrors `$HOME`: a file at
`any-linux/home/.config/alacritty/alacritty.toml` becomes a symlink at
`~/.config/alacritty/alacritty.toml`. Profiles are layered: the
`hyprland` profile applies `any-linux` then `any-hyprland`; `omarchy`
applies all three.

## Bootstrap on a fresh machine

```sh
git clone git@github.com:Marek324/dotfiles.git ~/dotfiles
~/dotfiles/setup.sh omarchy        # or hyprland, or any-linux
~/dotfiles/manifest/restore.sh     # reinstall pacman + AUR packages
# manually restore everything in SECRETS.md
```

`setup.sh` will also `git clone git@github.com:Marek324/.oh-my-zsh.git`
into `~/.oh-my-zsh` if missing.

## Day-to-day

- Edit configs in place — `~/.zshrc`, `~/.config/alacritty/alacritty.toml`,
  etc. Each is a symlink into this repo, so changes appear in
  `git status` automatically.
- After installing/removing packages, run
  `manifest/update-manifest.sh` to refresh the package lists, then commit.
- To re-link after adding new files to a profile's `home/` tree, just
  re-run `setup.sh <profile>` — it's idempotent.
- `setup.sh --dry-run <profile>` shows what would change without
  touching the filesystem.

## omarchy updates

`omarchy-update` is safe to run at any time. The migration scripts it
runs use `sed -i`, which breaks symlinks — so this repo includes a
`post-update` hook (installed at `~/.config/omarchy/hooks/post-update`)
that calls `verify.sh --fix` automatically at the end of each update:

- de-linked configs get re-symlinked
- any genuinely-changed content is moved into the repo

After updating, review and commit:

```sh
cd ~/dotfiles
git status            # see what omarchy changed
git diff
git add -A && git commit -m "omarchy 3.6.0 → 3.7.0"
```

You can also run `verify.sh` manually any time to detect drift, or
`verify.sh --fix` to repair it.

## What's NOT in this repo

- Secrets (see `SECRETS.md`).
- `~/.oh-my-zsh/` — kept as its own fork repo; cloned by `setup.sh`.
- `~/.config/nvim/` — inlined here as a kickstart.nvim fork; the original
  upstream lives at `github.com/Marek324/kickstart.nvim` if needed.
- App state, browser profiles, IDE caches — none of it is config.
