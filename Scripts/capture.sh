#!/bin/sh
# Runs PortFlow in the full 4D application to make live API calls, sample PDFs and screenshots.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${FOURD_APP:-/Applications/4D 21.3 LTS (100719)/4D.app}"
mkdir -p "$ROOT/Data/capture"; find "$ROOT/Data/capture" -mindepth 1 -delete
rm -f "$ROOT/Evidence/capture-errors.log" "$ROOT"/docs/screenshots/*.png
open -n -a "$APP" --args --project "$ROOT/Project/PortFlow.4DProject" --data "$ROOT/Data/capture/data.4DD" --create-data --skip-onstartup --startup-method=DEV_Capture
for i in $(seq 1 45); do sleep 4; [ -f "$ROOT/docs/screenshots/planner-dark.png" ] && break; done
sleep 4; ls "$ROOT/docs/screenshots"
if [ -f "$ROOT/Evidence/capture-errors.log" ]; then echo ERRORS; cut -c1-300 "$ROOT/Evidence/capture-errors.log" | sort | uniq -c; fi
