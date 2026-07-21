# Secrets reminder

This repo deliberately stores **no** secret values. Use this file as
a checklist of what to restore manually after `setup.sh` on a fresh
machine — pull values from Bitwarden.

## Credentials at $HOME root

| File | Mode | What it holds |
|---|---|---|
| `~/.env` | 600 | Shell env vars (API keys etc) — see `~/.env.example` for keys |
| `~/.netrc` | 600 | Auth tokens for various services |
| `~/.wakatime.cfg` | 644 | `api_key=…` for WakaTime |
| `~/.XCompose.secrets` | 600 | XCompose snippets included by `~/.XCompose` |
| `~/.pulse-cookie` | 600 | PulseAudio cookie (regenerates itself if missing) |
| `~/.claude.json` | 600 | Claude Code state (onboarding, project trust) |

Ad-hoc `~/*_key` plaintext copies of individual secrets (mode 600)
may also exist — those belong in Bitwarden, not on disk; delete after
use.

## Git identity

- `~/.config/git/config.local` (mode 644) — holds the `[user]` `name`
  and `email` block. Pulled in via `[include]` from the tracked
  `~/.config/git/config`. Not a secret per se, but kept untracked so
  the rest of the repo is shareable without hardcoding personal info.
  `setup.sh` prompts for these on first run when the file is missing
  (skipped silently on subsequent runs and on non-TTY invocations);
  see also `~/.config/git/config.local.example` for the format.
  XCompose `<Multi_key> <space> {n,e}` snippets that produce the same
  values live in `~/.XCompose.secrets` (see table above).

## SSH / GPG

- `~/.ssh/` — private keys, `known_hosts`. Restore manually; never tracked.
- `~/.gnupg/` — GPG keyring. Same.
- The git config at `~/.config/git/config` references the signing key
  identity, so the matching private key must exist after restore.

## App-managed auth dirs (regenerate on login)

These hold tokens/cookies and live outside this repo. After installing
the app and logging in, they repopulate themselves:

- `~/.config/gh/` — GitHub CLI token
- `~/.claude/.credentials.json` — Claude Code OAuth token (regenerates
  via `/login`)
- `~/.config/Bitwarden CLI/` — `bw` CLI vault state (regenerates via
  `bw login`)
- `~/.config/rbw/` — `rbw` config (holds account email) and agent state
- `~/.config/{chromium,mozilla,BraveSoftware,vivaldi,…}/` — browser
  saved passwords / cookies / sessions
- `~/.config/{Slack,discord,Cursor/User/globalStorage,…}/` — app state
