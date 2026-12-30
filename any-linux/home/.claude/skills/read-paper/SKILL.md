---
name: read-paper
description: >
  Use this skill when the user references a previously prepared document by alias, short name, or title —
  whether it was prepared from arxiv (via prepare-arxiv-paper) or a local PDF (via prepare-pdf).
  Trigger when the user says things like "read the cond-mem paper", "based on that Q4 report",
  "what does the sparse attention paper say about X", "check the transformer survey", or any
  reference to a document they've prepared before. If the user seems to be referencing something
  stored in claude_knowledge, use this skill even if they don't say "paper" explicitly.
---

The user is referencing a document that was previously prepared and stored in `claude_knowledge/` inside the current working project directory. Files live there as `paper_*.md` (from arxiv) and `pdf_*.md` (from local PDFs), each with YAML frontmatter containing `title`, `aliases`, and optionally `arxiv_id` or `source`.

### Step 1: Find the document

Glob `<cwd>/claude_knowledge/*.md` (run `pwd` to get the working directory) and read the YAML frontmatter of each file. Match against the user's reference by:
- **Alias** — exact or close match to any value in the `aliases` list
- **Title** — substring or fuzzy match on the `title` field
- **arxiv ID** — if the user gave a numeric ID like `2601.07372`

**Match found** — proceed to Step 2.

**Close match** (e.g. user says "memory paper" and an alias is "cond-mem") — confirm: "Did you mean *{title}*?" If yes, add their phrasing as a new alias in the frontmatter so it matches next time, then proceed to Step 2.

**No match** — tell the user the document hasn't been prepared yet. Offer to run:
- `prepare-arxiv-paper` if they have an arxiv URL or ID
- `prepare-pdf` if they have a local PDF file

### Step 2: Read and use the document

Read the full file and use its content to answer the user's question or fulfill their task. These are complete conversions (not summaries), so you have access to all the detail from the original — cite sections or quote relevant passages when it helps.
