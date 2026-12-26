# PortFlow

A native 4D desktop application for the operations of a small independent port: berths, vessels, cargo manifests, shipping agents, customs, equipment and crews, port services, demurrage and invoices.

**Site:** https://miyako.github.io/4d-demo-portflow-ai/ · **Brochure:** [PDF](site/public/PortFlow-brochure.pdf) · Built from [BRIEF.md](BRIEF.md) and [INSTRUCTIONS.md](INSTRUCTIONS.md).

![Today screen](docs/screenshots/today.png)

## Features
- **Berth planner:** SVG timeline with conflict-checked booking, fit rules and slot suggestion.
- **Port-call dossier:** gated lifecycle, manifest, customs, services, resources and append-only history.
- **Billing:** dues, berthage, services, demurrage/despatch, five currencies, void and reissue.
- **Search:** combined criteria, saved searches, history, CSV export.
- **Documents:** [invoice](docs/samples/invoice.pdf), [dossier](docs/samples/port-call-dossier.pdf), [berth plan](docs/samples/berth-plan.pdf), [agent statement](docs/samples/agent-statement.pdf).
- **Personalisation:** light, dark or system; three themes; accent; density; start page.
- **External data:** Open-Meteo, Frankfurter, World Port Index (see [API notes](docs/API.md)).
- **Guided tour:** eight steps that run real operations.

| ![Planner](docs/screenshots/planner-collision.png) | ![Port call](docs/screenshots/port-call.png) |
|---|---|
| ![Billing](docs/screenshots/billing.png) | ![Dark](docs/screenshots/today-dark.png) |

## Install and launch
Requires **4D 21.3 LTS**. No plug-ins or components.

1. Clone this repository.
2. Open `Project/PortFlow.4DProject` in 4D and choose **New data file** when asked.
3. The synthetic port loads into the empty file (dated around today). Press **Guided tour**.

Existing data is never overwritten at startup. *Settings ▸ Reset demonstration data* deletes everything after confirmation.

## Test
```sh
Scripts/test.sh
```
Compiles, runs the acceptance tests on a new data file, then reopens it. Set `TOOL4D` if tool4d is elsewhere. `Scripts/capture.sh` regenerates the screenshots and PDFs with the full 4D application.

| Check | Kind | Result | Evidence |
|---|---|---|---|
| Whole-project compile | compiler | 0 errors, 0 warnings | [compile.json](Evidence/compile.json) |
| Acceptance tests, fresh data | automated, headless | 71/71 | [test-results.json](Evidence/test-results.json) |
| Reopen the same data | automated, headless | 4/4 | [reopen-results.json](Evidence/reopen-results.json) |
| Form JSON against the 4D form schema | static | 7/7 | `4dform` skill |
| Object methods, documented rules, layout audit | static | pass; one advisory on the new-call dialog's default button | `4dform` skill scripts |
| Language server diagnostics, every `.4dm` | static | pass | `4dlsp` skill |
| `FORM LOAD` of every form | headless runtime | 7/7 | [forms.json](Evidence/forms.json) |
| Catalog against `base.dtd` | static | pass | `4dcatalog` skill |
| Screens and PDFs | real runtime, driven by code | 9 screenshots, 4 PDFs | [screenshots](docs/screenshots) |
| Normal launch | real runtime | `PortFlow` window opens from `On Startup` | observed, not recorded |
| Mouse and keyboard GUI testing | — | **not performed** | |

## 4D skills used
From [miyako/skills](https://github.com/miyako/skills), `4d-skills` at commit `d58e1e6`. They were read as reference files rather than loaded as agent skills.

| Skill | Used for |
|---|---|
| `AGENTS.md` | routing between skills |
| `4dproject` | project layout, menus |
| `4dcatalog` | catalog XML, indexes, validation |
| `4dorda` | queries, saving, locking |
| `4dform` | forms, printing, list boxes, validation scripts and schema |
| `4dstartup` | opening the window |
| `4dlang` | language pitfalls (partly read) |
| `4dlsp` | code diagnostics |
| `4dcli` | tool4d options (searched, not read in full) |

`create-new-application-from-brief` was not used; the work followed [INSTRUCTIONS.md](INSTRUCTIONS.md). The first release skipped the `4dform` validation gate and truncated list columns with an ellipsis; both were corrected afterwards.

The object-method check, the form audit and the schema check can be rerun from a clone of that repository. The validator binaries (`boon`, `tool4d-lsp-stdio`, `xmllint`) were borrowed from another local project and are not included here.

## Documentation
[Domain model and schema](docs/DOMAIN.md) · [Architecture](docs/ARCHITECTURE.md) · [Design rationale](docs/DESIGN.md) · [External APIs](docs/API.md) · [User guide and walkthrough](docs/USER_GUIDE.md) · [Limitations](docs/LIMITATIONS.md)

## Limitations
The main ones: no hand-driven GUI testing; the World Port Index returned HTTP 503 throughout, so that integration is unverified; macOS only; no users or roles; no drag and drop; master data is not editable in the UI. [Full list](docs/LIMITATIONS.md).

## Tokens and work time
<!-- metrics -->
Model: Claude Sonnet 5.6 in Claude Code, one session, no subagents. Measured from the session transcript at 2026-12-26 19:09 JST.

| Tokens | Whole session |
|---|---:|
| Input, uncached | 162 |
| Input, written to cache | 418,582 |
| Input, read from cache | 17,370,690 |
| Output | 162,123 |
| **Total** | **17,951,557** |

**Work time:** about 30 minutes of agent turns, including tool runs and excluding waits for the next instruction. The session covers the OpenRouter setup, the assignment and the follow-up form fixes.

Requests made after the measurement, such as the final report, are not included.
<!-- /metrics -->

The optional OpenRouter server was not loaded in the building session. A second session replaced the site and brochure illustrations with artwork generated by Google Gemini 3 Pro Image (`google/gemini-3-pro-image`) through OpenRouter: four images, about US$0.56. The application screenshots are unchanged.

Artwork session: Claude Sonnet 5.6 in Claude Code, no subagents. Measured from its transcript at 2026-12-26 19:16 JST.

| Tokens | Artwork session |
|---|---:|
| Input, uncached | 38 |
| Input, written to cache | 91,173 |
| Input, read from cache | 1,903,650 |
| Output | 12,415 |
| **Total** | **2,007,276** |

**Work time:** about 5 minutes, including tool runs. Commit, publishing and the final report happen after the measurement and are not included.
