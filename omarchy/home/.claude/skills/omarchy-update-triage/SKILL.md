---
name: omarchy-update-triage
description: Diagnose and fix a failed omarchy-update / omarchy update / update-all or pacman upgrade on this omarchy (Arch) machine. Use when an update or migration aborts, pacman reports "cannot resolve", "unable to satisfy dependency", "could not satisfy dependencies", a package pinned to an exact version (e.g. hyprland=0.56.2), "local is newer than", the "Woah partner" direct-pacman guard, "Creating snapshot failed", or an app complains it was downgraded (Firefox "older version" profile warning).
---

# Omarchy update triage

Omarchy's stable channel pins Arch to a **snapshot mirror** so Arch packages match omarchy's own
builds (some, like `omarchy-hyprland-titlebars`, depend on an exact version). Most update failures
here are that pin being broken or the system having drifted past the snapshot.

The user runs every `sudo` command. Give them the commands; never claim one ran.

## 1. Read the state (no sudo)

```bash
pacman -Q omarchy; omarchy-version-channel                  # e.g. 4.5.0-3, stable
grep -v '^#' /etc/pacman.d/mirrorlist | grep .               # expected: one omarchy mirror
cat ~/.local/share/omarchy/default/pacman/mirrorlist-stable  # what it should be
systemctl list-unit-files | grep -i reflector                # reflector.timer must not be enabled
pacman -Si <pkg> | grep -E '^(Repository|Version|Depends On)'
ls -l --time-style=full-iso /var/lib/pacman/sync/extra.db   # local db date vs the snapshot
curl -sI https://stable-mirror.omarchy.org/extra/os/x86_64/extra.db | grep -i last-modified
```

## 2. Match the failure

| Symptom | Cause | Fix |
|---|---|---|
| `cannot resolve "<pkg>=X"`, installed version newer than X | System drifted past the snapshot (rolling mirrors were in use) | Steps 3-5 |
| mirrorlist lists many `*.mirror.pkgbuild.com` / rolling mirrors | reflector (timer or a script) overwrote it | Step 3 |
| `pacman -Sy` says "up to date" right after switching mirrors | Local db is *newer* than the snapshot, so `-Sy` skips it | `-Syy` (step 4) |
| "Woah partner... direct pacman system upgrade" | Omarchy's pre-transaction guard | Prefix `sudo env OMARCHY_ALLOW_DIRECT_PACMAN=1` (only for a deliberate one-off) |
| `Creating snapshot failed.` and the update aborts | Active swapfile inside the btrfs `@` root (ETXTBSY) | `swapon --show`; swap must live only in `@swap` (`/swap/...`) |
| App refuses its profile after an update (Firefox "older version") | It was downgraded below the version that last opened the profile | Step 6; tell the user **not** to create a new profile |

## 3. Restore the pinned mirror

```bash
sudo systemctl disable --now reflector.timer
sudo cp ~/.local/share/omarchy/default/pacman/mirrorlist-stable /etc/pacman.d/mirrorlist
```

Also check nothing else rewrites it: `grep -rln reflector ~/dotfiles --exclude-dir=.git`.
(`update-all` used to; that step was removed on purpose — don't add it back.)

## 4. Resync to the snapshot

`sudo pacman -Syy` (force-refresh the databases). Plain `omarchy update` uses `-Syu`, which
**never downgrades** — it just warns "local is newer" and the exact-version pin still fails.

## 5. Downgrade to the snapshot: preview first

A `-Suu` downgrades *every* package that got ahead, often hundreds (browsers, kernel, mesa,
toolchains). **Always preview and tell the user the count and notable packages before they run it:**

```bash
pacman -Sp -uu --print-format '%n %v' | wc -l               # how many would change
pacman -Sp -uu --print-format '%n %v'                        # which (no sudo, read-only)
```

Then: `sudo env OMARCHY_ALLOW_DIRECT_PACMAN=1 pacman -Suu`, then `omarchy update` to rerun
migrations. Remind them to log out/in so Hyprland restarts on the matching version.

## 6. Bring one package back up after a downgrade

The newer build is usually still in the cache:

```bash
ls /var/cache/pacman/pkg | grep '^<pkg>-[0-9]'
pacman -Qip /var/cache/pacman/pkg/<pkg>-<ver>-x86_64.pkg.tar.zst | grep -A3 '^Depends On'
```

Reinstall it together with any library it moved past (Firefox needs the matching `nss` and
`ca-certificates-mozilla`):
`sudo env OMARCHY_ALLOW_DIRECT_PACMAN=1 pacman -U <files...>`. Later `-Syu` runs leave it alone
until the snapshot catches up.

## "Creating snapshot failed." aborts the update

`omarchy-update` first runs `omarchy-snapshot create` (snapper, config `root`, subvolume `/`). It
runs under `set -e` and only forgives exit 127, so a failed snapshot aborts everything:
pacman, migrations, AUR and the post-update hook. The usual cause is an **active swapfile inside
the btrfs `@` root**: btrfs refuses to snapshot it (`ETXTBSY`, "Text file busy"), and snapper
prints only the generic message.

- `swapon --show`: any swapfile not under `/swap/` (the `@swap` subvolume) is the culprit. Swap in
  a nested subvolume is fine, because btrfs snapshots aren't recursive.
- Reveal the hidden error: `sudo btrfs subvolume snapshot -r / /.snapshots/test` (delete it after).
- Fix: `swapoff` it, remove it and its `/etc/fstab` line, and keep swap only in `/swap/` (the
  hibernation `resume_offset` target) plus zram. This happened once already, in Aug 2026, with
  a hand-added `/swapfile`.

## After any fix

- Verify: rerun the failing step (or `pacman -Si`/`pacman -Q` the pinned package) and show the output.
- Omarchy migrations `sed -i` tracked configs; its post-update hook runs `~/dotfiles/verify.sh --fix`.
  Review with `git -C ~/dotfiles status` and commit what omarchy changed.
