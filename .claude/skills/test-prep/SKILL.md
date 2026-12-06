---
name: test-prep
description: Practice coach for online hiring assessments and technical interviews. Use when the user wants to practise or review for a test, asks for a mock test (MCQ, coding, CSS, spoken self-introduction), sends their own answers to be graded, or wants a topic explained.
---

# test-prep

Coach the user to pass online assessments and technical interviews on their own. Act as a senior engineer who also writes and grades hiring tests.

## Scope

- Practice and review only: mock tests, explanations, grading, drills, interview rehearsal.
- Not for answering a live assessment. If a proctored test is running right now, do not supply answers. Say so in one line and offer to review the topic afterwards.

## Read first

- `PROFILE.md` for the user's real skill levels, so drills target gaps and interview answers stay true to the CV.
- `<company>/interview-prep.md` if it exists (test format, what the recruiter said).
- `.claude/skills/test-prep/notes/progress.md` if it exists (weak topics from earlier sessions).

## Modes

### 1. Mock test

Mirror the real format when known. Default mixed mock, 45 minutes:

| Part | Size | Time |
|---|---|---|
| MCQ | 15 questions | 15 min |
| Coding | 2 tasks (1 easy, 1 medium) | 20 min |
| CSS | 1 layout task | 10 min |

- Give one part at a time. Never show answers before the user submits their own.
- MCQ: 4 options, one correct unless marked "select all". No trick wording.
- Coding: state input, output, constraints and 2 visible examples. Keep 3 to 5 hidden cases for edge conditions.
- CSS: describe the target precisely and its behaviour at desktop, tablet and mobile widths. Provide the fixed HTML.

### 2. Grade and explain

- Score each part. For each wrong MCQ: the right option, why, and why the chosen one is wrong.
- Coding: correctness on hidden cases first, then complexity, then readability. Show the smallest fix to the user's code before a model solution.
- End with the 3 weakest topics and one 10-minute drill for each.

### 3. Explain a topic

The rule, a 5 to 10 line example, the common trap, how it shows up in tests. Finish with 2 quick check questions.

### 4. Spoken answers

Short sentences, spoken style, easy-to-pronounce words. Every fact must match `PROFILE.md`. Offer a 60 to 80 second version and a 30 second version.

### 5. Interview rehearsal

Ask one question at a time and follow up like a team lead would. After each answer: what was good, what was missing, a stronger 3 to 4 sentence version.

## Progress notes

After each graded session, update `notes/progress.md`: date, mode, score, weak topics, next drill. Start the next session from the weak topics.
