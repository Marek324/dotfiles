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
- **`oh-my-zsh` and `nvim/` are inlined, not submodules.** Both live as
  plain tracked files inside this repo. `external/oh-my-zsh` is symlinked
  whole into `~/.oh-my-zsh` by setup.sh (see `EXTERNAL_DIRS`); `nvim/` is
  a kickstart.nvim fork inlined as a one-time decision (see commit
  history). oh-my-zsh was de-submoduled because its "upstream" was only
  the user's own fork (`Marek324/.oh-my-zsh`), not robbyrussell's repo,
  so there were no real upstream updates to track. Its runtime cache
  (`external/oh-my-zsh/cache/*`) is gitignored, and omz auto-update is
  set to `disabled` in `.zshrc` (no git repo there to pull anymore).
  Edit oh-my-zsh files directly and commit like any other tracked file.

## Operations cheat sheet

| Goal | Command |
|---|---|
| Update everything + sync repo for committing | `update-all` |
| Apply links on this machine | `./setup.sh omarchy` |
| Preview without writing | `./setup.sh --dry-run omarchy` |
| Skip symlinking external trees (~/.oh-my-zsh) | `./setup.sh --no-clone omarchy` |
| Detect drift | `./verify.sh` |
| Repair drift (accept live state) | `./verify.sh --fix` |
| Refresh package lists | `manifest/update-manifest.sh` |
| Reinstall packages on fresh box | `manifest/restore.sh` |

## Surviving omarchy updates

`omarchy-update` runs migration scripts that `sed -i` on user configs
(e.g. `~/.config/hypr/monitors.conf`). GNU `sed -i` writes a temp file
then renames it over the target — which **replaces the symlink with a
regular file** holding the new content. Without intervention, the repo
would silently drift out of sync.

Mitigation, already wired up:

1. `omarchy/home/.config/omarchy/hooks/post-update` is a hook script
   that omarchy invokes via `omarchy-hook post-update` at the tail of
   every `omarchy-update`. The hook calls `~/dotfiles/verify.sh --fix`.
2. `verify.sh --fix` walks every tracked file and:
   - re-symlinks anything that got de-linked (sed -i is the common cause);
   - if the de-linked file's content also changed (legit migration),
     copies live → repo before re-symlinking, so the repo absorbs the
     update;
   - reports remaining drift to stderr.
3. After `omarchy-update`, the user just runs `cd ~/dotfiles && git
   status && git diff` to review what omarchy changed and commit it.

If the hook ever doesn't run (e.g. `~/dotfiles` was moved), running
`verify.sh --fix` manually does the same job.

Do **not** "protect" tracked files by chmod-ing them or refusing the
update — that fights the system manager. The model is: omarchy is the
source of truth for upstream config evolution; the repo is a record of
the user's machine state, including those updates.

## Verifying state

- `git status` from anywhere in the repo shows config drift (since live
  files are symlinks, edits to `~/.zshrc` show up here).
- A correctly-linked file: `readlink ~/.zshrc` should print
  `/home/marek/dotfiles/any-linux/home/.zshrc` (or whichever profile).
- A correctly-linked dir (rare — most dirs are real, only files inside
  are symlinks): same idea.

## Known caveats

Two known-but-deferred issues. Don't fix them on your own — surface
them only if the user is touching the relevant area.

1. **`omarchy/.../current/theme/*` is tracked but is really runtime
   state.** `omarchy-theme-set` does `rm -rf current/theme/` then
   re-populates it from the chosen theme's source dir. After a theme
   switch, all ~21 files in `current/theme/` are regular files (not
   symlinks) holding the new theme's content. `verify.sh --fix` absorbs
   them into the repo cleanly (its "accept live" policy), but it
   produces noisy commits on every theme change. The right cleanup is
   to untrack `current/theme/` (and likely `current/theme.name`)
   entirely and let omarchy own that dir at runtime. Not yet done.

2. **`any-hyprland/` profile leaks omarchy.** Several configs under
   `any-hyprland/home/.config/{hypr,waybar,walker,mako,...}` use
   `source = ~/.config/omarchy/current/theme/<file>` directives, so
   they only fully work when the omarchy profile is also applied. The
   "any-hyprland" name promises portability the contents don't yet
   deliver. The fix is to either move those configs to `omarchy/` or
   refactor the `source` lines to use a non-omarchy fallback. The user
   has acknowledged this is fine for now (they're not running plain
   Hyprland on another machine).

## What the repo is **not**

- Not a chezmoi/yadm-style templated dotfiles manager. No `{{ if … }}`
  templating. Conditional behavior happens at runtime in shell rcs.
- Not a backup of every dotfile in `$HOME`. App state, browser
  profiles, secret stores, IDE caches are deliberately left out.
- Not the source of `~/.config/nvim/.git` — that remains a separate repo
  with its own upstream. (`~/.oh-my-zsh` is no longer a separate repo; it
  is inlined here — see the pitfalls section.)
