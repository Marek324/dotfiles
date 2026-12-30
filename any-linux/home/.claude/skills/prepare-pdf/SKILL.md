---
name: prepare-pdf
description: >
  Use this skill when the user wants to prepare, extract, or save a PDF for later reference.
  Trigger when the user gives you a local PDF file path and says something like "prepare this PDF",
  "extract this paper", "save this for later", "read and store this PDF", or just drops a .pdf path.
  Also trigger when the user wants to re-read a large PDF and reference it in future conversations.
---

You will be given a path to a local PDF file. Your job is to read it fully, convert it to clean markdown, and save it to `claude_knowledge/` inside the user's **current working project directory** — not inside `~/.claude` or the skill directory. Run `pwd` if you need to confirm the working directory.

### Step 1: Read the PDF

Use the Read tool to read the PDF at the path provided. For long PDFs (more than ~10 pages), read in chunks using the `pages` parameter — start from page 1 and work through to the end. Keep track of all content as you go.

### Step 2: Extract metadata

From the PDF content, extract:
- **Title** — the document title (usually prominent on page 1)
- **Authors** — if it's a paper or report with authorship
- **Date** — publication or document date if present
- **Source** — the original file path

If any of these are absent (e.g. an internal doc with no authors), leave them as empty strings or omit them.

### Step 3: Determine aliases

If the user already provided aliases or a short name in their message (e.g. "prepare this as 'q4-report'", "save it as the transformer paper"), use those directly — don't ask again.

If no aliases were given, ask: "What short names would you like to use to refer to this document later?" (e.g. "q4-report", "transformer paper", "that ML book"). These aliases are how you'll find the document in future conversations.

### Step 4: Convert to readable markdown

Produce a **full, faithful conversion** of the PDF content — not a summary. Every section, paragraph, table, and figure caption should be present so the stored file can substitute for re-reading the PDF.

#### Conversion rules

- **Preserve structure** — use the document's own headings and section numbering, don't impose a new structure.
- **Include all text** — every paragraph, footnote, caption, appendix.
- **Tables** — convert to markdown tables. If too complex, use a code fence with the raw text.
- **Figures** — replace with an italicized description, e.g. `*[Figure 2: Bar chart comparing model accuracy across datasets]*`. Include the caption verbatim.
- **Equations** — use `$inline$` and `$$display$$` notation.
- **Page headers/footers** — skip repetitive running headers/footers; include page numbers only if they're meaningful (e.g. in a legal document).

### Step 5: Choose a tag and write the file

Pick a short descriptive slug for the filename (e.g. `transformer_survey`, `q4_2024_report`). Check that it doesn't collide with an existing file in the project's `claude_knowledge/` directory.

Write to `<cwd>/claude_knowledge/pdf_{tag}.md` (where `<cwd>` is the current working project directory). Create the directory if it doesn't exist:

```markdown
---
source: "/path/to/original.pdf"
title: "Full Document Title"
authors: ["Author One", "Author Two"]
aliases: ["alias1", "alias2"]
date_prepared: "YYYY-MM-DD"
date_published: "YYYY-MM-DD"
---

(full document content follows, preserving the original structure)
```

Tell the user where the file was saved and which aliases they can use to reference it later.
