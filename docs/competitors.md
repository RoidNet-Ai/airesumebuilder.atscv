# Competitor benchmark (Dec 2026 sources) and how we beat each

| | Rezi | Kickresume | Enhancv | Teal | Jobscan | Us |
|---|---|---|---|---|---|---|
| Core strength | ATS score + keyword targeting | Many templates + AI writer | Beautiful design | Generous free + job tracking | Job-description match | Simplest flow + Arabic RTL + free complete resume |
| Free tier | 1 resume, 3 PDFs | 4 templates, AI locked | Trial/branded | Free resumes/PDFs, AI paid | Very limited | 1 resume, 6 templates, clean PDF, ATS+match, import, checker, 1 AI use |
| Price seen | ~$29/mo, $149 lifetime | Subscription | Subscription | Subscription | ~$49.95/mo | $34.99/yr, $49.99 lifetime (planned, not yet buyable) |
| Arabic RTL | Weak | Weak | Weak | Weak | Weak | Perfect RTL, Almarai, Latin digits, AR ready-text for 22 professions |
| Flow | Dense editor | Dense editor | Dense editor | Web dashboard | Paste-and-score | One question per page, huge bold text |
| AI honesty | Can invent metrics (common complaint) | AI writer | AI features | AI paid | Keyword stuffing risk | Never invents employers/dates/numbers; [number] placeholders; before/after |
| Import old CV | Yes | Yes | Yes | Yes | Upload to score | PDF/DOCX/TXT on-device + review screen, then fix in builder |
| ATS checker | Core | Basic | Basic | Match score | Best match | Free checker + job-ad matched/missing, same engine as builder |
| Cover letter / interview | Partial | Cover letter | Partial | Tracker focus | No | Cover letter + interview prep + outreach, offline bank + AI |

Gap-by-gap evidence in this release:
- "Too many fields, I gave up" -> one question per page, 3-choice home.
- "Free version is a trap / watermark" -> first resume + clean PDF free.
- "AI invents numbers" -> placeholders only, prompt + bank enforce it.
- "ATS score is a black box" -> simple-words checklist, fix jumps to step,
  too-short correctly says ADD more (owner-hit bug, unit-tested).
- "Arabic broken" -> RTL-first design, AR content library, guard tests.
- "Templates all look the same" -> 24 real layouts, live thumbnails with
  user data, ATS-safe vs design labelled, PDF matches preview.
- "My old CV is stuck in a file" -> import + extraction + review + improve.

Honest remaining gaps to #1 after this release:
- No job tracker (Teal), no employer database, no application autofill.
- No scanned/image CV OCR yet (deferred, not faked).
- UI languages EN+AR only (old tr/de/fr not restored: strings were not
  complete/quality-checked; no half-localization). Resume content
  language EN/AR selectable separately from UI.
- AI live only after Worker deploy + owner secret; purchases off until
  RevenueCat project + store products exist.
- Template count 24 vs Kickresume's larger library; quality/layout
  variety is the bet, not raw count.
