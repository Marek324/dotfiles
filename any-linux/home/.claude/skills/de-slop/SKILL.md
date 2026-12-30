---
name: de-slop
description: Remove AI-generated artifacts from changed code before committing or opening a PR — restating comments, vague filler TODOs, bloated docstrings on trivial functions, stray planning markdown (NOTES.md, PLAN.md…), mock-heavy tests, and uncited claims. Scans the diff, lists numbered findings, and only edits what the user selects. Use this whenever the user says "de-slop", "clean up slop", "remove AI artifacts", "clean before commit", "tidy this up before I push", asks to strip unnecessary comments/TODOs/docstrings from their changes, or wants a pre-PR cleanup pass — even if they don't use the word "slop".
metadata:
  mcpmarket-version: 1.0.0
  local-changes: LLM-only workflow (desloppify CLI removed); scans uncommitted changes too
---
# De-Slop

AI assistants over-produce: comments that narrate the next line, TODOs that
promise nothing, docstrings longer than the function. This skill removes that
overproduction from a change set before it ships, without touching anything the
user didn't approve.

See [EXAMPLES.md](./EXAMPLES.md) for ❌/✅ pairs for each category below.

## 1. Determine what to scan

Only look at code the user is about to ship, not the whole repository —
pre-existing code is out of scope unless they ask for it.

- **Default:** everything that differs from the base branch, *including
  uncommitted and untracked work* (the usual case is "clean before commit",
  where nothing is committed yet).
- **Branch given:** compare against that branch.
- **Path given:** restrict to that path.

```bash
BASE=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')
BASE=${BASE:-$(git rev-parse --verify -q main >/dev/null && echo main || echo master)}

git diff --name-only --relative "$(git merge-base "$BASE" HEAD)"  # committed + uncommitted changes vs base
git ls-files --others --exclude-standard                # new untracked files
```

If HEAD *is* the base branch, the merge-base is HEAD itself, so this reduces to
the working-tree changes — which is what you want.

When judging a finding, look at the diff hunks (`git diff <merge-base> -- <file>`),
so you flag lines this change introduced rather than old code around them.

## 2. Scan for slop (read only — change nothing yet)

### A. Stray planning markdown
Flag for deletion: new/changed files named `NOTES.md`, `PLAN.md`,
`ARCHITECTURE.md`, `THOUGHTS.md`, `IDEAS.md`, `SCRATCH.md`, `TEMP.md`, `TODO.md`
(case-insensitive). Never flag `README*`, `CONTRIBUTING.md`, `CHANGELOG.md`,
anything under `docs/`, or markdown with an evident project purpose.

### B. Redundant comments
A comment directly above code that restates what the code plainly does and
adds no *why*, invariant, or workaround. Keep comments that explain intent,
non-obvious constraints, or reference external behavior.

### C. Filler TODOs
Vague, non-actionable TODOs such as `TODO: Add error handling`,
`TODO: Consider edge cases`, `TODO: Might need optimization`. Keep TODOs that
name a concrete follow-up (ticket, decision, external dependency).

### D. Excessive docstrings
A trivial function (≤5 lines of code) with a docstring of >3 lines that mostly
restates the signature. Suggest a one-liner or removal. Don't touch docstrings
that document real behavior, edge cases, or a public API contract.

### E. Mock-heavy tests (flag only)
Test functions with more than 3 `@patch`/mock setups that end up asserting on
the mocks instead of real behavior. Never edit or delete tests — flag them.

### F. Uncited claims (flag only)
"Studies show", "research indicates", "X% of users", or specific performance
numbers in comments/docs with no source or benchmark.

Match the codebase: if the surrounding, human-written code is comment-dense or
uses long docstrings by convention, that's the house style, not slop.

## 3. Present numbered findings

Separate **actions** (delete/remove/simplify) from **flags** (manual review).
Show ±3 lines of context for code findings.

```
Scanned 6 changed files, found 5 items

Actions
[1] NOTES.md (45 lines)            → DELETE stray planning file
[2] src/user.py:23-28              → REMOVE 3 redundant comments
[3] src/api.py:15-25               → SIMPLIFY docstring on get_name()
[4] src/utils.py:42                → REMOVE filler TODO "Add error handling"

Flags (review manually)
[5] tests/test_user.py:50-70       → mock-heavy (5 patches)

Select: numbers (1 2 4), a range (1-3), 'all' (actions only), or 'none'
```

Then stop and wait for the user's selection. `all` never includes flags.

## 4. Apply the selection

- Deletions: `git rm <file>` if tracked, otherwise `rm` — confirm first if
  more than 5 files or more than 50 lines total would go.
- Code cleanup: edit in place, preserving indentation and surrounding blank
  lines; show a short before/after for each edit.
- Flags: list path and line range for the user to look at; change nothing.

## 5. Report

```
Cleaned: 1 file deleted, 3 comments removed, 1 docstring simplified,
         1 TODO removed (−58 lines)
Flagged: tests/test_user.py:50-70 (mock-heavy)

Next: review `git diff`, run the project's tests, then commit.
```

Don't commit — leave that to the user.

## Safety rules

1. Never modify `README*`, `CONTRIBUTING.md`, `CHANGELOG.md`, `docs/**`, or
   test files (tests are flag-only).
2. When unsure whether something is slop, flag it instead of changing it.
3. Change only what the user selected.
