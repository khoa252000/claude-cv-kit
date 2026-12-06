#!/usr/bin/env bash
# Render a CV HTML file to an A4 PDF, then verify it (valid PDF, page count, extractable text).
# Usage: render.sh path/to/cv.html [out.pdf] [--max-pages N]
# Engines tried in order: $CHROME, Google Chrome, Microsoft Edge, Chromium, Brave (macOS + Windows paths), Playwright (npx).
# On Windows without Git Bash/Python, use render.ps1 instead.
set -euo pipefail
SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
[ $# -ge 1 ] || { echo "usage: render.sh cv.html [out.pdf] [--max-pages N]"; exit 2; }
in="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; shift
out="${in%.html}.pdf"; max_pages=2
while [ $# -gt 0 ]; do
  case "$1" in --max-pages) max_pages="$2"; shift 2;; *) out="$1"; shift;; esac
done
[ -f "$in" ] || { echo "ERROR: $in not found"; exit 1; }
rm -f "$out"

candidates=(
  "${CHROME:-}"
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"
  "/Applications/Chromium.app/Contents/MacOS/Chromium"
  "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser"
  "/c/Program Files/Google/Chrome/Application/chrome.exe"
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
  "$(command -v google-chrome || true)" "$(command -v chromium || true)"
)
engine=""
for b in "${candidates[@]}"; do
  [ -n "$b" ] && [ -x "$b" ] || continue
  tmp_profile="$(mktemp -d)"
  # Separate profile so it works even while the normal browser is open.
  if "$b" --headless=new --disable-gpu --no-first-run --user-data-dir="$tmp_profile" \
       --no-pdf-header-footer --print-to-pdf="$out" "file://$in" >/dev/null 2>&1 && [ -s "$out" ]; then
    engine="$(basename "$b")"; rm -rf "$tmp_profile"; break
  fi
  rm -rf "$tmp_profile"
done

if [ -z "$engine" ] && command -v npx >/dev/null; then
  echo "No Chromium browser worked; falling back to Playwright…"
  npx -y playwright@1.49.1 install chromium >/dev/null 2>&1 || true
  npx -y -p playwright@1.49.1 node -e '
    const { chromium } = require("playwright");
    (async () => { const b = await chromium.launch(); const p = await b.newPage();
      await p.goto("file://"+process.argv[1], { waitUntil: "networkidle" });
      await p.pdf({ path: process.argv[2], format: "A4", preferCSSPageSize: true, printBackground: true });
      await b.close(); })().catch(e => { console.error(e); process.exit(1); });' "$in" "$out" && engine="playwright"
fi

[ -n "$engine" ] && [ -s "$out" ] || { echo "ERROR: could not produce PDF. Run scripts/doctor.sh"; exit 1; }
echo "Engine: $engine"

PY="$SKILL_DIR/.venv/bin/python"; [ -x "$PY" ] || PY="$SKILL_DIR/.venv/Scripts/python.exe"; [ -x "$PY" ] || PY=python3
"$PY" "$SKILL_DIR/scripts/verify_pdf.py" "$out" --max-pages "$max_pages" --html "$in"
