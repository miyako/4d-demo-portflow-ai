#!/bin/sh
# Compile, run acceptance tests on a fresh data file, then reopen that file.
# Usage: Scripts/test.sh   (override the runtime with TOOL4D=/path/to/tool4d)
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOL4D="${TOOL4D:-/Applications/4D 21.3 LTS (100719)/tool4d.app/Contents/MacOS/tool4d}"
P="$ROOT/Project/PortFlow.4DProject"
rm -f "$ROOT/Evidence/compile.json"
"$TOOL4D" --project "$P" --startup-method=DEV_Compile --dataless --skip-onstartup >/dev/null 2>&1 || true
# tool4d's exit status does not reflect the compiler result, so read the report.
python3 -c 'import json,sys
r=json.load(open(sys.argv[1]))
e=[x for x in r.get("errors",[]) if x.get("isError")]
for x in e: print(x.get("code",{}), "line", x.get("lineInFile", x.get("line")), x.get("message"))
print("compile:", "ok" if r["success"] else "FAILED (%d errors)" % len(e))
sys.exit(0 if r["success"] else 1)' "$ROOT/Evidence/compile.json"
rm -rf "$ROOT/Data/test"; mkdir -p "$ROOT/Data/test"
"$TOOL4D" --project "$P" --data "$ROOT/Data/test/test.4DD" --create-data --startup-method=TEST_Run --skip-onstartup
"$TOOL4D" --project "$P" --data "$ROOT/Data/test/test.4DD" --startup-method=TEST_Reopen --skip-onstartup
