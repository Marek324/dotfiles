---
name: deslop-prose
description: Edit prose so it stops reading like AI output, without changing its meaning or inventing facts. Covers thesis and paper text, abstracts, cover letters, e-mails, blog posts, reports and docs, in English, Czech or Slovak, including LaTeX, Typst and Markdown files. It edits prose only: in files that mix prose and code, such as Jupyter or marimo notebooks, it changes the text and leaves the code alone. Use when the user asks to deslop or de-AI a text, says it "sounds like AI", "sounds like ChatGPT" or is "too AI", wants it more human or natural, or asks for a check for AI writing patterns. Also use when they ask for new prose that must not sound AI-written. For cleaning code, comments or a diff before a commit use de-slop instead. For a paper's structure or argument use research-paper-writing, and for READMEs use good-readme.
license: MIT (adapted from stephenturner/skills deslop, see LICENSE)
---

# deslop-prose

AI prose is recognisable because it spends words on sounding important: announcing points, staging contrasts, inflating stakes.
Removing that usually makes a text shorter and plainer.
The goal is the author's own voice, not a new style and not a score on an AI detector.

## Prose only

This skill edits prose and nothing else.
In a file that mixes prose and code (a Jupyter or marimo notebook, Markdown with code blocks, an R Markdown or Quarto document), edit only the prose: Markdown cells and text, not code cells, code comments, identifiers, strings the code relies on, or program output.
Text that the code generates for a report (an f-string sentence shown in the output) counts as prose, but change only its wording and keep every placeholder and expression exactly as it is.
For code, comments and diffs use de-slop.

## Never invent specifics

Vague sentences tempt an editor to make them concrete, and a made-up number or source is far worse than a vague sentence.
Every fact, number, name, example, citation and personal experience in the result must come from the text, from the user, or from a source you opened.

When a sentence is vague, take the first option that works:

1. Use the specific point if it appears elsewhere in the text or project.
2. Delete the sentence if it says nothing.
3. Keep the claim in plain words and ask the author for the missing detail in your reply, not in the file.

> Before: "It is worth noting that augmentation significantly improved robustness, underscoring its crucial role."
>
> Good: "Augmentation improved robustness." Ask: "By how much, and on which test set?"
>
> Bad: "Augmentation raised accuracy on corrupted images by 4.2 points."

"Significantly" may be a statistical claim.
If the text reports a test, keep the word. If you can't tell, ask.

## Keep the meaning

- Keep the strength of each claim. "May reduce" must not become "reduces": a hedge that reflects real uncertainty is content, and only stacked hedges ("could potentially perhaps") are slop.
- Keep technical terms, even ones on a buzzword list. "Robust" in robust optimisation, "framework" for a software framework and "leverage" in regression are precise.
- Leave quotations, citations, labels, references, maths, code and markup exactly as they are. In LaTeX and Typst, edit only the prose around them, and keep each citation attached to the claim it supports.
- Keep the language of the text. Never translate it.
- Keep the register. A thesis stays formal, and an e-mail to a friend stays casual.

## Edit

1. Read the whole text, plus other writing by the author if it is at hand, to learn their voice and terminology.
2. Find the patterns in [references/patterns.md](references/patterns.md). Read that file before a full edit or review.
3. Fix clusters and repetition first. A single occurrence of most patterns is normal human writing, so leave it if it reads well.
4. Change as little as fixes the problem. Leave good sentences alone, including slightly awkward ones that sound like the author.
5. Compare the result with the original sentence by sentence: same claims, same certainty, same citations, nothing added. For a tracked file, use `git diff --word-diff`.

## Em dashes and semicolons

Don't use an em dash or a semicolon to extend a sentence.
When a sentence joins two thoughts that way, split it into two sentences, or join the parts with a comma or a conjunction ("and", "but", "so", "because"), whichever reads best in that place.
This applies to new text as well as edits.
Semicolons that separate items in a list are fine, and so are dashes in ranges ("pages 10–12") and compound names ("Newton–Raphson"), which are en dashes anyway.

Don't swap one tic for another.
Choose the fix for each sentence separately: replacing every em dash with a colon, or every long sentence with three short ones, is just as mechanical.

## Academic text

- Passive voice is fine where the actor is obvious or irrelevant ("images were resized to 224 × 224"). Change it only when it hides who did or claimed something.
- Follow the document's convention for "we", "I" or the impersonal form.
- Keep a roadmap paragraph if the thesis template or venue expects one, and a list of contributions or limitations if it really is a list.
- For an unsupported "studies show", ask for the source. Use paper-citations if the user wants one found, and never add a reference from memory.

## Czech and Slovak

Look for the same habits, not for translations of the English word lists.
Typical tells are calques from English ("hrá kľúčovú úlohu", "hraje klíčovou roli", "v dnešním rychle se měnícím světě"), long chains of verbal nouns, and empty openers ("je dôležité poznamenať, že", "je důležité zmínit, že").
„ “ quotes are standard typography in both languages, so keep them. Dashes are standard too, but the rule above still holds: don't use a dash to extend a sentence.
The impersonal form and the authorial plural are normal in theses.

## What to return

- **Edit, text pasted in chat:** the edited text, then at most five short bullets on what changed, then any questions for the author.
- **Edit, file:** edit it in place, then give the same short summary and questions. Don't commit.
- **Review or check only:** change nothing. List findings from most to least distracting, each with its location, the quoted text, the problem and a suggested fix. Say so if the text is already fine.
- **New text:** apply these rules while drafting and return only the text, plus questions for any facts you need.

Don't give a score or guess whether an AI wrote the text.
These patterns also appear in human writing, so they prove nothing about who wrote it.
