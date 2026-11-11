# Which sections a README needs

Order is roughly top to bottom. Include a section only when its condition holds.

| Section | Include when | Notes |
|---|---|---|
| Title + one-liner | Always | Descriptive, not clever. "X is a Y that does Z." |
| Demo (screenshot/GIF/terminal output) | CLI, TUI, GUI, anything visual | For a pure library, a code example is the demo. Remove it rather than keep a stale one. |
| Features | 3+ distinct capabilities the one-liner doesn't cover | Bullets with a bold name and a short concrete clause. No adjectives. |
| Requirements | Any non-obvious prerequisite | Language/tool versions, OS, system libs, services (DB, GPU, API key). |
| Install | Anyone installs it | The ecosystem's normal command first; from-source second. End with a check like `tool --version`. |
| Quick start | Almost always | Zero to working in 5 steps or fewer, with the expected output shown. |
| Usage | Libraries and tools | The 1-3 most common tasks, as copy-pasteable examples with output. Not every function. |
| Configuration | Config files, env vars or flags beyond the basics | A table: key, default, meaning. Link to the full schema if it's long. |
| How it works | Non-obvious design that users or contributors trip over | A few sentences or one diagram. Otherwise link to `docs/`. |
| Limitations / non-goals | A reader could reasonably assume it does something it doesn't | Honesty here saves issues later. |
| Project status | Experimental, unmaintained, or pre-1.0 with breaking changes | One line is enough. |
| Development | Others build, test or contribute | The build/test commands. A long version goes in CONTRIBUTING.md. |
| License | Public repos | One line plus the LICENSE file. |

## By project type

- **Small CLI or library:** title, one-liner, install, usage, license. Often under 60 lines.
- **App or tool with UI:** add a demo and requirements.
- **Research or thesis code:** what it reproduces (paper/thesis link), environment setup,
  the exact commands to reproduce the main results and the expected numbers or figures,
  data location, a citation block.
- **Config or dotfiles repo:** what it sets up and for which system, bootstrap steps, layout,
  how to add or remove things, what it deliberately doesn't manage.
- **Monorepo:** a short overview plus a table linking each package's own README.
