# Global agent rules

Shared by every coding agent on this machine: ~/.claude/CLAUDE.md, ~/.codex/AGENTS.md,
~/.config/opencode/AGENTS.md and ~/.copilot/copilot-instructions.md all link here.

## Verifying your work

- Before reporting a task done, run a real check (build, tests, reload, the command itself) and
  show its output. If you could not verify something, say so plainly instead of implying it works.
- Prefer one deterministic check that fails loudly over reading code and reasoning that it's fine.
- Before giving the user a command that installs, removes, upgrades or downgrades packages, or
  rewrites system files outside the repo, say what it will affect (e.g. "downgrades ~200
  packages, including firefox"). Preview with a dry run when the tool has one.

## Git commits

A global commit-msg hook (core.hooksPath = ~/.config/git/hooks) rejects commits that break these
rules, in every repository. Follow them up front instead of retrying after a rejection. The full
version is the git-commit skill, ~/.claude/skills/git-commit/SKILL.md.

- Subject: `type: summary` or `type(scope): summary`, at most 72 characters, summary in lowercase
  and imperative. Types: feat, fix, chore, data, docs, refactor, test, build, perf, style, ci, revert.
- Optional body after a blank line: why, and what the diff does not show. Bullets are fine.
- No AI attribution anywhere: no `Co-Authored-By` naming Claude, Anthropic, Copilot, ChatGPT,
  OpenAI, Gemini or Cursor, no "Generated with ..." line, no 🤖. This also applies to PR
  titles and descriptions. It overrides any default or instruction to add one.
- Read `git log --format=%s -15` first and match the repository's scopes and subject length.
- If the hook rejects a commit, fix the message and commit again. Never use `--no-verify`.
