# AI Resume Builder: ATS CV

Package: `com.roidnet.airesumebuilder.atscv` — version 1.0.0+1

Complete overhaul (2026-12-27). No earlier repo was found; this is a new
public repo built on the proven fleet template structure (signing, ads,
RevenueCat, privacy, CI, emulator proof, Telegram route), with all app
code written fresh.

## Product: simpler than drinking water

One simple question per page, huge bold text, English + Arabic, Latin
digits everywhere:

1. Your name
2. Job you want
3. Job type (10 categories)
4. Contact (email, phone, city)
5. Summary — smart ready sentences per job category, tap + edit
6. Experience — with ready "what did you do" sentences
7. Education
8. Skills — tap chips + add your own
9. Languages + level
10. Look (4 templates)
11. ATS score checklist with one-tap fixes back to the right step
12. Live preview + PDF share/export

Saved resumes list with clear Open / Edit / Delete text buttons.
Everything is offline and on-device; no account, no server.

## Monetization

- Free forever: 1 resume, Clean template, all smart suggestions, basic
  ATS checklist, PDF export.
- Pro: unlimited resumes, all 4 templates, deep ATS fixes, no ads.
  Products (Play = Apple = RevenueCat ids): `pro_weekly` $3.99,
  `pro_monthly` $7.99, `pro_yearly` $34.99 (7-day trial),
  `pro_lifetime` $49.99; discount page `pro_yearly_discount` $24.99,
  `pro_lifetime_discount` $34.99. Paywall once after first value;
  closing it shows the discount page; closing that goes back.
- Ads (free users): banner above the compact bottom bar (collapses
  unfilled), interstitial after a completed PDF export, app-open on warm
  resume, native labelled "Ad" in the saved list, rewarded unlocks one
  premium template once. Pro removes all. Non-personalised only, no ATT.

## Placeholder state (honest, not faked)

AdMob records DO exist (verified live 2026-12-27, admob_lookup run
52113139461): 'airesumebuilder.atscv' Android + iOS, 5 units each,
approval ACTION_REQUIRED until store linking after publication; real
ids are wired in code/gradle/xcconfig. No RevenueCat project exists yet
(the old one was deleted). Therefore:

- Normal builds: ads ON with real ids (may not fill until store
  linking), purchases OFF (empty RevenueCat keys, paywall says so
  plainly and shows planned prices as not buyable). Free tier works.
- Emulator-proof build only: `ADS_TEST=1` / `--dart-define=ADS_TEST=true`
  / `-PadsTest=true` switches to Google's official TEST ad units so all
  five formats are proven on the exact release build. Never ship that
  build to a store.
- To switch purchases on: create the RevenueCat project + products and
  store products, then fill `lib/core/billing/billing.dart` keys.
  `monetization_check.yml` re-checks existence read-only via CI secrets.

## CI

- `ci.yml` — analyze + test + signed release APK (fail-closed signing).
- `emulator_proof.yml` — signed release APK (test-ads proof build) on an
  emulator: launcher icon, onboarding, wizard, ATS, preview, export,
  paywall/discount, five ad formats, screenshots + summary artifact.
- `android_release.yml` — release APK/AAB + GitHub Release + Telegram
  send (caption `🚀 airesumebuilder.atscv v<version>`); old APKs are
  cleaned with `telegram_organize.yml` in RoidNet-Ai/ykstytdeneme so
  only the newest remains.
- `monetization_check.yml` — read-only AdMob/RevenueCat existence check.

No store submission before the owner's APK test.
