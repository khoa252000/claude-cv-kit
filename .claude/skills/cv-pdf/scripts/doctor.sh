#!/usr/bin/env bash
# Check & repair everything the cv-pdf skill needs, then do a smoke-test render of template.html.
set -uo pipefail
SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ok(){ echo "  ✅ $*"; }; bad(){ echo "  ❌ $*"; }

echo "Browsers (PDF engine):"
found=0
for b in "/Applications/Google Chrome.app" "/Applications/Microsoft Edge.app" "/Applications/Chromium.app" "/Applications/Brave Browser.app" "/c/Program Files/Google/Chrome/Application" "/c/Program Files (x86)/Microsoft/Edge/Application"; do
  [ -d "$b" ] && { ok "$b"; found=1; }
done
command -v npx >/dev/null && ok "npx (Playwright fallback) $(node -v)" || bad "node/npx missing"
[ $found = 1 ] || command -v npx >/dev/null || bad "no PDF engine: install Google Chrome"

echo "Python verifier:"
if [ ! -x "$SKILL_DIR/.venv/bin/python" ]; then
  python3 -m venv "$SKILL_DIR/.venv" && echo "  created .venv"
fi
"$SKILL_DIR/.venv/bin/python" -c "import pypdf" 2>/dev/null || "$SKILL_DIR/.venv/bin/pip" install -q pypdf
"$SKILL_DIR/.venv/bin/python" -c "import pypdf; print('  ✅ pypdf', pypdf.__version__)" || bad "pypdf install failed"

echo "Smoke test:"
tmp="$(mktemp -d)"; cp "$SKILL_DIR/template.html" "$tmp/cv.html"
bash "$SKILL_DIR/scripts/render.sh" "$tmp/cv.html" >"$tmp/log" 2>&1
if [ -s "$tmp/cv.pdf" ]; then ok "rendered $(grep Engine "$tmp/log")  → $tmp/cv.pdf (placeholder warnings expected)"
else bad "render failed:"; cat "$tmp/log"; exit 1; fi
