# Receipt Scan — Feature Plan

**Status:** planned, not started. **Owner decision needed:** section 8.

Photograph a shopping receipt, let an AI read it, and prefill the "Tambah Transaksi" form. The user
always reviews and saves. The feature works only online. Offline, the scan action is disabled and
the rest of Caqu behaves exactly as v1.

| Document | Purpose |
|---|---|
| `README.md` | Decision, scope, flow, risks, order of work (this file) |
| `API.md` | The HTTP contract both sides build against. Source of truth for the wire format |
| `BACKEND.md` | Laravel API plan, tasks `B00`–`B10`. Lives in a **new, separate repository** |
| `FRONTEND.md` | Flutter plan for this repository, tasks `R00`–`R08` |

---

## 1. Summary

- A new Laravel application (`caqu-api`) exposes one useful endpoint: image in, structured JSON out.
- The Caqu app gains a `receipt` feature that calls it, maps the result onto the existing
  `TransactionDraft`, and opens the existing form for review.
- No database schema change in Caqu. Receipt images and extracted content are never stored, on the
  device or on the server.

## 2. Decision: monolith

**One Laravel application, API-only, one container.** No microservices, no frontend, no queue, no
Redis, no admin panel.

- The whole backend is one use case. There is nothing to split.
- There are no accounts and no business data on the server. The app stays the source of truth.
- A second service adds deployment, networking, and failure modes for no benefit.

Add any of the above later only when a real need appears.

## 3. Scope

### In scope (v1 of the feature)

1. Anonymous device registration returning a token.
2. Receipt upload returning `merchant`, `date`, `total`, `category_suggestion`, and `items`.
3. Rate limiting and a global spend cap.
4. Usage logging that contains no receipt content.
5. Flutter: scan action in the transaction form, consent dialog, offline gating, error states.
6. Line items: editable on the form after a scan, read-only on the detail screen, stored in
   `transaksi_item`. The list is informational; `nominal` stays the authority.

### Out of scope

- Accounts, login, sync of any Caqu data to a server.
- Storing receipt images anywhere. Extracted fields live in the app database, which is the
  point of the feature.
- Local on-device OCR as an offline fallback.
- Scanning income. A receipt is always an expense.
- Play Integrity attestation.

## 4. End-to-end flow

```
User               Caqu app                         caqu-api                     AI provider
 |  tap "Scan"        |                                |                              |
 |------------------->| online? configured? consent?   |                              |
 |                    | pick camera/gallery, downscale |                              |
 |                    |-- POST /devices (first use) -->|                              |
 |                    |<-- device token ---------------|                              |
 |                    |-- POST /receipts/scan -------->| validate, rate limit         |
 |                    |    (image, categories[])       |---- image + schema --------->|
 |                    |                                |<--- structured result -------|
 |                    |                                | normalise, log usage only    |
 |                    |<-- merchant/date/total/cat ----|                              |
 |                    | validate again, map to         |                              |
 |                    | TransactionDraft, prefill form |                              |
 |<-- review & edit --|                                |                              |
 |  tap "Simpan"      | existing save path (sqflite)   |                              |
```

Nothing leaves the device before the user has accepted the consent dialog.

## 5. What this changes in the existing project

1. **`AGENTS.md` currently forbids this.** §1 says "No backend, no network calls at runtime" and §9
   lists "Cloud sync, auth, backend" as out of scope. An agent following those rules would refuse the
   work. Task `R00` amends them first: the scan is the single sanctioned, opt-in network use.
2. `pubspec.yaml` gains three dependencies, `android/app/src/main/AndroidManifest.xml` gains the
   `INTERNET` permission. Today only the `debug` and `profile` manifests declare it.
3. `DATABASE.md` does **not** change. No table, column, or index is added.
4. `LAPORAN.md` §1.1 claims the app opens no network connection at all. Update it **only when the
   feature ships**, not while it is a plan.
5. A build without `CAQU_API_BASE_URL` has the feature switched off and is identical to v1.

## 6. Order of work

| Step | Work | Depends on |
|---|---|---|
| 1 | Freeze `API.md` | owner decisions in section 8 |
| 2 | Backend `B00`–`B05` (contract, fake and real extractor, errors) | step 1 |
| 3 | Flutter `R00`–`R04` (docs, deps, domain, data, providers) | step 1 |
| 4 | Backend `B06`–`B08` (limits, logging, privacy tests) | step 2 |
| 5 | Flutter `R05`–`R07` (UI, consent, tests) | step 3 |
| 6 | Backend `B09` accuracy check, `B10` deploy | steps 2 and 4 |
| 7 | Flutter `R08` device verification against the deployed API | steps 5 and 6 |

Steps 2 and 3 can run in parallel because both sides build against `API.md` and use fakes.

## 7. Risks

| Risk | Why it matters | Mitigation |
|---|---|---|
| Provider is a single point of failure | Calling DeepSeek directly has no fallback; an outage or an empty balance disables the scan | The app degrades to manual entry; the server alerts the owner on 401 or a balance error |
| Receipt photos leave the device | Financial data is private; the app's selling point was "no internet" | Consent dialog, no storage, wording in privacy text, provider terms checked before launch |
| Accuracy on faded thermal paper | A wrong total silently corrupts the balance | Always land in the form for review; `B09` measures hit rate on 20 real receipts |
| Cost abuse | No accounts, so any caller can burn the budget | Layered limits, global daily cap, provider spend cap |
| "Online" is not proof of reachability | Wi-Fi without internet reports as connected | Gate by connectivity, but always handle request failure |
| API key leak | An APK can be decompiled | Key lives only on the server; the app holds an anonymous token |
| Wrong `date` | Future or misread dates break grouping | Server and app both null a future or unparsable date |

## 8. Open decisions

1. **Hosting target** for `caqu-api` and how secrets are injected.
2. **Model.** Decided: `deepseek-flash` on the DeepSeek platform API, called directly from `caqu-api`,
   thinking disabled, JSON output. `deepseek-v4-pro` has no vision and must not be used. `B09` decides whether
   `deepseek-flash` is accurate enough on real receipts.
3. **DeepSeek data-retention and data-use terms**, and cross-border transfer obligations if the app has
   public users. Read them and write the exact consent wording before launch.
4. **Token storage in the app.** Default: `shared_preferences` (no new dependency). The token only
   gates a rate-limited endpoint. A secure-storage package is the alternative.
5. **Accuracy target** for `B09`. Default: 85% exact-total hit rate on 20 receipts.
6. **Production API URL** to pass as `CAQU_API_BASE_URL`.
