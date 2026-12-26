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
| Screens and PDFs | real runtime, driven by code | 9 screenshots, 4 PDFs | [screenshots](docs/screenshots) |
| Normal launch | real runtime | `PortFlow` window opens from `On Startup` | observed, not recorded |
| Mouse and keyboard GUI testing | — | **not performed** | |

## Documentation
[Domain model and schema](docs/DOMAIN.md) · [Architecture](docs/ARCHITECTURE.md) · [Design rationale](docs/DESIGN.md) · [External APIs](docs/API.md) · [User guide and walkthrough](docs/USER_GUIDE.md) · [Limitations](docs/LIMITATIONS.md)

## Limitations
The main ones: no hand-driven GUI testing; the World Port Index returned HTTP 503 throughout, so that integration is unverified; macOS only; no users or roles; no drag and drop; master data is not editable in the UI. [Full list](docs/LIMITATIONS.md).

## Tokens and work time
<!-- metrics -->
Model: Claude Sonnet 5.6 in Claude Code, one session, no subagents. Measured from the session transcript at 2026-12-26 18:14 JST.

| Tokens | Assignment (from 17:52 JST) | Whole session (from 17:47) |
|---|---:|---:|
| Input, uncached | 100 | 116 |
| Input, written to cache | 269,670 | 300,128 |
| Input, read from cache | 12,270,209 | 12,706,589 |
| Output | 141,649 | 145,395 |
| **Total** | **12,681,628** | **13,152,228** |

**Work time:** 22 minutes of elapsed time for the assignment (includes tool runs). The whole session also set up OpenRouter before the assignment.

Requests made after the measurement, such as the final report, are not included.
<!-- /metrics -->

The optional OpenRouter server was not loaded in the building session, so no image generation was used. All graphics are original SVG or application screenshots.
