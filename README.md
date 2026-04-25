# dotfiles

Personal config + reproducibility manifest. One repo, three layered
profiles: `any-linux`, `any-hyprland` (= `any-linux` + Hyprland stack),
`omarchy` (= `any-hyprland` + omarchy distro extras).

> [!WARNING]
> **Not tested as a template.** This repo runs on the author's omarchy
> machine and nowhere else — forking should work but has never been
> validated on a fresh box, by anyone. Expect rough edges.
>
> Most user-facing configs live under
> [`any-linux/home/.config/`](any-linux/home/.config); the
> `any-hyprland/` and `omarchy/` profiles layer Wayland-WM and
> distro-specific extras on top.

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

## Dependencies

To run `setup.sh`:
- `bash`, `git`, GNU coreutils (`find`, `ln`, `mv`, `cmp`, `readlink`)
- An SSH key configured with your GitHub account (the submodule URL
  uses `git@github.com:…`)

To install packages with `manifest/restore.sh`:
- `pacman`, `sudo`, and `yay` (only if AUR packages are listed)

To actually use the linked configs, install the apps in
`manifest/pacman-{explicit,aur}.txt`. The `omarchy` profile additionally
assumes the omarchy distro is installed (provides `omarchy-theme-bg-set`,
`omarchy-hook`, the theme system at `~/.local/share/omarchy/`).

## External dependencies (git submodules)

| Path in repo | Symlinked to | Upstream |
|---|---|---|
| `external/oh-my-zsh` | `~/.oh-my-zsh` | `git@github.com:Marek324/.oh-my-zsh.git` |

Bumping a submodule:
```sh
git -C external/oh-my-zsh fetch && git -C external/oh-my-zsh checkout origin/master
git add external/oh-my-zsh && git commit -m "Bump oh-my-zsh"
```

## Bootstrap on a fresh machine

```sh
git clone --recurse-submodules git@github.com:Marek324/dotfiles.git ~/dotfiles
~/dotfiles/setup.sh omarchy        # or hyprland, or any-linux
~/dotfiles/manifest/restore.sh     # reinstall pacman + AUR packages
# manually restore everything in SECRETS.md
exec zsh                            # pick up the new shell setup
```

If you forgot `--recurse-submodules`, `setup.sh` will run
`git submodule update --init --recursive` for you before symlinking.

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
