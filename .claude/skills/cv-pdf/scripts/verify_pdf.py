"""Verify a rendered CV PDF: valid file, page count, ATS-extractable text, leftover placeholders.

Usage: verify_pdf.py cv.pdf [--max-pages 2] [--html cv.html]
Exit code 0 = OK, 1 = problems found. Uses pypdf if available (skill .venv), else a regex fallback.
"""
import argparse, re, sys

# Windows consoles default to cp1252; never crash on non-ASCII output.
if hasattr(sys.stdout, "reconfigure"): sys.stdout.reconfigure(encoding="utf-8", errors="replace")
from pathlib import Path

ap = argparse.ArgumentParser()
ap.add_argument("pdf"); ap.add_argument("--max-pages", type=int, default=2); ap.add_argument("--html")
a = ap.parse_args()
pdf = Path(a.pdf); problems = []

data = pdf.read_bytes()
if not data.startswith(b"%PDF"):
    print(f"FAIL: {pdf} is not a PDF"); sys.exit(1)

text = ""
try:
    from pypdf import PdfReader
    r = PdfReader(str(pdf))
    pages = len(r.pages)
    text = "\n".join((p.extract_text() or "") for p in r.pages)
    txt_path = pdf.with_suffix(".txt"); txt_path.write_text(text, encoding="utf-8")
except ImportError:
    pages = len(re.findall(rb"/Type\s*/Page[^s]", data))
    print("FAIL: pypdf missing, run scripts/doctor.sh"); sys.exit(1)

print(f"PDF:   {pdf}  ({len(data)//1024} KB)")
print(f"Pages: {pages} (max {a.max_pages})")
if pages > a.max_pages: problems.append(f"too long: {pages} pages > {a.max_pages}")

if True:  # always check the text layer
    words = len(text.split())
    print(f"Words extracted: {words}  (ATS text dump: {pdf.with_suffix('.txt')})")
    if words < 150: problems.append("very little extractable text — ATS may not read it")
    for h in ["Summary", "Skills", "Experience", "Education"]:
        if h.lower() not in text.lower(): problems.append(f"section heading '{h}' not found in text layer")
    if re.search(r"@\w+\.\w+", text) is None: problems.append("no email found in text layer")

src = Path(a.html).read_text(encoding="utf-8") if a.html else text
left = sorted(set(re.findall(r"\{\{[^}]*\}\}", src)))
if left: problems.append(f"{len(left)} unfilled placeholders: {', '.join(left[:10])}")

if problems:
    print("PROBLEMS:"); [print("  -", p) for p in problems]; sys.exit(1)
print("OK")
