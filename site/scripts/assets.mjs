// Copies the screenshots and sample PDFs produced by the running 4D application into the site.
import { cpSync, mkdirSync } from "node:fs";
for (const [from, to] of [["../docs/screenshots", "public/shots"], ["../docs/samples", "public/samples"]]) {
  mkdirSync(to, { recursive: true });
  cpSync(from, to, { recursive: true });
}
