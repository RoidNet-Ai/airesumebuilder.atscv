# Privacy / Data Safety answers (match shipped code)

- Data collected by us: none stored server-side. Resumes, photo and
  imported files stay on-device (SharedPreferences / app storage).
- AI: only on explicit "Improve with AI" / smart-import tap, the
  selected text (or extracted CV text) is sent over HTTPS to our
  Cloudflare Worker, which forwards it to OpenRouter :free models or
  Workers AI to rewrite/structure it. Worker does not log resume
  text, device id (hashed for rate limit only) or keys. No sale, no
  ads personalization from this data.
- Ads: Google Mobile Ads, non-personalized only, no ATT, no
  NSUserTrackingUsageDescription. Ad ID used for ads/fraud per Google.
- Purchases: RevenueCat when enabled (currently off, empty keys);
  purchase history linked to store account by the stores/RevenueCat.
- Photo: gallery/camera pick, cropped/resized on-device, stored
  on-device only, included in PDF only when user shows it.
- Files: PDF/DOCX/TXT picked by user, extracted on-device; text
  leaves device only for smart AI import on explicit tap.
- Account: none. No auth, no Supabase/Firebase.
