---
name: paper-citations
description: Add, verify, audit, and format academic citations for research papers and theses (ML/CV/NLP venues with author-year style, and ČSN ISO 690:2022 numeric style as required by FIT BUT and similar Czech/European institutions). Use this skill whenever the user is adding new citations, OR reviewing, auditing, sanity-checking, or fixing existing citations, BibTeX entries, references, or bibliography in a paper or thesis draft, even if they don't explicitly say "citation" (e.g., "add a reference for X", "is this paper cited correctly", "check my bib file", "are these references real", "audit the related work", "format my bachelor thesis bibliography"). Critical: requires verifying entries against the live internet rather than generating or trusting them from memory, since LLMs frequently hallucinate plausible-but-wrong citation details and existing drafts often contain stale, wrong, or fabricated entries.
---

# Paper Citations

## Overview

This skill governs how citations are added, verified, and formatted in academic papers and theses — both ML/CV/NLP venues using author-year style and Czech/European institutions (notably FIT BUT) using ČSN ISO 690:2022 numeric style. It applies in two directions:

1. **Authoring**: when the user is drafting prose and needs citations inserted, formatted, or expanded.
2. **Review / audit**: when the user wants existing citations or an existing `.bib` file checked for correctness, consistency, fabrication, or missing references.

The same core rule applies in both directions, because in either case the failure mode is the same: a citation that *looks* correct but is wrong. Citation *style* varies between venues, but the duty to verify against primary sources does not — see "Citation Style: Detect Before You Edit" for how the two styles diverge mechanically.

## Core Rule

**check the internet first to ensure the bibtext entry is correct. Don't make up the citations from memory.**

LLMs are very good at producing citation entries that *look* right, in the sense that the authors plausibly work in the area, the venue and year are plausible, and the title sounds like something they would write. This is exactly what makes hallucinated citations dangerous: they survive a casual review and only break when a reviewer or reader actually tries to find the paper. Treat every BibTeX entry as suspect until verified against an authoritative source. This applies whether you produced the entry yourself, the user provided it, or it was already in the draft, since past drafting sessions (by humans or LLMs) may have left fabricated entries behind.

### Verification workflow

For every citation:

1. Search for the paper on the open web (Google Scholar, Semantic Scholar, arXiv, the venue's proceedings page, the authors' personal pages, dblp).
2. Confirm: title, full author list and order, year, venue, page numbers (if applicable), arXiv ID, and DOI.
3. Pull the BibTeX from the authoritative source (Google Scholar's "Cite" button, ACL Anthology, dblp, or the publisher's page) rather than rewriting it by hand.
4. If the paper exists *only* on arXiv, use the arXiv entry but note that. If it exists in both arXiv and a peer-reviewed venue, prefer the peer-reviewed version (see "BibTeX hygiene" below).
5. If a paper cannot be found after a focused search, do not invent it. Tell the user the citation could not be verified and ask for a pointer.

### Red flags suggesting hallucination

Stop and re-verify if any of these appear in a candidate citation:

1. The title combines two real subfields in a way that sounds like a paper but you cannot locate it.
2. Author names are plausible but the combination is unusual or unverifiable.
3. The venue is mismatched with the topic (e.g., a pure NLP paper at SIGGRAPH).
4. The year predates a technique the paper supposedly uses.
5. The page numbers or volume look fabricated, or the DOI does not resolve.

## Citation Style: Detect Before You Edit

Two citation styles dominate the work this skill is used for, and they look different enough that applying the wrong one will be obvious to a reader. Always detect the style *before* writing or rewriting any citation, and surface the detected style to the user when in doubt.

### The two styles

1. **Author-year (ML/CV/NLP venues).** Citations appear inline as `(Ho et al., 2020)` or `Ho et al. (2020)`, driven by `\citep` / `\citet` from `natbib` or equivalents. Bibliography is typically ordered alphabetically by author. Used by NeurIPS, ICML, ICLR, CVPR, ECCV, ACL, EMNLP, and most arXiv preprints in these areas.
2. **Numeric ČSN ISO 690:2022 (FIT BUT theses and similar).** Citations appear as serial numbers in square brackets, e.g., `The SMTP protocol is specified in RFC 5321 [1].` Bibliography is **alphabetically ordered** at the end of the document, with each entry tagged with its serial number. Required by FIT BUT bachelor's, master's, and doctoral theses, and by many Czech/European institutions following ISO 690. Reference: https://www.fit.vut.cz/study/theses/citations/.en

### How to detect the style

Look at concrete signals in this order:

1. **The `.tex` source.** `\citep`, `\citet`, `\citeauthor` → author-year. Plain `\cite{key}` rendering as `[1]` → numeric. Document classes like `\documentclass{fitthesis}`, `\documentclass{vutthesis}`, or any class with `BUT`/`VUT`/`FIT` in the name → numeric ISO 690.
2. **The bibliography style.** `\bibliographystyle{plainnat}` / `abbrvnat` / `unsrtnat` / `iclr2024` → author-year. `\bibliographystyle{czechiso}` / `iso690` / `plain` / `unsrt` in a thesis context → numeric.
3. **Existing `.bib` entries.** Presence of a `cited = "yyyy-mm-dd"` field on web entries strongly indicates ISO 690 / FIT BUT. Presence of `@Webpage` or `@Website` (capitalized this way) is also an ISO 690 cue.
4. **Ask the user** if the signals conflict or the project is fresh. A one-line question is cheaper than rewriting half a bibliography in the wrong style.

### What changes between the styles

The verification workflow, the duty to avoid fabrication, the red flags, and the audit categories are **style-independent** — they apply equally to both. What changes is mostly mechanical:

- The `\cite*` form and the rendered marker.
- Whether `cited = "yyyy-mm-dd"` is required on electronic sources (ISO 690: yes; author-year: usually no).
- Which BibTeX record types are idiomatic (see "ISO 690:2022 / FIT BUT specifics" below).
- Section conventions around grammar (only author-year has the `\citep` vs. `\citet` distinction; numeric style sidesteps it).

When in mixed-mode work (e.g., a paper migrated from arXiv to a thesis chapter), pick one style for the whole document and convert consistently rather than leaving both forms side by side.

## Review / Audit Workflow

Use this workflow when the user wants existing citations or a `.bib` file checked rather than new ones added. The goal is to catch fabricated entries, broken metadata, missing citations, and placement errors *before* a reviewer does.

### Step 1: Inventory

1. List every `\cite*` key used in the `.tex` source.
2. List every entry in the `.bib` file.
3. Diff the two:
   - Keys cited but missing from `.bib` → broken references.
   - Keys in `.bib` but never cited → dead entries (often a sign of cut-and-paste from an unrelated draft, occasionally a sign of self-plagiarism risk).

### Step 2: Per-entry verification

For every entry actually used in the paper, run the verification workflow above. Do not skip entries on the assumption that "the user added this one, so it's probably fine" — most fabricated citations in a draft were added confidently. Concretely, for each entry:

1. Search for the title (in quotes) on the open web.
2. Confirm the authors, year, and venue match.
3. If the `.bib` entry says CVPR/NeurIPS/ICML/ACL but the paper only appears on arXiv, flag it: the venue may be wrong, or the arXiv version may have been promoted to a venue under a different title.
4. If the title cannot be located after a focused search, mark the entry as **unverified — likely fabricated** and surface it to the user.

### Step 3: Placement audit

Citations can be technically correct but used in the wrong place. Check:

1. **Unsupported claims.** Claims about prior work or empirical numbers that have no citation. Flag these.
2. **Misattributed claims.** A claim cited to paper A that actually belongs to paper B. This usually shows up as a mismatch between what the cited paper actually proves and what the sentence says it proves. When auditing, be willing to skim the cited paper's abstract to confirm.
3. **Wrong citation command.** In author-year style, `\citep` where the sentence grammar requires `\citet`, or vice versa. In numeric style, sentences whose grammar relies on the bracket `[N]` being a noun phrase ("[3] proposed ...") should be rewritten with the author name in prose.
4. **Missing strongest competitor.** If the related work omits a paper that an informed reviewer would expect to see, flag it.
5. **Stacked citations.** `[1, 2, 3, 4, 5, 6]` blocks are a smell; audit whether they hide a real argument.

### Step 4: BibTeX hygiene audit

See "BibTeX hygiene" below. In a review pass, focus on:

1. Duplicate entries with different keys.
2. Mixed key conventions, which usually mean entries came from many sources without normalization.
3. arXiv entries that have since been published in a peer-reviewed venue — these should be upgraded.
4. Junk fields and broken LaTeX in titles.

### Step 5: Report

Return a structured audit report (see "Output Contract" below). Distinguish clearly between:

1. **Fabricated / unverifiable** — must be removed or replaced.
2. **Wrong** — real paper but wrong metadata (year, venue, author order).
3. **Misplaced** — right paper, wrong sentence or wrong `\cite*` form.
4. **Missing** — claim with no citation.
5. **Stylistic** — stacked citations, abstract citations, dead entries.

Do not silently rewrite the `.bib` file during a review. The user should see what changed and why.

## When to Cite

Cite when a claim is not the paper's own contribution and is not common knowledge in the field:

1. **Prior methods you compare against or build on.** Cite at first mention and again at the comparison table or first use in the method section.
2. **Datasets, benchmarks, and metrics.** Cite the original paper that introduced them, not a survey.
3. **Standard backbones, architectures, losses, and pretrained models.** Cite the canonical source even if "everyone knows" it.
4. **Empirical claims about prior work** (e.g., "Method X struggles on small objects"). The reader should be able to trace the claim back.
5. **Quantitative numbers reported from other papers.** Always cite the source of any number not produced by your own experiments.

Do not cite for:

1. Textbook-level common knowledge (e.g., the chain rule, softmax).
2. Your own contributions, framed as such.
3. Standard mathematical notation or definitions.

## How to Cite

### Parenthetical vs. textual (author-year style)

Two patterns dominate in author-year style; pick the one that matches the sentence's grammar:

1. **Parenthetical** (`\citep`, `\cite` in some styles): the citation is a side reference, not a noun. Use when the cited work is supporting evidence, not the subject of the sentence.
   *Example:* "Recent diffusion models achieve strong sample quality (Ho et al., 2020; Song et al., 2021)."
2. **Textual** (`\citet`): the cited work is the grammatical subject or object of the sentence. Use when you are talking *about* the work.
   *Example:* "Ho et al. (2020) introduced denoising diffusion probabilistic models."

A common mistake is using `\citep` when the sentence reads "(Ho et al., 2020) introduced ..." — the parenthesized group cannot serve as a subject. Fix to `\citet`.

### Numeric style (ISO 690 / FIT BUT)

Numeric style sidesteps the parenthetical-vs-textual distinction: the bracketed number `[N]` is never the grammatical subject. Write the sentence so the *author name* (when needed) is in plain text and the bracket trails as a reference marker.

*Example (reference as side note):* "The SMTP protocol is specified in RFC 5321 [1]."
*Example (author as subject):* "Ho et al. [3] introduced denoising diffusion probabilistic models." — author name in prose, number after.

Avoid sentences whose grammar depends on what's inside the brackets, e.g., "[3] introduced ..." reads badly because the marker is not a noun phrase. Rewrite with the author name in prose.

### Stacked citations

Long stacks like `[1, 2, 3, 4, 5, 6]` are a Related Work smell. They signal a citation dump rather than an argument. Prefer:

1. Two or three of the most representative works, with the rest folded into a survey citation if one exists.
2. Splitting the stack across sentences that distinguish the works ("Early approaches ... Later, ...").

### Citation density

A reasonable density is one to three citations per claim that needs support, not per sentence. If a paragraph has more citations than substantive prose, you are summarizing the literature rather than positioning your work.

## Section-Specific Conventions

1. **Abstract.** Most venues discourage citations in the abstract. Avoid them unless a single anchor reference is unavoidable, and even then prefer a short descriptive phrase.
2. **Introduction.** Cite densely enough to establish context, but every citation should support a specific claim, not decorate the prose.
3. **Related Work.** Every claim about a prior method must be citable. Group works by mechanism, not by year. Do not omit your strongest competitor; reviewers notice.
4. **Method.** Cite inherited components (backbones, losses, training schedules) the first time they appear so the contrast with your novelty is unambiguous.
5. **Experiments.** Cite baseline papers at first comparison and at the first results table. Cite the source of every dataset, every metric, and every reported number that is not your own.
6. **Conclusion.** Citations are usually unnecessary. If you find yourself adding one, the claim probably belongs earlier.

## BibTeX Hygiene

1. **Prefer the peer-reviewed venue over arXiv** when both exist. Reviewers read this as a signal of care.
2. **Use the canonical author name spelling** the author uses in published work. Be careful with diacritics, hyphens, and middle initials.
3. **Use one consistent key style** across the bib file (e.g., `lastnameYearKeyword`). Mixed styles are a sign of cut-and-paste from many sources.
4. **Strip junk fields** (Mendeley/Zotero exports often add `abstract`, `keywords`, `mendeley-tags`). Keep author, title, year, venue, pages, volume, doi, and url where applicable.
5. **Escape special characters** in titles (`{LaTeX}`, `{GAN}`) so casing survives bibstyle processing.
6. **One entry per work.** Audit for duplicate entries that differ only in key or capitalization, which create silent inconsistencies in the rendered bibliography.

## ISO 690:2022 / FIT BUT Specifics

When the detected style is numeric ČSN ISO 690:2022 (typically a FIT BUT bachelor's, master's, or doctoral thesis), apply these rules in addition to the general hygiene rules above. Authoritative reference: https://www.fit.vut.cz/study/theses/citations/.en

### Bibliography ordering

Citations in the bibliography are **alphabetical** by the first author's surname (not order of appearance). For names with diacritics, use the BibTeX `key` element to force the intended ordering when needed.

### Record types

The thesis template recognizes a richer-than-default set of BibTeX record types. Pick the one that most precisely matches the source — using `@misc` as a fallback hides the source type from the rendered bibliography.

| Record type | Use for |
|---|---|
| `@Article` | Article in a periodical (journal, magazine) |
| `@Book` | Monographic publication |
| `@Booklet` | Brochure, short standalone work without a publisher |
| `@Proceedings` | Whole conference proceedings volume |
| `@InProceedings` / `@Conference` | A single paper inside conference proceedings |
| `@InCollection` | A chapter inside an edited collection |
| `@InBook` | A section/chapter inside a single-author book |
| `@Manual` | Manual, documentation, technical report (informal) |
| `@TechReport` | Formally numbered technical report |
| `@Unpublished` | Unpublished material (drafts, preprints not on arXiv) |
| `@BachelorsThesis` | Bachelor's thesis |
| `@MastersThesis` | Master's thesis |
| `@PhdThesis` | Doctoral dissertation |
| `@Thesis` | Academic work where degree level is unspecified |
| `@Webpage` | A single page within a domain |
| `@Website` | An entire web domain |

Note the capitalization (`@Webpage`, `@Website`, `@PhdThesis`) — the FIT thesis template uses these forms. BibTeX itself is case-insensitive in record type names, but matching the template's convention makes the file easier to scan.

### Required fields per record type (essentials)

These are the fields a reader needs to locate the source. Add more when available, but never omit these:

- **`@Article`** — `author`, `title`, `journal`, `year`, `volume`, `number`, `pages`. Add `doi` and `issn` when available.
- **`@Book`** — `author` (or `editor`), `title`, `publisher`, `address` (place), `year`, `edition` if not first, `isbn`.
- **`@InProceedings` / `@Conference`** — `author`, `title`, `booktitle` (proceedings title), `editor`, `publisher`, `address`, `year`, `pages`, `isbn` or `issn`.
- **`@InCollection`** — `author`, `title`, `booktitle`, `editor`, `publisher`, `address`, `year`, `pages`, `isbn`.
- **`@BachelorsThesis` / `@MastersThesis` / `@PhdThesis` / `@Thesis`** — `author`, `title`, `school` (institution), `year`, `address`, `pages` (count), `supervisor`, `url`. Cite the version actually consulted.
- **`@TechReport`** — `author`, `title`, `institution`, `address`, `year`, `number` (report number), `type` if non-standard.
- **`@Webpage` / `@Website`** — `author` (organisation if no person), `title`, `howpublished` or `organization`, `year`, `url`, **`cited`**, optionally `note` for navigation path. See electronic sources below.

If a field genuinely does not exist for the source (e.g., a journal article with no ISBN), omit it rather than padding with placeholders.

### Electronic sources: the `cited` field

ISO 690 requires every electronic source to record the date it was last consulted, since web content can change. The FIT BUT template expects this as the `cited` field with the format `"yyyy-mm-dd"`:

```bibtex
@Webpage{rfc5321,
  author = {{Internet Engineering Task Force}},
  title = {{RFC 5321: Simple Mail Transfer Protocol}},
  year = {2008},
  url = {https://datatracker.ietf.org/doc/html/rfc5321},
  cited = {2020-02-12}
}
```

Use today's date when adding a new entry. When auditing, do **not** invent a `cited` date for an entry that is missing one — flag it for the user, since they need to actually re-verify the URL still resolves before stamping it.

### Common ISO 690 audit findings

In addition to the general audit categories, watch for these in numeric-style work:

1. **`@misc` overuse.** Almost every `@misc` entry in a thesis can be retyped as `@Webpage`, `@TechReport`, or `@Manual`. The rendered bibliography is more informative.
2. **Missing `cited` field on URLs.** Any entry with a `url` but no `cited` is a finding.
3. **`@inproceedings` lacking `editor` / `address` / `publisher`.** Proceedings entries pulled from arXiv often miss these — add them from dblp or the publisher's page.
4. **English-language entries in a Czech thesis (or vice versa).** ISO 690 does not require a single language, but the formatting of edition, place, and publisher conventions should be consistent within an entry.
5. **Bibliography ordered by appearance instead of alphabetically.** A clear template misconfiguration; check `\bibliographystyle` and the order in which entries land in the rendered PDF.

## Anonymization (Double-Blind)

For double-blind submissions:

1. Cite your own prior work in the third person, with no language that reveals authorship ("we previously showed" → "prior work showed").
2. Do not cite anonymous preprints of the current submission.
3. Do not link to a code repository, project page, or social media post that identifies the authors. Use anonymous mirrors if the venue allows.

## Checklist Before Submission

1. Every BibTeX entry has been verified against an authoritative source on the web within the last revision pass.
2. No citation key appears in the `.tex` source without a matching entry in the `.bib` file, and vice versa.
3. Every quantitative number imported from another paper has its citation at the point of use.
4. Every dataset, benchmark, and pretrained model is cited.
5. The strongest direct competitor is cited and discussed, not buried.
6. **Author-year style:** no `\citep` is used where the sentence grammar requires `\citet` (or vice versa). **Numeric style:** no sentence relies on a `[N]` marker as a noun phrase, and every electronic source has a `cited = "yyyy-mm-dd"` field.
7. The abstract is free of unnecessary citations.
8. For double-blind: no self-identifying citation, link, or phrasing remains.
9. **Numeric / ISO 690 style only:** the bibliography is alphabetically ordered, BibTeX record types are specific (no fallback `@misc` where `@Webpage`/`@TechReport`/`@Manual` fits), and every URL has a verified `cited` date from this revision pass.

## Output Contract

### Authoring mode (add / fix)

When asked to add or fix citations, return:

1. The detected (or assumed) citation style — author-year vs. numeric ISO 690 — so the user can correct you before you commit to BibTeX form.
2. The verified BibTeX entries, with a one-line note per entry stating the source consulted (e.g., "verified via ACL Anthology" or "verified via arXiv 2106.09685"). For numeric style, include `cited = "yyyy-mm-dd"` on every entry with a `url`.
3. The exact insertions to make in the `.tex` source, with surrounding context so the placement is unambiguous. Use `\citep` / `\citet` for author-year and `\cite{key}` (rendered as `[N]`) for numeric.
4. A short list of any citations that could not be verified and the question to ask the user about each.

### Review / audit mode

When asked to review, check, or audit existing citations, return a structured report with these sections (omit a section only if it is genuinely empty):

1. **Fabricated / unverifiable** — citation key, what it claims, what was searched for, why it appears wrong. These are blockers.
2. **Wrong metadata** — citation key, the field that is wrong (year / venue / author order / page numbers), and the correct value with source.
3. **Misplaced or wrong-form** — citation key, the file and line, the issue (e.g., `\citep` used as sentence subject), and the fix.
4. **Missing citations** — the claim, the file and line, and one or two suggested references with verified BibTeX.
5. **`.bib` hygiene** — duplicates, dead entries, mixed key conventions, arXiv entries upgradeable to a published venue.
6. **Summary** — counts per category and a recommendation on whether the bibliography is submission-ready.

Do not silently rewrite the user's `.bib` file or `.tex` source during a review. Surface the findings, then let the user decide what to apply.
