# Design rationale

Two concepts were weighed.

**A. Record desk.** A list on the left and a form on the right for each entity: vessels, calls, cargo, invoices.
```
| Vessels | Calls | Cargo | Invoices |
| list    | ------- record form ------- |
```
Quick to build and familiar, but it hides the thing a port actually manages: time on a small number of quays.

**B. The quay as a timeline (chosen).** Berths are lanes, time runs across, and each port call opens as a dossier with its lifecycle.
```
| nav | berth lanes ▓▓▓   ▓▓▓▓▓      |
|     | selected call · waiting list |
```
B makes conflicts visible before they are entered, gives the port call (not the vessel) the central place, and leaves one obvious next step on each dossier.

**Visual identity.** Deep harbour navy, one accent, flat cards, dense lists. Status colours are the same on the planner and elsewhere. Charts are SVG drawn by the application; the site illustrations were generated with Google Gemini 3 Pro Image through OpenRouter.

**Planner interaction.** Click a booking, then click a lane to move it, with a confirmation. Buttons shift by an hour or find a free slot. Drag and drop is not implemented.

No Hero animations and no Web Area are used.
