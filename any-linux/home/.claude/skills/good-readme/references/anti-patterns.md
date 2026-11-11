# README anti-patterns

| Anti-pattern | Looks like | Fix |
|---|---|---|
| The Lie | Install commands, imports or flags that no longer exist | Drift pass against the source. Update the README in the same change as the code. |
| Pseudocode fantasy | Examples that can't run as written (`...`, made-up names) | Only copy-pasteable examples you have run. State any required setup before the block. |
| Install and pray | No prerequisites, no versions, no check step | List the requirements; end the install with `--version` or a smoke test. |
| The novel | The README duplicates the docs and buries the install step | Keep orientation in the README and link to `docs/` for depth. |
| Wall of text | Prose with no headings or code blocks | Headings, bullets, fenced code with language tags. |
| API dump | Every method listed with its signature | The 1-3 common tasks as examples; link to generated reference docs. |
| Template zombie | "Describe your project here", empty Contributing or FAQ | Fill it in or delete it. |
| TODO graveyard | "Docs coming soon" | Write it or remove it; track it in issues. |
| Orphan section | An FAQ with one question, a Roadmap with nothing in it | Remove it until there's enough to justify it. |
| Badge soup | A dozen badges above the description | None, or the few a visitor actually checks. |
| Marketing voice | "Blazing fast", "simply", "powerful", emoji headings | Plain, specific claims, with numbers only if measured. |
| Jargon gate | The opening assumes domain expertise | Plain sentence first, precise terms after. |
| The résumé | Author bio or sponsor links before the install step | Project info first; credits at the bottom. |
| Stale screenshot | A UI that no longer looks like that | Regenerate it or remove it. |
| Dependency roulette | Unpinned versions that broke later | Pin, or state the versions it was tested with. |
