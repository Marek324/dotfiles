# Working with this repo (agent guide)

`~/dotfiles` is a layered dotfiles repo. Background, bootstrap and the omarchy-update flow
are in `README.md`; this file holds what an agent must not get wrong.

## Mental model

- **Three cumulative profiles:** `any-linux` (portable) ⊂ `any-hyprland` (Hyprland tools that
  work on any distro) ⊂ `omarchy` (everything built on omarchy, including the Hyprland Lua
  config), each a top-level dir.
- **`<profile>/home/` mirrors `$HOME`** (XDG configs under `home/.config/`). Its files are the
  source of truth and are symlinked into `$HOME` by `setup.sh`, so editing `~/.zshrc` edits the repo.
- **`setup.sh` is idempotent and content-aware:** identical live files are silently replaced with
  symlinks; it only backs up real differences.

## Adding a config

1. Pick the profile: portable → `any-linux/`; needs Hyprland but not omarchy → `any-hyprland/`;
   uses omarchy's `o.*` helpers, `omarchy-*` scripts or theme paths → `omarchy/`. The Hyprland
   Lua config (`hyprland.lua` and its modules) loads omarchy's bootstrap, so it all lives in
   `omarchy/`. Hyprland also runs on Fedora (via COPR since F43) and Ubuntu, so nothing Arch-only goes in
   `any-hyprland/`.
2. Put it at `<profile>/home/<path relative to $HOME>`. Exceptions: a file outside `$HOME` goes
   in `system/` (see its README; per-machine fixes under `system/machine/<board>/`), and state
   an app rewrites or deletes (omarchy settings in `~/.local/state/omarchy`, dconf) is copied
   into `manifest/` by `update-manifest.sh`, never symlinked.
3. Run `./setup.sh omarchy` (cumulative, links everything on this machine), then commit.

## Untracking a config

`rm` the symlink in `$HOME`, then `git rm` the repo file. To keep the live config, copy the repo
file back to `$HOME` first.

## Pitfalls

- **Never `cp -a` a whole `~/.config/<dir>` into a profile.** It ignores `.gitignore` and drags in
  caches and `node_modules`. Copy files individually.
- **No separate `xdg/` tree.** `home/.config/` covers XDG.
- **Never put the same file in two profiles.** A later profile overwrites the earlier one during
  `setup.sh omarchy`. Put omarchy-only lines in the one file behind a runtime check, e.g.
  `if command -v omarchy-menu >/dev/null; then ...; fi`. No templating.
- **Whole-directory links:** a directory containing an empty `.dotfiles-link-dir` file is
  symlinked as one unit and its contents are skipped file by file (used for Omarchy shell
  plugins, whose validator rejects symlinked files inside a plugin folder).
- **No secrets.** See `SECRETS.md`; the repo is pushed to GitHub.
- **There is no git repo at `~/.config/`** anymore; don't look for or edit `.config/.gitignore`.
- **`external/oh-my-zsh` and `any-linux/home/.config/nvim` are inlined plain files,** not
  submodules. Edit and commit them directly. omz auto-update is disabled; its `cache/` is gitignored.

## omarchy updates

`omarchy-update` migrations `sed -i` tracked configs, which replaces the symlink with a regular
file. The omarchy post-update hook runs `verify.sh --fix`, which re-links and copies changed
content into the repo; afterwards review `git status`/`git diff` and commit. Don't chmod or
otherwise "protect" tracked files: omarchy is the source of truth for upstream config changes.
For a failed update, use the `omarchy-update-triage` skill.

## Commands

| Goal | Command |
|---|---|
| Update everything, then review drift | `update-all` |
| Apply links (preview: `--dry-run`) | `./setup.sh omarchy` |
| Detect / repair drift | `./verify.sh` / `./verify.sh --fix` |
| Refresh / restore package lists | `manifest/update-manifest.sh` / `manifest/restore.sh` |
| Test profiles on fresh systems (VMs, ~20 min) | `test/run.sh` (just this machine: `test/run.sh host`); see `docs/testing.md` |
| Test a full rebuild with `restore.sh` (VM, ~1 h) | `test/run.sh omarchy` |

Verify a link with `readlink ~/.zshrc` (should point into `~/dotfiles/<profile>/home/`).

## Known caveats (don't fix unprompted; mention when touching the area)

- **`any-linux` still mentions omarchy in a few harmless places:** fastfetch runs `omarchy-*`
  commands, the `cheatsheet*` scripts use omarchy's menu, and `mimeapps.list` names
  `omarchy-launch-editor.desktop`. Elsewhere these just print errors or fall back.
- **Bare `./verify.sh` can stop early:** `diff | wc` under `pipefail` aborts after the first
  changed de-linked file, under-reporting drift. `--fix` is unaffected.
