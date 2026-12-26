# User guide and acceptance walkthrough

## Screens
| Screen | What you do there |
|---|---|
| Today | Read exceptions and arrivals; click an occupancy bar to see those calls |
| Berth planner | Select a booking or waiting vessel, click a lane to move it, or find a free slot |
| Port calls | Move a call through its lifecycle; manifest, customs, services, resources, history; dossier PDF |
| Search | Combine text, kind, status, berth and arrival dates; save; export CSV |
| Billing | Preview, print, settle, void and reissue invoices; agent statement; laytime exposure |
| Settings | Appearance, theme, accent, density, start page, currency; refresh external data; reset demo |

⌘1–⌘6 switch screens.

## Reproduce the main scenario
Use a new data file. **Guided tour** performs these steps with "Do it for me".

1. **Today** shows the Calder Meridian (PC-DEMO1) with no berth.
2. **Planner:** select it in *Waiting for a berth*; click North Quay 1 at its requested time. *Expected:* refused, naming the conflicting vessels.
3. **Find a free slot**, confirm. *Expected:* booked, status Scheduled.
4. **Port calls:** move to Arrived, then try Berthed. *Expected:* blocked until customs releases the arrival declaration (and, from the button, until the booked time: move the booking or use the tour, which records the booked time).
5. **Customs tab:** Release; then berth. See the History tab.
6. Move to Working and add nothing else. *Expected on Completed:* blocked if cargo or services are open.
7. **Billing:** select an issued invoice, **Void**, give a reason, **Reissue**. *Expected:* version 2 naming the old number.
8. Quit and reopen the data file. *Expected:* everything as left.

The automated version of this scenario, including departure and demurrage, is [TEST_Scenarios](../Project/Sources/Methods/TEST_Scenarios.4dm).
