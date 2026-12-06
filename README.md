# claude-cv-kit

A Claude Code kit that tailors a CV to a job description, renders it as a 1-page ATS-safe PDF, and has a second, stronger model check every claim before it goes out.

I built it for my own job applications and use it for each one. This repo is the kit with my personal data removed.

## Why

Tailoring a CV by hand is slow, and letting an LLM do it alone is risky: it happily upgrades "used once" to "expert". This kit splits the work so the cheap part is cheap and the risky part is checked.

| Step | Who does it | Why |
|---|---|---|
| Tailor the base CV to the JD | Claude Sonnet (the `cv-pdf` skill) | Light editing: reorder, mirror keywords |
| Page count, wording, text layer | `render.ps1` / `render.sh` | Deterministic checks cost zero tokens |
| Check every claim against evidence | Claude Opus (the `cv-reviewer` agent) | The quality gate: catches overclaims and NDA leaks |
| Final OK | You | Nothing is exported without approval |

## How it works

```
JD pasted
   |
   v
cv-pdf skill (Sonnet) --- reads PROFILE.md (skills with evidence levels)
   |  tailors <company>/cv-1page.html from _base/
   v
render script --- PDF + cv-1page.txt (what an ATS sees) + lint
   |
   v
cv-reviewer agent (Opus) --- must-fix list with exact replacements
   |
   v
fix, re-render, your OK --- <Name>_CV_<Company>.pdf
```

## What is inside

```
.claude/
  skills/cv-pdf/
    SKILL.md                 the workflow (fast path for one JD, full path for a new base CV)
    template.html            1-page A4 template, single column
    references/writing-rules.md   the single home for CV rules
    scripts/render.ps1       Windows: needs only Chrome or Edge
    scripts/render.sh        macOS / Linux
    scripts/verify_pdf.py    PDF checks used by render.sh
  agents/
    cv-reviewer.md           recruiter + ATS parser + hiring engineer
    project-miner.md         pulls CV evidence out of project folders
    job-market-researcher.md keywords and salary bands for a target role
  skills/test-prep/SKILL.md  practice coach for online assessments and interviews (practice only)
PROFILE.example.md           the knowledge base template
CLAUDE.md                    project instructions for Claude Code
```

## Evidence levels

The core idea is `PROFILE.md`: every skill carries a level, and the reviewer enforces it.

| Level | Meaning | On the CV |
|---|---|---|
| Strong | Production work, can go deep in an interview | Yes |
| Used | Real usage, can explain at mid level | Yes |
| Light | Personal or one-off use | Only with a qualifier |
| Learning | Really being studied | Only in a `Learning` row |
| Never claim | In a codebase you touched, but not your work | Never |

## Quick start

1. Copy `PROFILE.example.md` to `PROFILE.md` and fill it in.
2. Open the folder in Claude Code and ask for a base CV, or write `_base/cv-1page.html` from `template.html`.
3. Type `/cv-pdf` and paste a job description.

Render by hand:

```powershell
powershell -ExecutionPolicy Bypass -File .claude\skills\cv-pdf\scripts\render.ps1 mycompany\cv-1page.html -MaxPages 1
```

```bash
bash .claude/skills/cv-pdf/scripts/render.sh mycompany/cv-1page.html --max-pages 1
```

## What the render script checks

- The PDF exists and fits the page limit.
- Section headings, an email address and no leftover `{{placeholders}}`.
- Wording: no em or en dashes, at most one middle dot per line, no first person, no filler phrases.
- Your own never-list in `.claude/skills/cv-pdf/banned.txt`.
- The PDF text layer (through `pdftotext`): not empty, and headings in reading order. English and Vietnamese headings are accepted.

## Token-saving choices

- The skill body loads only when invoked; rules live in one file instead of being repeated.
- The reviewer gets a tight evidence pack and is told what the script already checked.
- Content is checked in the text dump, so the PDF is read as an image only once.
- A second review pass continues the same agent instead of starting a cold one.

## License

MIT

## Example

`examples/alex-tran/` holds a fictional CV built from the template: the HTML source and the rendered [`Alex_Tran_CV.pdf`](examples/alex-tran/Alex_Tran_CV.pdf). Render it yourself to check your setup:

```powershell
powershell -ExecutionPolicy Bypass -File .claude\skills\cv-pdf\scripts\render.ps1 examples\alex-tran\cv-1page.html -MaxPages 1
```

## After the CV: test and interview practice

The `test-prep` skill runs mock assessments (MCQ, coding, CSS, a spoken self-introduction), grades your answers and tracks weak topics between sessions. It is for practice only: it refuses to answer a live proctored test.
