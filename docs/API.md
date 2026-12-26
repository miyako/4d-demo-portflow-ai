# External information

All requests use `4D.HTTPRequest` with a 20 s timeout, from [Feeds.4dm](../Project/Sources/Classes/Feeds.4dm). Each dataset is replaced inside a transaction, so a failure keeps the previous cache. Records store the request URL and retrieval time. No key is needed, and no business rule depends on a service.

| Source | Used for | Live result on 26 Dec 2026 |
|---|---|---|
| [Open-Meteo](https://open-meteo.com/) forecast and marine | Wind, gusts, visibility, waves; gust warnings | 120 hours stored |
| [Frankfurter](https://frankfurter.dev/) | EUR rates for invoicing | 5 rates stored |
| [NGA World Port Index](https://msi.nga.mil/Publications/WPI) | Port list with distance from the home port | **Failed: HTTP 503** |

Because the World Port Index never answered, its parser is tested only against a [hand-written fixture](../Resources/fixtures/wpi_handwritten.json) that follows the expected field names. Treat that integration as unverified.

The Open-Meteo and Frankfurter parser tests use saved real responses in `Resources/fixtures`. A new data file starts with sample exchange rates from 24 December 2026, labelled as bundled. Forecast data is non-commercial-use under Open-Meteo's free terms; check them before operational use.
