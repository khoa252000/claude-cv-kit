# CV writing rules

The single home for CV rules. Change a rule here, not in `SKILL.md` or `CLAUDE.md`.

## Hard rules
- **Format:** 1 page A4, single column, ATS-safe: real text only, no text inside images or SVG, standard section headings (Summary, Skills, Experience, Education).
- **Evidence:** never claim a skill without evidence. Check its level in `PROFILE.md` (Strong / Used / Light / Learning / Never claim).
  - JD stack the candidate lacks: add a `Learning` row, and only for things really being studied. Not started means not listed.
  - Never invent metrics: use a clearly marked `[~X%]` placeholder or ask.
  - Do not upgrade "built" to "designed" or "led" without evidence.
- **NDA:** no client names, no internal package or repo names. Describe projects by domain + client country.
- **One folder per company.** Never overwrite one application to make another.

## Structure
1. **Header:** name, title line, contact items, photo top-right (optional).
2. **Summary:** 3 lines at most. Years + core stack + 1 or 2 differentiators.
3. **Skills:** grouped rows, keyword-dense, spelled the way the JD spells them.
4. **Experience:** reverse-chronological. The current job gets an intro line and up to 5 bullets; older jobs get one line each.
5. **Education & Certifications.**

## Bullet formula
`Action verb + what was built + how (tech) + scope`
- Good: "Built offline-first PWA modules with RxDB and Service Workers for an Australian maritime client."
- Bad: "Responsible for offline features."

## Wording (checked by `scripts/render.ps1`)
- No em or en dashes. Dates use " - ".
- At most one middle dot per line.
- No first person. Avoid "such as" and "solid foundation".
- Numbers as digits: "3+ years".
- Personal never-list: put phrases in `.claude/skills/cv-pdf/banned.txt`, one per line.

## Layout lessons
- The title goes first and the dates second inside a flex row: floated dates come first in the text layer.
- Avoid single orphan words wrapping in skills rows or the summary: trim the least relevant item.
- Rendering needs internet when the font loads from Google Fonts.
