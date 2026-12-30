# Secrets reminder

This repo deliberately stores **no** secret values. Use this file as
a checklist of what to restore manually after `setup.sh` on a fresh
machine — pull values from Bitwarden.

## Credentials at $HOME root

| File | Mode | What it holds | Template |
|---|---|---|---|
| `~/.env` | 600 | Shell env vars (API keys etc) | `~/.env.example` |
| `~/.netrc` | 600 | Auth tokens for various services | `~/.netrc.example` |
| `~/.wakatime.cfg` | 644 | `api_key=…` for WakaTime | `~/.wakatime.cfg.example` |
| `~/.XCompose.secrets` | 600 | XCompose snippets included by `~/.XCompose` | `~/.XCompose.secrets.example` |
| `~/.config/git/config.local` | 644 | git `user.name` / `user.email` (see below) | `~/.config/git/config.local.example` |
| `~/.pulse-cookie` | 600 | PulseAudio cookie (regenerates itself if missing) | none |
| `~/.claude.json` | 600 | Claude Code state (onboarding, project trust) | none, recreated on first run |

The templates are linked into `$HOME` by `setup.sh`. Copy each one, fill in
the values, and set the mode:

```sh
cp ~/.env.example ~/.env && chmod 600 ~/.env
cp ~/.netrc.example ~/.netrc && chmod 600 ~/.netrc
cp ~/.wakatime.cfg.example ~/.wakatime.cfg
cp ~/.XCompose.secrets.example ~/.XCompose.secrets && chmod 600 ~/.XCompose.secrets
```

When you add a key or entry to one of these files, add a placeholder for it
to its template too.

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
- `~/.config/{Slack,discord,…}/` — app state
- `~/.codex/auth.json` — Codex CLI sign-in (regenerates via `codex login`)
- `~/.local/share/opencode/auth.json` — OpenCode provider keys (via
  `opencode auth login`)
- `~/.local/state/omarchy/agent-accounts/` — omarchy's per-account sign-ins
  for Claude, Codex and the other agents (via the agents panel)
- `~/.config/Claude/` — Claude Desktop session and state (sign in again)
- `~/.composio/` — Composio CLI session (via `composio login`)
- `~/.local/share/keyrings/` — GNOME keyring, which holds app passwords
  such as Claude Desktop's (`--password-store=gnome-libsecret`). Restore
  from a backup or let apps re-save them after signing in.

## Guard rails in the repo

- `.gitignore` lists every secret file above under `**/home/…`, so one
  copied into a profile by mistake stays untracked. Patterns need the
  leading `**/`: a bare `home/…` is anchored to the repo root and matches
  nothing.
- History was scanned with gitleaks on 2026-12-30: no secrets outside
  `external/oh-my-zsh`, whose hits are upstream example values.
