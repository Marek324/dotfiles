---
name: good-readme
description: Write, improve, or audit a project's README.md, keeping it short, accurate and checked against the real code. Use when the user asks for a README, asks to fix/update/review/tighten one, or asks whether it is still correct. Also use, without being asked, right after you change something a README documents (rename or remove a command, flag, function, config key, env var, install step or file path), to check the README for drift and offer a fix. Not for full docs sites, API reference generation, CHANGELOGs, or repo metadata like topics.
license: MIT (adapted from adewale/good-readme, see LICENSE)
---

# good-readme

A README is the front door: in 30 seconds a reader should know what this is, whether it's for them, and how to get it running.
Every section has to earn its place.
The user reads TL;DRs, not essays, so short and scannable beats complete.
A README that lies is worse than none, so accuracy comes before polish.

## Style

- **One sentence per line.** Put a line break at the end of every sentence and never inside one, however long the sentence gets. Don't hard-wrap at 80 or 100 columns. Diffs then show which sentence changed, and reflowing never rewrites a whole paragraph. Paragraphs are still separated by a blank line. List items stay one item per line. When you edit an existing README that hard-wraps, convert the parts you touch.
- Lead with one plain sentence: "X is a Y that does Z." No slogans, no "blazing fast", no "simply", no emoji in headings.
- Show, don't tell: a working command or snippet beats a paragraph describing it.
- Only the sections this project needs (see [sections.md](references/sections.md)). A small tool often needs just: description, install, usage, license.
- Badges: none, or a few that answer a real question (CI status, version, license).
- Link to `docs/` for depth instead of copying it in. No API dumps, no TODO lists, no empty template sections.
- Say what it doesn't do and its known limitations if a reader could reasonably assume otherwise.
- Match the ecosystem's conventions (the install command people expect, the manifest's real package name).
- Rough length: a small project fits on one screen; even a big one rarely needs more than ~200 lines before linking out.

[anti-patterns.md](references/anti-patterns.md) lists the common failures with one-line fixes.
Read it when auditing.

## Source beats memory

Everything factual in a README (package name, install command, imports, functions, CLI commands and flags, config keys, env vars, versions, paths) must come from the current source or manifests, not from the old README or model memory.
Before naming a symbol, find its definition: the manifest (`package.json` `bin`/`exports`, `pyproject.toml` `[project.scripts]`, `Cargo.toml`, `dune-project`, `go.mod`), public export files, the CLI argument parser, the config schema.
A grep hit in a comment or test doesn't count.

If the source doesn't show what replaced a removed thing, say so and ask.
Don't invent an alias, wrapper, flag or benchmark number to make the README read smoothly.

## Write a new README

1. Read the code and manifests. Build a short facts list: name, what it does, entrypoints, install method, required runtime/tool versions, the 1-3 most common uses.
2. If the audience or main use isn't clear from the code, ask one question: "Who is this for, and what's the one thing they should get from it?"
3. Draft: title, one-line description, install, quick start (zero to working in 5 steps or fewer, with the expected output), usage examples, then only the sections the project needs.
4. Verify (below), then show the draft.

## Improve or audit an existing README

1. Read the README and the code.
2. **Drift pass:** list every documented import, symbol, command, flag, config key, env var and path. Check each against its definition. Classify mismatches as renamed, removed, moved, changed signature, or undocumented.
3. Report before rewriting, briefly: the drift table (README says / source says / evidence file), then the top structural or style problems. Skip the 100-point rubric and scores; the user wants the findings.
4. Fix in order: factual errors, missing essentials (install, quick start), structure, then trimming. Prefer deleting padding over adding sections.
5. Verify, then show the diff.

## After a code change (drift nudge)

When you have just renamed or removed something user-facing, grep the README (and `docs/`) for the old name.
If it's documented, tell the user in one line what's now stale and offer the fix, or include it in the same change if they asked for a complete change.
Don't rewrite unrelated parts of the README while you're there.

## Verify for real

Don't call a README done because it reads well.
Run its instructions and show the output:

- Run the quick start and usage examples as written, from a clean state where you can: a fresh clone or `git worktree` in the scratchpad, a new venv or opam switch, `--help` for every documented command and flag, and an import check for every documented import.
- Commands that would change the system (global installs, `sudo`, package upgrades, deploys) stay unrun. Use a dry run if the tool has one, and say what you didn't run.
- Compare real output to what the README claims, including the expected output you wrote.
- End with a short list of what was verified and what wasn't. Don't imply that an unchecked step works.
