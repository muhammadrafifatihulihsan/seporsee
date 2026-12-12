# Flutter App (`app/`) ↔ Fastify Backend (`api/`) Integration Plan

This document records the architecture, readiness audit, contract gap mapping, and phased rollout plan for connecting the Flutter application (`app/`) to the Fastify backend (`api/`).

## 1. Architecture Overview

- **HTTP & SSE Client (`app/lib/core/network/`)**:
  - `ApiEndpoints` defines paths used by the Flutter client.
  - `SeporseeApiClient` wraps `package:http` with `Authorization: Bearer` injection, structured Fastify `{ error, message, requestId }` parsing (`ApiException`), raw binary upload/download (`/v1/media/uploads`, `/v1/media/:id/content`), incremental `POST` Server-Sent Events parsing (`SseEvent`), and a **single-flight refresh mutex** (`POST /v1/auth/refresh`) so concurrent `401` calls never trigger server-side refresh token reuse revocation.
- **Session & Local Preferences (`app/lib/core/auth/`)**:
  - `SessionStorage` (`SecureSessionStorage` via `flutter_secure_storage` in runtime, `InMemorySessionStorage` in tests) stores `{ accountId, accessToken, refreshToken, accessExpiresAt, refreshExpiresAt }`.
  - `AppPreferencesStorage` (`SharedPreferencesAppStorage`) stores `hasSeenGettingStarted` and per-account journal sync cursors (`change_seq`).
- **Environment & Android Networking**:
  - Default `AppEnv.apiBaseUrl` is `http://127.0.0.1:8888` (override with `--dart-define=API_BASE_URL=http://10.0.2.2:8888` on Android emulator or `https://api.rafitesting.cloud` on staging/production).
  - `AndroidManifest.xml` declares `INTERNET`, and `src/debug/AndroidManifest.xml` enables cleartext traffic only in debug builds.

## 2. Screen-to-API Contract Map (Screens `01`–`17`)

| Screen | Route | Backend Endpoints | Key Contract Invariants |
| --- | --- | --- | --- |
| `01` Splash | `/` | `POST /v1/auth/refresh`, `GET /v1/me` | Routes by `onboardingStep` (`1` focus → `2` allergies → `3` style → `4` home), `/login`, or `/getting-started`. |
| `02` Getting Started | `/getting-started` | *(Local only)* | Persists `hasSeenGettingStarted`. |
| `03` Register | `/register` | `GET /v1/legal/current`, `POST /v1/auth/register`, `POST /v1/auth/google/challenges`, `POST /v1/auth/google`, `GET /v1/me` | Uses the active legal versions, maps `WEAK_PASSWORD` inline, and keeps `challengeId` out of the URL. Google continues from the saved onboarding step and opens Home when onboarding is complete. |
| `04` Verify OTP | `/verify-email` | `POST /v1/auth/email/{verify,resend,address}` and the same Google flow as registration | Sends `challengeId` and client UUID `operationId`, updates the challenge on resend or email change, and saves the returned session. The Google alternative uses the same onboarding destination as registration. |
| `05` Login & Reset | `/login` | `POST /v1/auth/login`, `POST /v1/auth/google/{challenges,google}`, `POST /v1/auth/password/{reset-requests,resets}`, `GET /v1/me` | Supports token-based password reset confirmation, `409 ACCOUNT_LINK_REQUIRED`, and post-login `onboardingStep` routing. |
| `06` Legal | `/legal` | `GET /v1/legal/current` | Renders active backend `terms` & `privacy` documents with local ARB fallback when offline. |
| `07`–`09` Onboarding | `/onboarding/{focus,allergies,style}` | `GET /v1/me`, `PATCH /v1/me/preferences` | Maps UI enums to API codes (`daily-nutrition`, `peanut`, `unset`/`concise`/`detailed`); advances `onboardingStep` (`1..4`). |
| `10` Home | `/home` | `GET /v1/home` | Renders Jakarta daily totals (`string \| null`, distinguishing missing vs `0`), 7-day trend, `showHomeSummary: false`, and latest 5 entries. |
| `11` Assistant | `/assistant` | `/v1/conversations*`, `.../messages`, `.../messages/stream` (SSE), `.../preference-proposals/:id/resolve` | Lists/creates/deletes conversations, streams `status`/`delta`/`done`/`error`, renders 4-row comparisons, multi-citations, allergy/education notices, and proposal confirm/dismiss. |
| `12`–`15` Scan & Label | `/scan`, `/scan/confirm`, `/scan/result`, `/scan/label` | `POST /v1/media/uploads` (raw binary), `POST /v1/scans/label-analysis`, `POST /v1/scans`, `GET /v1/catalog/foods`, `POST /v1/scans/:id/confirmations`, `POST /v1/journal-entries` | Local detection routes the photo. Label vision reads an uploaded scan draft. The user reviews the extraction, the API calculates the confirmed portion, and the journal saves the confirmed revision on request. |
| `16` History | `/history` | `GET /v1/journal-entries`, `GET /v1/journal-entries/sync`, `GET/PATCH/DELETE /v1/journal-entries/:id`, `POST .../{removals,restorations}`, `GET /v1/media/:id/content`, `DELETE /v1/journal-entries/:id/media` | Cursor pagination, optimistic locking (`expectedVersion`), 5-minute undo (`restoreUntil`), private Bearer image loading with `410 MEDIA_EXPIRED` placeholder fallback. |
| `17` Profile | `/profile` | `GET /v1/me`, `PATCH /v1/me/{profile,preferences}`, `GET /v1/me/data-summary`, `GET/DELETE /v1/me/media`, `POST /v1/me/deletions`, `GET /v1/me/deletions/status`, `POST /v1/auth/google/link`, `POST /v1/auth/logout` | Uses `hasPassword` & `googleLinked` from `GET /v1/me`; enforces `'HAPUS AKUN'` + password confirmation on account deletion and clears local session. |

## 3. Phased Execution Checklist & Verification Status

- [x] **Phase 0 (Foundation & API pre-integration):** Raised Fastify `requestTimeout` (`30s`), added `hasPassword` & `googleLinked` to `GET /v1/me`, guarded production `seed.ts`, synced `storage.md`, added Flutter core HTTP/SSE/session/storage infrastructure (`SeporseeApiClient`, single-flight refresh mutex, `SecureSessionStorage`, `SharedPreferencesAppStorage`), fixed default port (`8888`), added Android `INTERNET` + debug cleartext config, and unified bottom-nav routes.
- [x] **Phase 1 (Splash, Legal, & Auth):** Live `GET /v1/legal/current`, email registration/OTP/resend/change-email (`challengeId` in memory + UUID `operationId`), login with `onboardingStep` routing, token-based password reset confirmation dialog, logout, and `RemoteSplashStartupRepository`.
- [x] **Phase 2 (Onboarding, Profile, & Google Sign-In contract):** Unified focus/allergy mappers + `ExplanationStyle.unset`, connected Onboarding `07`–`09` (`onboardingStep` 2–4) and Profile `17` (`data-summary`, server media deletion `DELETE /v1/me/media`, `HAPUS AKUN` + password + receipt status, Google link action).
- [x] **Phase 3 (Home & History):** Connected `HomeScreen` to `GET /v1/home` (handling `null` vs `0` and `showHomeSummary: false`) and `HistoryScreen` to live journal CRUD, cursor pagination, 5-minute undo (`removals`/`restorations`), permanent delete, sync delta (`change_seq`), and Bearer private media loader (`410` fallback).
- [x] **Phase 4 (Scan, Catalog, & Media):** Added `image_picker` + Android `CAMERA` permission, raw binary media uploads (`scan_draft` & `journal_photo`), meal scan + catalog search + confirmation + gram input, label scan + confirmation, and explicit idempotent journal save (`saveId`).
- [x] **Phase 5 (Assistant SSE, Multi-Turn, & RAG):** Upgraded backend assistant with multi-turn recent history, persisted confirmed preference proposals in account context, and safe DeepSeek-to-local fallback; connected `AssistantScreen` with conversation history/create/delete, SSE streaming (`status`/`delta`/`done`/`error`), 4-row comparison table, multi-citations, separated allergy/education notices, preference proposal resolution, and `Tanya AI` deep links.
- [ ] **Phase 6 (On-Device Native Capabilities & Live Staging Verification — Remaining):**
  - Native Android Google Credential Manager adapter (`google_sign_in` + SHA-1 + `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`).
  - On-device ML Kit food gate, local Latin OCR parser, and optional speech-to-text dictation.
  - Persistent SQLite/Drift offline outbox queue & background photo cache manager.
  - Live integration run against local PostgreSQL + SeaweedFS + Mailpit (`pnpm api:doctor`, `pnpm api:test:postgres`, `pnpm api:test:mailpit`, `pnpm api:test:s3`) and staging `https://api.rafitesting.cloud` with production legal/catalog/PDF data.

## 4. Verification Snapshot

- `python -B .agents/verify-skills.py --bootstrap`: passed (1111 tracked files, 81 pinned skill bundles).
- `pnpm api:lint`, `pnpm api:typecheck`, `pnpm api:build`, `pnpm api:test`: passed (**45/45** tests; `pnpm api:doctor` skipped/failed with `ECONNREFUSED 127.0.0.1:55432` because local Postgres service was not started).
- `dart format`, `flutter analyze --fatal-infos`, `flutter test`, `flutter build web`: passed (**92/92** tests; `✓ Built build\web` & Wasm dry run succeeded).

### Local reads for journal estimates

Flutter can reuse immutable meal details previously fetched for a journal entry. The API remains authoritative. The encrypted cache stores up to 20 revisions for the account, keyed by scan ID and revision. It reads the pinned revision on a cache hit and requests the API on a miss. Ending the session clears the cache. Permanent entry deletion evicts the corresponding local revision. Package journal values already come from the entry response.

The reviewed food catalog could use a short-lived search cache keyed by query, preparation, and limit. Journal lists and Home totals depend on sync, new entries, edits, deletions, and the Jakarta date. Persisting those screens for offline reading would require freshness and tombstone handling. The current change keeps their existing refresh behavior.

### Result advice and package details

`GET /v1/home` includes `guidanceTotals` for the Jakarta day when the daily summary is enabled. Each nutrient must be known for every active entry that day. The result combines those totals with complete values from the selected portion. It compares available nutrients to the general column of [BPOM Regulation 10/2026, Appendix III](https://www.gpfarmasi.id/po-content/uploads/Peraturan_BPOM_Nomor_10_Tahun_2026.pdf#page=55) and suggests a next meal choice. The account does not provide an individual nutrient target.

Photo analysis can use [DeepSeek Search](https://api-docs.deepseek.com/guides/search/index.html) when a candidate is missing a direct food record. The search query contains allowlisted food terms. An equivalent needs textual corroboration and an exact published record for the same preparation before contributing nutritional values. Label category and description are optional metadata in the confirmed label and journal response. Saving opens History. Retries within the active app session reuse the original journal submission body.
