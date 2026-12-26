# Limitations and deferred work

**Not verified**
- No human or synthetic mouse testing. Screenshots come from the running application driven by code through the same handlers. Clicks on the planner, confirmations, text prompts, the new-call dialog, file save dialogs and print preview were not exercised.
- The World Port Index request has never succeeded (HTTP 503); its parser is tested with a hand-written fixture.
- macOS on Apple silicon only. Windows, 4D Server and concurrent users are untested.
- Dark appearance was captured for Today and the planner only.

**Not implemented**
- Drag and drop on the planner; Hero transitions.
- Users, roles and permissions.
- A record-recent list, numeric range search, and configurable dashboards beyond two switches.
- A map: ports are a distance-sorted list.
- Editing of vessels, agents, berths, tariffs and cargo lines in the UI (they come from the seed; port calls can be registered).
- Localisation: English only.
- Time zones and daylight saving: times are port local, and the forecast is assumed to share that zone.
- One tariff family; all pricing starts in EUR.
