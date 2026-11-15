# Working with this repo (agent guide)

`~/dotfiles` is a layered dotfiles repo. Background, bootstrap and the omarchy-update flow
are in `README.md`; this file holds what an agent must not get wrong.

## Mental model

- **Three cumulative profiles:** `any-linux` (portable) ⊂ `any-hyprland` (Hyprland stack) ⊂
  `omarchy` (omarchy-distro extras), each a top-level dir.
- **`<profile>/home/` mirrors `$HOME`** (XDG configs under `home/.config/`). Its files are the
  source of truth and are symlinked into `$HOME` by `setup.sh`, so editing `~/.zshrc` edits the repo.
- **`setup.sh` is idempotent and content-aware:** identical live files are silently replaced with
  symlinks; it only backs up real differences.

## Adding a config

1. Pick the profile: portable → `any-linux/`; needs Hyprland/Wayland tiling → `any-hyprland/`;
   omarchy paths or scripts → `omarchy/`.
2. Put it at `<profile>/home/<path relative to $HOME>`.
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

Verify a link with `readlink ~/.zshrc` (should point into `~/dotfiles/<profile>/home/`).

## Known caveats (don't fix unprompted; mention when touching the area)

- **`any-hyprland` is not portable yet.** Its Hyprland Lua config is built on omarchy's `o.*`/`hl`
  framework and theme paths, so it only fully works with the omarchy profile. Accepted for now.
- **Bare `./verify.sh` can stop early:** `diff | wc` under `pipefail` aborts after the first
  changed de-linked file, under-reporting drift. `--fix` is unaffected.
