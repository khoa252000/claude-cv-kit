---
name: cv-pdf
description: Build or tailor a job-hunting CV as a 1-page, ATS-friendly A4 PDF. Use when the user asks to make, update or tailor a CV or resume for a job description, export it to PDF, or review it. Orchestrates the project-miner, job-market-researcher and cv-reviewer agents.
model: sonnet
---

# CV to PDF workflow

Goal: a 1-page, single-column, ATS-parseable A4 PDF that a recruiter would call back on. Every claim must trace back to evidence in `PROFILE.md`.

## Cost plan

- **Draft on Sonnet, review on Opus.** Tailoring is light editing; the `cv-reviewer` agent is the quality gate. The `model: sonnet` line above applies when the skill is started with `/cv-pdf`.
- **Read only what the task needs.** On the fast path: `PROFILE.md`, `references/writing-rules.md` and the base CV.
- **Check content in `cv-1page.txt`, not in the PDF.** The render script writes the PDF text layer there. Read the PDF itself once, at the end, for layout only.
- **One reviewer, kept alive.** Spawn `cv-reviewer` once. For a second pass, continue the same agent with only the changed lines.

## Fast path: the user pastes a JD

Do NOT run `project-miner` or `job-market-researcher` for a single JD: the profile is already mined.

1. Create `<company-slug>/`. Copy `_base/cv-1page.html` and `avatar.jpg` into it. Save the JD as `jd.md`.
2. Read the JD and note: must-have keywords (exact spelling), seniority, location, language, and any stack the user does NOT have. If the role is clearly mismatched, say so in one line, then build the honest version.
3. Tailor lightly. It should still read as the same CV:
   - **Title line:** reorder the techs to match the JD.
   - **Summary:** the last sentence speaks to the JD.
   - **Skills:** reorder items so JD keywords come first. Add a `Learning` row only for JD stack the user lacks and is really studying.
   - **Bullets:** put the most JD-relevant bullet first and adjust 2-5 words to mirror JD terms.
4. Render and lint:
   - Windows: `powershell -ExecutionPolicy Bypass -File .claude\skills\cv-pdf\scripts\render.ps1 <dir>\cv-1page.html -MaxPages 1`
   - macOS / Linux: `bash .claude/skills/cv-pdf/scripts/render.sh <dir>/cv-1page.html --max-pages 1`

   A non-zero exit code means not done. Fix overflow until it fits 1 page.
5. Review (mandatory): run `cv-reviewer` once with the prompt below. Apply every must-fix, then re-render.
6. Read the PDF once for layout: photo, alignment, no orphan words.
7. Show the user what was tailored and get an OK **before** exporting the final PDF.
8. Export as `<Name>_CV_<Company>.pdf`. Delete `cv-1page.pdf`, `cv-1page.txt` and `*.bak`. Add a row to the applications log in `PROFILE.md`.
9. Report: file path, what was tailored (3 lines) and the honest gaps against the JD.

### Reviewer prompt

Give the agent everything it needs so it does not explore:

```
Review this CV against the JD.
- CV source: <dir>/cv-1page.html
- PDF text layer (what an ATS sees): <dir>/cv-1page.txt
- JD: <dir>/jd.md
- Evidence: PROFILE.md. Rules: .claude/skills/cv-pdf/references/writing-rules.md
- Already checked by the render script: page count, dashes, middle dots, first person, banned items, headings in reading order. Do not re-check those.
- Tailored for this JD: <2-3 lines on what changed from the base CV>
```

## Full workflow: new base CV or big rewrite

1. **Clarify the target** (one question at most): target title, market and a JD if there is one.
2. **Gather evidence in parallel**, in a single message: `project-miner` on the project folders, `job-market-researcher` on the target title and market. Save both outputs to `notes/`.
3. **Draft** `_base/cv-1page.html` from `template.html`, following `references/writing-rules.md`.
4. **Render, review, deliver** as in fast-path steps 4 to 9.
