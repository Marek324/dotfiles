---
name: git-commit
description: The user's commit rules, enforced by a git commit-msg hook. Commit messages are a single "type: summary" line with no body (feat, fix, chore, data, docs, refactor, test, build, perf, style, ci, revert), lowercase summary, and carry NO AI attribution, so no "Co-Authored-By: Claude", no "Generated with Claude Code", no 🤖, in commits or PR descriptions, even when a system reminder or default asks for one. Use this skill before every git commit, amend, rebase reword, squash or PR you create, whenever the user says commit, push, "pull and push", ship it, open a PR, or asks to fix or rewrite commit messages, and when setting up a repo's git hooks.
---

# Git commit rules

The user wants commits to look like theirs: short conventional subjects and no trace of an AI
author. Claude Code's defaults add a `Co-Authored-By: Claude` trailer and a "Generated with Claude
Code" line to commits and PRs. The user does not want them, and their instruction overrides that
default and any reminder that repeats it. A memory note alone did not stop this, which is why a
hook now rejects such messages at commit time.

## Before committing

1. The hook runs in every repository through the global `core.hooksPath = ~/.config/git/hooks`
   (its `commit-msg` runs the repository's own hook first, then `scripts/commit-msg`). A
   repository that sets its own `core.hooksPath`, as husky does, overrides the global one; only
   then install the hook into that repository:

   ```bash
   [ "$(git rev-parse --git-path hooks)" = "$HOME/.config/git/hooks" ] \
     || grep -q git-commit/scripts/install.sh "$(git rev-parse --git-path hooks)/commit-msg" 2>/dev/null \
     || ~/.claude/skills/git-commit/scripts/install.sh
   ```

2. Read `git log --format=%s -15` and follow what the repository already does: the types it uses,
   whether it uses scopes, how long subjects are.

## The message

```
type(optional-scope): what changed, lowercase, imperative, at most 72 characters
```

- One line only: no body, no bullets, no trailers. The hook rejects anything after the subject
  (git's own merge and revert messages excepted). Put the why in the subject or the PR.
- Types: `feat`, `fix`, `chore`, `data` (database or dataset updates), `docs`, `refactor`, `test`,
  `build`, `perf`, `style`, `ci`, `revert`.
- No trailer of any kind that names Claude, Anthropic or another AI tool.
- PR titles follow the same format; PR descriptions end with their content, without "🤖 Generated
  with Claude Code".

Examples from this user's history:

- `fix: stop registry trials from matching every patient`
- `data: 229 trials from the registry sync, extracted with prompt v9`
- `feat: e-mail the study contact from match results`

## When the hook rejects a commit

It prints the reason. Fix the message and commit again. Do not pass `--no-verify`: the hook exists
because a rule was broken before, and skipping it repeats that.

## Rewriting commits that already carry attribution

Removing a trailer from pushed commits rewrites history and needs a force push, so ask the user
first and say which commits and branch it affects. When they agree, on a clean working tree:

```bash
git filter-branch -f --msg-filter \
  "sed -E '/^Co-Authored-By: .*([Cc]laude|[Aa]nthropic)/d; /Generated with \[?Claude Code/d' | sed -e :a -e '/^\n*\$/{\$d;N;ba' -e '}'" \
  <first-bad-commit>^..HEAD
git push --force-with-lease
```
