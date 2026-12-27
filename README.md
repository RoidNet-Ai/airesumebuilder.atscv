# AI Resume Builder: ATS CV

Package/bundle: `com.roidnet.airesumebuilder.atscv` — version 1.1.0+2
Apple ID: 6741753198. Real repo: `RoidNet-Projects/airesumebuilder.atscv`
(private; the 2026-12-27 duplicate in RoidNet-Ai is archived).

Original icon (navy, white CV sheet, red PDF badge) with the AI badge
recolored yellow -> app orange #FF7A1A at the owner's request; nothing
else changed. Used for Android adaptive+legacy, iOS all sizes, in-app.

## Product: simplest flow in the category

Home = 3 big choices: create new / upload old CV and improve it /
check my CV (ATS). One question per page, huge bold text, EN+AR
perfect RTL, Latin digits, no account.

Wizard (15 steps): name, job, category, contact (+LinkedIn/website),
photo (optional, skip, on-device only, ATS-safe templates hide it),
summary, experience (multiple jobs, 3-5 ready bullets each), education,
skills (8-12 guidance), languages, extras (projects, certifications,
achievements), cover letter, template, ATS check, preview + PDF.

- 24 templates with live thumbnails of the user's own data, grouped
  ATS-safe (8, single-column, photo hidden) vs Design (16: sidebar,
  header band, centered, timeline, compact/spacious...). 6 free.
  PDF matches the template, selectable text, RTL Arabic, 1-2 pages.
- Ready-text library: 22 professions x (6 summaries + 12 bullets +
  20 skills) x EN+AR. Bullets use [number] placeholders, never fake
  metrics.
- ATS check corrected: whole-resume word count; too short = ADD more
  (never shorten), too long = shorten; 1 page early career, 2 pages
  experienced; action verbs, real numbers, 8-12 skills, dates,
  contact, summary quality, category keywords. Optional job-ad paste
  shows matched/missing keywords honestly. Fix buttons jump to steps.
- Import old CV: PDF (text-based) / DOCX / TXT extracted on-device,
  simple rule parser (EN+AR) free, or smart AI structuring (counts as
  the AI use). Review screen shows what was found; never silently
  overwrites. Scanned/image CV OCR is NOT shipped (no fake OCR);
  the app says so plainly.
- Standalone ATS checker for uploaded CVs, same engine, then
  "Improve it now" imports into the builder.
- Career tools: interview practice + employer outreach, offline
  ready-text bank EN+AR + AI improve, copy/share. Cover letter in
  the wizard with PDF share.

## AI writing

Free user = exactly 1 AI use. Write messy words, tap one big
"Improve with AI", before/after, accept or keep mine. Then rewarded
video = +1 use; Pro = 50 uses/day. Same rules for summary, bullets,
cover letter, interview, outreach, and smart CV import.

No AI key in the app. Client calls the proxy in `workers/ai-proxy/`
(Cloudflare Worker): OpenRouter :free models primary when the
`OPENROUTER_API_KEY` Worker secret is set (owner topped up $10 =
1,000 free requests/day, 20/min), Workers AI fallback, offline bank
final fallback. Per-device daily limit 60 + burst 10/min protect the
shared quota. No resume text/key/device id logging. Worker DEPLOYED
2026-12-27 at https://airesumebuilder-ai-proxy.mohamad-wafaee.workers.dev
(health ok, Workers AI fallback live). OpenRouter primary activates
when the owner sets the secret below; until then Workers AI serves.

Owner actions (never send keys in chat):
1. Rotate/revoke the OLD embedded OpenRouter key (it sits in the old
   repo history) in the OpenRouter dashboard.
2. Generate a NEW OpenRouter key, set it only as the Worker secret
   `OPENROUTER_API_KEY` (Cloudflare dashboard > Workers > ai-proxy >
   Settings > Variables and Secrets, or `wrangler secret put
   OPENROUTER_API_KEY` and paste at the prompt).
3. (Done by Muse) Worker deployed via Cloudflare API and URL set as
   the default `aiProxyUrl` in AppConfig.

## Monetization

- Free forever: 1 resume, 6 templates, full ready-text library, ATS
  check + job-ad match, import (simple), checker, clean PDF, no
  watermark, 1 AI use.
- Pro: unlimited resumes, all 24 templates, 50 AI uses/day, no ads.
  Products (Play = Apple = RevenueCat ids): `pro_weekly` $3.99,
  `pro_monthly` $7.99, `pro_yearly` $34.99 (7-day trial),
  `pro_lifetime` $49.99; discount `pro_yearly_discount` $24.99,
  `pro_lifetime_discount` $34.99. Paywall once after first value;
  closing it shows the discount; closing that goes back.
- Ads (free): banner above compact bottom bar (collapses unfilled),
  interstitial after PDF export, app-open on warm resume, native
  labelled "Ad" in list, rewarded (+1 AI use / template unlock).
  Pro removes all. Non-personalised, no ATT.
- Honest placeholder state: AdMob records exist (Android+iOS, 5 units
  each, ACTION_REQUIRED until store linking); no RevenueCat project
  yet, so purchases are OFF and the paywall says so. Emulator-proof
  build only uses Google test units via ADS_TEST; never ship it.

## Privacy

Resumes, photo and files stay on-device. Only text the user taps
"Improve with AI" on (or smart import) leaves the device, to our
Worker and its AI provider, only to rewrite/structure it. No account,
no sale of data. In-app wording on home + settings.

## CI

- `ci.yml` — analyze + test + signed release APK (fail-closed).
- `emulator_proof.yml` — signed release APK (ADS_TEST) on emulator:
  launcher icon, 3-choice home, wizard incl. photo skip, templates,
  ATS too-short, preview/PDF, paywall/discount, five ad formats.
- `android_release.yml` — APK/AAB + GitHub Release + Telegram send.

No store submission before the owner's APK test.
