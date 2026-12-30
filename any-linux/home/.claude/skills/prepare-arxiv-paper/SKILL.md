---
name: prepare-arxiv-paper
description: Use this skill when asked to prepare or download an arxiv paper given an arxiv URL or arxiv ID. Trigger when the user pastes an arxiv link or says something like "prepare this paper" or gives you an arxiv ID like 2601.07372.
---

You will be given an arxiv paper URL or ID. The user might paste any of these formats:
- `https://arxiv.org/abs/2601.07372`
- `https://arxiv.org/pdf/2601.07372`
- `https://arxiv.org/html/2601.07372`
- `2601.07372` (just the ID)

### Step 1: Extract the arxiv ID

Strip the URL down to just the numeric ID (e.g. `2601.07372`). Drop any version suffix like `v1`, `v2` — fetch the latest.

### Step 2: Download the TeX source

Fetch the source (not the PDF!) from:

```
https://arxiv.org/src/{arxiv_id}
```

Save it to `~/.cache/claude/knowledge/{arxiv_id}.tar.gz`. Skip this step if the file already exists.

### Step 3: Unpack the source

Extract the archive into `~/.cache/claude/knowledge/{arxiv_id}/`.

Note: some papers are a single `.tex` file rather than a tar.gz archive. If the download isn't a valid gzip file, just save it directly as `main.tex` in that directory.

### Step 4: Locate and read the paper

Find the main `.tex` entrypoint — usually `main.tex`, `paper.tex`, or the file containing `\begin{document}`. Read it, then follow `\input{}` and `\include{}` references to read all relevant source files. Skip figures and binary assets.

### Step 5: Convert to readable markdown

The goal is to produce a **full, faithful conversion** of the paper into markdown — not a summary. The reader should be able to use this file instead of the original PDF without losing any content.

Before writing, check if the user already provided aliases or a short name in their message (e.g. "prepare this as 'cond-mem'", "save it as the memory paper"). If so, use those directly. If no aliases were given, ask the user for them — short names they'll use to refer to this paper later (e.g. "cond-mem", "that memory paper"). These get stored in the YAML frontmatter so the `read-paper` skill can find them.

Write the output to `<cwd>/claude_knowledge/paper_{tag}.md` where `<cwd>` is the user's **current working project directory** (use `pwd` to confirm it if unsure), and `{tag}` is a short descriptive slug derived from the paper topic (e.g. `conditional_memory`, `sparse_attention`). Create the `claude_knowledge/` directory if it doesn't exist. Check that the tag doesn't collide with an existing file.

#### Output format

```markdown
---
arxiv_id: "2601.07372"
title: "Full Paper Title"
authors: ["Author One", "Author Two"]
aliases: ["alias1", "alias2"]
date_prepared: "YYYY-MM-DD"
---

(full paper content follows, preserving the original structure)
```

#### Conversion rules

- **Preserve the paper's own section structure** — use the original headings, don't impose a template.
- **Include all text** — every paragraph, every footnote, every caption. Don't paraphrase or shorten.
- **Equations**: convert LaTeX math to markdown-compatible `$inline$` and `$$display$$` notation.
- **Tables**: convert to markdown tables. If a table is too complex for markdown, keep it as a LaTeX block inside a code fence.
- **Figures**: replace with a description in italics, e.g. `*[Figure 3: Architecture diagram showing the encoder-decoder pipeline with cross-attention layers]*`. Include the caption text verbatim.
- **References/bibliography**: include as a numbered list at the end, matching the paper's citation keys.
- **Appendices**: include in full.

The point is to have a complete, searchable, readable version of the paper that can be referenced in future conversations without needing to re-read the LaTeX source.

