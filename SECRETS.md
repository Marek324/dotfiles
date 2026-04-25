# Secrets reminder

This repo deliberately stores **no** secret values. Use this file as
a checklist of what to restore manually after `setup.sh` on a fresh
machine — pull values from 1Password (or wherever you keep them).

## Credentials at $HOME root

| File | Mode | What it holds |
|---|---|---|
| `~/.netrc` | 600 | Auth tokens for various services |
| `~/.wakatime.cfg` | 644 | `api_key=…` for WakaTime |
| `~/.XCompose.secrets` | 600 | XCompose snippets included by `~/.XCompose` |
| `~/.pulse-cookie` | 600 | PulseAudio cookie (regenerates itself if missing) |
| `~/.claude.json` | 600 | Claude Code session/auth state |

## Loose API keys at $HOME root

These should ideally move into 1Password and be referenced via
environment variables, but currently exist as plain files:

- `~/git_key`
- `~/wandb_key`
- `~/win_key`
- `~/wsl_key`

## SSH / GPG

- `~/.ssh/` — private keys, `known_hosts`. Restore manually; never tracked.
- `~/.gnupg/` — GPG keyring. Same.
- The git config at `~/.config/git/config` references the signing key
  identity, so the matching private key must exist after restore.

## App-managed auth dirs (regenerate on login)

These hold tokens/cookies and live outside this repo. After installing
the app and logging in, they repopulate themselves:

- `~/.config/gh/` — GitHub CLI token
- `~/.config/1Password/` — 1Password keychain
- `~/.config/{chromium,mozilla,BraveSoftware,vivaldi,…}/` — browser
  saved passwords / cookies / sessions
- `~/.config/{Slack,discord,Cursor/User/globalStorage,…}/` — app state

## External repos

`setup.sh` will `git clone` these on a fresh machine if missing. Make
sure your SSH key is in place beforehand or the clones will fail:

- `git@github.com:Marek324/.oh-my-zsh.git` → `~/.oh-my-zsh`
