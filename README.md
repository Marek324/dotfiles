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

To install packages with `manifest/restore.sh`:
- `pacman`, `sudo`, and `yay` (only if AUR packages are listed)

To actually use the linked configs, install the apps in
`manifest/pacman-{explicit,aur}.txt`. The `omarchy` profile additionally
assumes the omarchy distro is installed (provides `omarchy-theme-bg-set`,
`omarchy-hook`, the theme system at `~/.local/share/omarchy/`).

## Inlined external trees

| Path in repo | Linked to | Notes |
|---|---|---|
| `external/oh-my-zsh` | `~/.oh-my-zsh` (whole dir, via `EXTERNAL_DIRS` in `setup.sh`) | Was a submodule of the author's own fork, with no real upstream to track. omz auto-update is disabled in `.zshrc`; `cache/` is gitignored. |
| `any-linux/home/.config/nvim` | `~/.config/nvim/*` | A kickstart.nvim fork, inlined once. Original: `github.com/Marek324/kickstart.nvim`. |

Both are plain tracked files: edit and commit them like anything else.

## Bootstrap on a fresh machine

```sh
git clone git@github.com:Marek324/dotfiles.git ~/dotfiles
~/dotfiles/setup.sh omarchy        # or hyprland, or any-linux
~/dotfiles/manifest/restore.sh     # reinstall pacman + AUR packages
# manually restore everything in SECRETS.md
exec zsh                            # pick up the new shell setup
```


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

Why this is needed: GNU `sed -i` writes a temp file and renames it over the
target, which **replaces the symlink with a regular file** holding the new
content. `verify.sh --fix` re-links anything de-linked and, when the content
also changed (a real migration), copies live → repo first so the repo absorbs
the update. If the hook ever doesn't run (e.g. `~/dotfiles` moved), run it by
hand. Don't "protect" tracked files with chmod: omarchy owns upstream config
evolution, and the repo records the machine's state including those updates.

If an update itself fails (dependency errors, a pinned package, a broken
mirror), the `omarchy-update-triage` agent skill has the procedure.

## What's NOT in this repo

- Secrets (see `SECRETS.md`).
- App state, browser profiles, secret stores, IDE caches — none of it is config.
- Not a templated manager (chezmoi/yadm style): no `{{ if … }}`. Conditional
  behaviour happens at runtime in shell rc files.
