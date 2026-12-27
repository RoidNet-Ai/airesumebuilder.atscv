# AI Resume Builder — AI proxy (Cloudflare Worker)

A small Cloudflare Worker that sits between the Flutter app and the AI
providers, so **no AI API key ever ships inside the app**.

- Primary: **OpenRouter `:free` models** (default `openrouter/free`),
  used when the `OPENROUTER_API_KEY` Worker secret is set. The account
  was topped up $10, so free models allow **1,000 requests/day, 20/min**.
- Fallback: **Workers AI** via the `AI` binding
  (default model `@cf/meta/llama-3.3-70b-instruct-fp8-fast`) on
  OpenRouter 429/timeout/failure; then the app falls back to its
  offline ready-text bank.
- App-side limits: free user = **1 AI use total**, then one rewarded
  video = +1 use; Pro = **50 AI uses/day**. Worker per-device
  `DAILY_LIMIT=60` protects the shared 1,000/day quota.
- The model is instructed to reply in the input language (English/Arabic),
  in simple clear words, and to never invent employers, dates, numbers,
  degrees or achievements — missing details stay as `[number]`,
  `[Company]` style placeholders.

## API

### `GET /health`

```json
{ "ok": true }
```

### `POST /v1/improve`

Required header: `X-Device-Id` — an opaque, stable per-install id from the
app (not a user identity, not a secret).

Request body:

```json
{
  "task": "summary",
  "lang": "en",
  "text": "Sales rep with experience helping customers and reaching targets.",
  "jobTitle": "Sales Representative",
  "category": "sales",
  "tone": "professional"
}
```

| Field      | Required | Values / notes                                             |
| ---------- | -------- | ---------------------------------------------------------- |
| `task`     | yes      | `summary` (2-3 sentences), `bullets` (3-5 lines starting with `- `), `cover` (short cover letter with `[Company]` etc. placeholders) |
| `lang`     | no       | `en` (default) or `ar` — reply language matches the input  |
| `text`     | yes      | The user's own text, max 4000 characters                   |
| `jobTitle` | no       | Hint only, max 120 characters used                         |
| `category` | no       | Hint only, max 120 characters used                         |
| `tone`     | no       | Hint only, max 120 characters used                         |

Success (`200`):

```json
{ "ok": true, "text": "…improved text only…", "provider": "workers-ai" }
```

`provider` is `workers-ai` or `openrouter`.

Errors (`{ "ok": false, "error": "…" }`):

| Status | `error`             | Meaning                                            |
| ------ | ------------------- | -------------------------------------------------- |
| 400    | `missing_device_id` | No `X-Device-Id` header                            |
| 400    | `invalid_device_id` | Device id too long or has unsupported characters   |
| 400    | `invalid_json`      | Body is not a JSON object                          |
| 400    | `invalid_task`      | `task` is not `summary` / `bullets` / `cover`      |
| 400    | `invalid_lang`      | `lang` is not `en` / `ar`                          |
| 400    | `missing_text`      | `text` is empty                                    |
| 413    | `payload_too_large` | Body over 12000 bytes                              |
| 413    | `text_too_long`     | `text` over 4000 characters                        |
| 429    | `daily_limit`       | Per-device daily cap reached (default 30/day, UTC) |
| 429    | `rate_limited`      | Per-device burst guard (default 10/minute)         |
| 404    | `not_found`         | Unknown path                                       |
| 405    | `method_not_allowed`| Wrong HTTP method for the path                     |
| 502    | `ai_unavailable`    | All providers failed          |

CORS allows `GET, POST, OPTIONS` from any origin with `Content-Type` and
`X-Device-Id` headers (the caller is a mobile app, not a website).

## Limits and costs

- Request body cap: 12000 bytes. `text` cap: 4000 characters.
- Per-device daily cap: `DAILY_LIMIT` (default **30/day**, UTC day), plus a
  burst guard of `BURST_LIMIT_PER_MINUTE` (default **10/minute**). An
  attempt that passes validation counts even if the AI providers then fail.
- Rate-limit counters live in the `RATE_KV` KV namespace when bound
  (key = hashed device id + UTC date, 2-day TTL). Without KV, the Worker
  falls back to the Cache API, which is best-effort and per-location (and
  to an in-memory map if even that is unavailable), so the cap is softer.
  KV is eventually consistent, so counts are
  approximate under concurrency either way.
- The device id is **not authentication** — a determined abuser can rotate
  ids. This is cost/abuse mitigation, not a security boundary. If abuse
  appears, add Play Integrity / App Attest verification in front of
  `/v1/improve`.
- Costs: Workers AI includes a free daily neuron allocation; usage beyond
  it is billed per neuron, so the per-device cap is what keeps a free-tier
  app predictable. OpenRouter's free models are limited (about 50
  requests/day, or 1000/day after buying $10 of credits). Provider limits
  and prices change — check the current Cloudflare Workers AI and
  OpenRouter pricing pages before relying on these numbers.

## Privacy

- The Worker **never logs resume text, device ids, or API keys** — only
  generic error codes such as `workers_ai_failed`.
- Device ids are SHA-256 hashed before use as rate-limit keys.
- The text is sent to Cloudflare Workers AI to generate the reply. If the
  OpenRouter secret is configured and Workers AI fails, the same text is
  sent to OpenRouter instead. Mention this processing in the app's privacy
  policy.
- No key is stored in this repo or in the app. The OpenRouter key exists
  only as a Worker secret.

## Configuration

Set in `wrangler.toml` under `[vars]` (all optional, defaults shown):

| Variable                 | Default                                     |
| ------------------------ | ------------------------------------------- |
| `DAILY_LIMIT`            | `30`                                        |
| `BURST_LIMIT_PER_MINUTE` | `10`                                        |
| `WORKERS_AI_MODEL`       | `@cf/meta/llama-3.3-70b-instruct-fp8-fast`  |
| `OPENROUTER_MODEL`       | `openrouter/free`                           |

Secret (primary provider key):

```bash
npx wrangler secret put OPENROUTER_API_KEY
```

## Deploy with Wrangler (recommended)

```bash
cd worker
npx wrangler login

# Recommended: KV namespace for rate limiting.
npx wrangler kv namespace create RATE_KV
# Paste the printed id into wrangler.toml and uncomment the
# [[kv_namespaces]] block.

# OpenRouter key, primary provider (prompted, never committed).
npx wrangler secret put OPENROUTER_API_KEY

npx wrangler deploy
```

Deploy prints the Worker URL, e.g.
`https://airesumebuilder-ai-proxy.<your-subdomain>.workers.dev`.

Local development: `npx wrangler dev` (Workers AI calls still run against
Cloudflare and count toward usage). For local secrets use a `.dev.vars`
file and never commit it.

## Deploy with the Cloudflare API (alternative)

Using an API token with Workers Scripts edit permission for the account
(keep the token out of this repo and out of the app):

1. Upload the script (multipart): `PUT
   https://api.cloudflare.com/client/v4/accounts/<account_id>/workers/scripts/airesumebuilder-ai-proxy`
   with a `metadata` part such as
   `{"main_module":"index.js","compatibility_date":"2025-01-01","bindings":[{"type":"ai","name":"AI"},{"type":"plain_text","name":"DAILY_LIMIT","text":"30"}]}`
   and an `index.js` part containing `src/index.js`
   (`application/javascript+module`). Add a `kv_namespace` binding named
   `RATE_KV` with your namespace id if you created one.
2. Enable the workers.dev route: `POST
   …/workers/scripts/airesumebuilder-ai-proxy/subdomain` with
   `{"enabled": true}`.
3. OpenRouter secret: `PUT
   …/workers/scripts/airesumebuilder-ai-proxy/secrets` with
   `{"name":"OPENROUTER_API_KEY","type":"secret_text","text":"<key>"}`.

## Point the app at it

In the app's `AppConfig`, store only the Worker base URL — no keys:

```dart
class AppConfig {
  // AI proxy (Cloudflare Worker). No AI key in the app, ever.
  static const String aiProxyUrl =
      'https://airesumebuilder-ai-proxy.<your-subdomain>.workers.dev';
}
```

The app then calls `POST $aiProxyUrl/v1/improve` with
`Content-Type: application/json` and a stable opaque `X-Device-Id`
(e.g. a random UUID generated once per install and stored locally).
On `429 daily_limit` show a friendly "daily AI limit reached, try again
tomorrow" message; on `502 ai_unavailable` offer retry and keep the
user's original text untouched.

## Test with curl

Replace the host with your deployed Worker URL (or `http://localhost:8787`
under `wrangler dev`):

```bash
# Health
curl https://airesumebuilder-ai-proxy.<your-subdomain>.workers.dev/health

# English summary
curl -X POST https://airesumebuilder-ai-proxy.<your-subdomain>.workers.dev/v1/improve \
  -H 'Content-Type: application/json' \
  -H 'X-Device-Id: test-device-123' \
  -d '{"task":"summary","lang":"en","text":"Sales rep, helped customers, reached monthly targets, trained new staff.","jobTitle":"Sales Representative"}'

# Arabic bullets
curl -X POST https://airesumebuilder-ai-proxy.<your-subdomain>.workers.dev/v1/improve \
  -H 'Content-Type: application/json' \
  -H 'X-Device-Id: test-device-123' \
  -d '{"task":"bullets","lang":"ar","text":"اشتغلت في خدمة العملاء، رديت على الاستفسارات، ساعدت في حل المشاكل وتدريب الموظفين الجدد."}'

# Cover letter
curl -X POST https://airesumebuilder-ai-proxy.<your-subdomain>.workers.dev/v1/improve \
  -H 'Content-Type: application/json' \
  -H 'X-Device-Id: test-device-123' \
  -d '{"task":"cover","lang":"en","text":"Teacher with classroom experience, lesson planning and parent communication.","jobTitle":"Teacher"}'
```
