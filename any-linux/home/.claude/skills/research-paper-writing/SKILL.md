---
name: research-paper-writing
description: Improve academic paper writing quality for ML/CV/NLP-style papers with clear section structure, paragraph flow, and reviewer-facing presentation. Use when drafting or revising Abstract, Introduction, Related Work, Method, Experiments, or Conclusion; polishing figures/tables; checking claim-support alignment; or performing self-review before submission.
---
# Research Paper Writing

## Overview

Use this skill to rewrite a research paper into a reviewer-friendly, high-clarity draft.
Prioritize first-impression quality (figures/tables/layout), logical flow, and evidence-backed claims.

## Core Workflow

1. Clarify the paper story before sentence-level edits.
2. Use section-specific guidance in `references/`.
3. Rewrite paragraph-by-paragraph with one message per paragraph.
4. Run reverse outlining after writing each section.
5. Check every major claim in Abstract/Introduction against experimental evidence.
6. Run final-paper adversarial review with `references/paper-review.md`.
7. For any citation work (adding, verifying, auditing, or fixing references and BibTeX), defer to the `paper-citations` skill instead of handling citations inline. See "Citations" below.

## Global Principles

1. Keep one paragraph for one message only.
2. State the paragraph message in the first sentence.
3. Make nouns self-contained; define new terms before reusing them.
4. Maintain sentence-to-sentence flow (cause, contrast, consequence, or refinement).
5. Iterate with adversarial self-review: read as a skeptical reviewer.
6. Treat visual quality as core content, not decoration.
7. Use a clean teaser and pipeline figure.
8. Use readable, minimal-ink tables.
9. Keep formatting consistent and tidy.

## Prose Style Constraints

These constraints override default LLM phrasing tendencies. Apply them to any prose drafted or revised through this skill.

1. **Never use em-dashes (—) or en-dashes (–) as sentence punctuation.** This includes `--` and `---` in LaTeX or Typst source. They are a recognizable LLM tell and read as filler in academic writing. For an aside in the middle of a sentence (`a -- c -- b`), use commas: `a, c, b`. For a single dash, use a comma or colon, or split the sentence. Hyphens in compound modifiers (e.g., `state-of-the-art`), en-dashes in ranges and paired terms (e.g., `2–4`, `bid–ask spread`), and dashes a required template prints itself (e.g., IEEE `Abstract—`) are unaffected.
2. **Never use a semicolon to break a sentence.** Split it into two sentences instead. Do not swap the semicolon for a bare comma (comma splice). If splitting hides the logical relation, add a transition word or join the clauses with a conjunction. This also applies to abstracts, captions, table cells, and footnotes. Semicolons remain acceptable only inside a list where the items themselves contain commas and a comma separator would be ambiguous. Code and math syntax are unaffected.
3. **Check both rules before finalizing.** Search the source for `—`, `–`, `--`, and `;`, and check the rendered text too, because Typst and LaTeX turn `--` and `---` into dashes.

Why these rules matter: both patterns let a sentence run long while hiding the logical join between ideas. Splitting forces an explicit transition word (cause, contrast, refinement) so reviewers can follow the argument without reconstructing it.

## Paragraph Clarity Check (Important)

Use this quick test whenever the user asks whether a paragraph "flows" or is clear.

1. Read as an external reader:
   - Does this paragraph have one explicit message?
   - Does the first sentence state what this paragraph will do?
   - Are all key nouns/terms readable without hidden context?
   - Does each sentence connect to the previous one with a clear relation (cause, contrast, consequence, refinement, example)?
2. Run reverse outlining for the current section:
   - Write down thesis/main claim.
   - Write down each paragraph topic sentence.
   - Write down the evidence/explanation points under each paragraph.
   - Check mapping: topic sentence -> thesis, and evidence -> topic sentence.
   - Revise or remove any paragraph that cannot be mapped cleanly.
3. If flow is still weak, add temporary section headers and explicit transition phrases during revision, then remove unnecessary headers before finalizing.

Source reference for this check:

- `references/does-my-writing-flow-source.md`

## Section Guides

Load only the needed section file:

- Introduction: `references/introduction.md`
- Abstract: `references/abstract.md`
- Related Work: `references/related-work.md`
- Method: `references/method.md`
- Experiments: `references/experiments.md`
- Conclusion: `references/conclusion.md`
- Paper review (Paper Rview): `references/paper-review.md`
- Paragraph clarity source: `references/does-my-writing-flow-source.md`
- Example bank index: `references/examples/index.md`
- Citations / BibTeX / references: invoke the `paper-citations` skill (separate skill, see "Citations" below).

## Citations

This skill does not cover citation handling itself. Whenever the work involves adding, verifying, auditing, fixing, or formatting citations, BibTeX entries, or the bibliography, invoke the `paper-citations` skill and follow its guidance. This applies in both directions:

1. **While drafting** (e.g., writing Related Work, citing baselines in Experiments, supporting a claim in the Introduction): hand citation creation to `paper-citations` so entries are verified against the open web rather than written from memory.
2. **While reviewing or auditing** (e.g., the user asks "are these citations real", "check my bib file", or you spot suspicious entries during an adversarial review): hand the audit to `paper-citations`.

The reason this work belongs in a separate skill is that fabricated citations are the single most damaging failure mode in LLM-assisted paper writing, and the discipline required (always verify against an authoritative source, never trust a memory-generated entry) is strict enough that mixing it into general writing guidance dilutes it.

## Paper Review Core Points

Use `references/paper-review.md` for the full checklist and workflow.

1. Add an end-of-draft self-review question list in five dimensions:
   - contribution,
   - writing clarity,
   - experimental strength,
   - evaluation completeness,
   - method design soundness.
2. Treat claim-evidence alignment as a hard constraint, especially for Abstract and Introduction.
3. Perform adversarial writing: review as a skeptical reviewer and resolve every high-risk question.
4. Revise until major rejection risks are explicitly addressed.

## Execution Rules

1. Build a mini-outline before drafting prose.
2. For each subsection, explicitly include motivation, design, and technical advantage when applicable.
3. Avoid writing style that looks like incremental patching of a naive baseline.
4. Keep terminology stable across the full paper.
5. If a claim cannot be supported by results, weaken or remove the claim.
6. Before finalizing, append and answer a five-dimension self-review question list, then revise the paper based on unresolved items.
7. Do not load all section references (Introduction/Abstract/Related Work/Method/Experiments/Conclusion) at once; load only the specific section guide needed for the current edit target.
8. Do not handle citations, BibTeX, or bibliography work inline. Invoke the `paper-citations` skill for any citation adding, verification, auditing, or formatting, and follow the rule that BibTeX entries must be verified against the open web rather than produced from memory.

## Output Contract

When asked to rewrite or draft sections, return:

1. A compact section outline (3-7 bullets).
2. Revised paragraphs with explicit paragraph roles (opening/challenge/method/advantage/evidence/limitation).
3. A short self-review checklist covering clarity, flow, terminology consistency, unsupported claims, and missing evidence.
4. A claim-evidence map for each major claim in the revised text using `Claim: ... | Evidence: ... | Status: supported/needs evidence`.
