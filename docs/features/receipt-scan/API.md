# API.md — Receipt Scan contract

Source of truth for the wire format. If the backend or the app disagrees with this file, this file
wins and the other side is the bug. Change it first, then the code.

- Base path: `/api/v1`. HTTPS only in production.
- All bodies are JSON except the scan upload (`multipart/form-data`).
- Compatibility rule: only **additive** changes inside `v1` (new optional response fields). The app
  ignores unknown response fields. A breaking change means `/api/v2`.

---

## 1. Conventions

| Topic | Rule |
|---|---|
| Money | Integer rupiah. Never a float, never a formatted string |
| Dates | `YYYY-MM-DD`, a calendar day with no timezone |
| Currency | Always `"IDR"` in v1 |
| Null | A field the server could not read is `null`, not `0` and not `""` |
| Error `code` | English, stable, used by app logic |
| Error `message` | Indonesian, end-user readable |
| Auth | `Authorization: Bearer <token>` on every route except `POST /devices` and `GET /health` |

---

## 2. `POST /devices`

Registers an anonymous device. The app calls it once, on first scan.

Request: no body.

```json
201 Created
{
  "device_id": "0b6f2c1e-8a8e-4c7e-9a52-3f3b1c7d1e10",
  "token": "1|plain-text-token-shown-once"
}
```

- The token is returned exactly once. The app stores it.
- Rate limit: 5 per hour per IP (configurable).

---

## 3. `POST /receipts/scan`

Headers: `Authorization: Bearer <token>`, `Accept: application/json`.
Body: `multipart/form-data`.

| Field | Type | Rules |
|---|---|---|
| `image` | file | required; real MIME `image/jpeg`, `image/png` or `image/webp`; max 4 MB |
| `categories[]` | string | optional; max 20 items; each 1–40 chars; defaults to the server's built-in list |

Default categories: `Makanan`, `Belanja`, `Transport`, `Hiburan`, `Tagihan`, `Kesehatan`,
`Pendidikan`, `Lainnya`. The app sends its own list because users can create categories.

```json
200 OK
{
  "merchant": "Indomaret",
  "date": "2026-10-14",
  "subtotal": 41000,
  "tax": 6500,
  "discount": null,
  "total": 47500,
  "category_suggestion": "Makanan",
  "currency": "IDR",
  "items": [
    {"name": "Indomie Goreng", "qty": 2, "price": 3500},
    {"name": "Teh Botol", "qty": 1, "price": 5000}
  ]
}
```

| Field | Type | Meaning |
|---|---|---|
| `merchant` | string or null | Store name; the app uses it as `judul` |
| `date` | string or null | `YYYY-MM-DD`; null if unreadable, unparsable, or in the future |
| `subtotal` | integer or null | Amount before `tax` and `discount`; null when unreadable |
| `tax` | integer or null | Total tax or service charge printed on the receipt (PB1, PPN); null when none |
| `discount` | integer or null | Total discount as a positive integer; null when none |
| `total` | integer or null | Final amount paid, `1` to the server's configured maximum; never `0`. `subtotal + tax − discount` when all are known |
| `category_suggestion` | string or null | Exactly one of the allowed names, or null |
| `currency` | string | `"IDR"` |
| `items` | array or null | Line items; null when none could be read. Each entry is `{"name", "qty", "price"}` with `price` the per-unit integer rupiah. The app treats the list as informational: it never recomputes `total` from it |

**A partial result is a success.** `200` with some `null` fields is normal. The app prefills what it
got and the user completes the rest. An `items` entry with an unreadable field is dropped, not
failed: a bad row costs one row, never the whole result.

---

## 4. `GET /health`

```json
200 OK
{ "status": "ok" }
```

No auth. Never calls the AI provider.

---

## 5. Errors

One shape for every error:

```json
{ "error": { "code": "rate_limited", "message": "Batas pemakaian tercapai." } }
```

| HTTP | `code` | When | App behaviour |
|---|---|---|---|
| 401 | `unauthenticated` | Missing or invalid token | Re-register once, retry once |
| 413 | `image_too_large` | File over the limit | Message, user retries with another photo |
| 422 | `validation_failed` | Bad file type or bad `categories` | Message |
| 422 | `not_a_receipt` | The image is not a receipt | Message, suggest a clearer photo |
| 429 | `rate_limited` | Any cap reached; `Retry-After` header present | Message |
| 502 | `provider_error` | The AI provider failed or returned unusable output | Message, manual entry |
| 504 | `provider_timeout` | The provider did not answer in time | Message, manual entry |

---

## 6. Client-side validation (trust boundary)

The app must not trust the response. Before building a draft it checks:

| Field | Check | On failure |
|---|---|---|
| `total` | integer, `> 0` | treat as missing |
| `subtotal`, `tax`, `discount` | integer, `> 0` | treat as missing |
| `date` | parses as a real calendar date, not after today | treat as missing |
| `merchant` | string, trimmed, at most 100 chars after truncation | treat as missing if empty |
| `category_suggestion` | equals (case-insensitive) one of the user's category names | treat as missing |
| `items[i]` | `name` trimmed, 1–100 chars; `qty` integer `>= 1`; `price` integer `> 0` | drop the row; null when no row survives |

## 7. Limits (defaults, all configurable on the server)

| Limit | Default |
|---|---|
| Image size | 4 MB |
| Items per scan | 50 rows; extras are dropped, never failed |
| `categories[]` | 20 items, 40 chars each |
| Device registration | 5 / hour / IP |
| Scan, burst | 5 / minute / device |
| Scan, daily | 30 / device, 100 / IP |
| Global daily cap | 2000 scans |
| Request timeout (client) | 45 s |
| Provider timeout (server) | 20 s per attempt, at most one retry (worst case about 41 s, under the client's 45 s) |
