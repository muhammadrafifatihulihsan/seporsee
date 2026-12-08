# Flutter App (`app/`) ↔ Fastify Backend (`api/`) Integration Plan

This document records the architecture, readiness audit, contract gap mapping, and phased rollout plan for connecting the Flutter application (`app/`) to the Fastify backend (`api/`).

## 1. Architecture Overview

- **HTTP & SSE Client (`app/lib/core/network/`)**:
  - `ApiEndpoints` defines all 51 Fastify endpoints 1:1 with `@seporsee/api`.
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
| `03` Register | `/register` | `GET /v1/legal/current`, `POST /v1/auth/register`, `POST /v1/auth/google/{challenges,google}` | Uses exact active `termsVersion`/`privacyVersion`; maps `WEAK_PASSWORD` inline; stores `challengeId` in Riverpod state (never in URL). |
| `04` Verify OTP | `/verify-email` | `POST /v1/auth/email/{verify,resend,address}` | Sends `challengeId` + client UUID `operationId`; updates `challengeId` on resend/change-email; saves returned session on `200`. |
| `05` Login & Reset | `/login` | `POST /v1/auth/login`, `POST /v1/auth/google/{challenges,google}`, `POST /v1/auth/password/{reset-requests,resets}`, `GET /v1/me` | Supports token-based password reset confirmation, `409 ACCOUNT_LINK_REQUIRED`, and post-login `onboardingStep` routing. |
| `06` Legal | `/legal` | `GET /v1/legal/current` | Renders active backend `terms` & `privacy` documents with local ARB fallback when offline. |
| `07`–`09` Onboarding | `/onboarding/{focus,allergies,style}` | `GET /v1/me`, `PATCH /v1/me/preferences` | Maps UI enums to API codes (`daily-nutrition`, `peanut`, `unset`/`concise`/`detailed`); advances `onboardingStep` (`1..4`). |
| `10` Home | `/home` | `GET /v1/home` | Renders Jakarta daily totals (`string \| null`, distinguishing missing vs `0`), 7-day trend, `showHomeSummary: false`, and latest 5 entries. |
| `11` Assistant | `/assistant` | `/v1/conversations*`, `.../messages`, `.../messages/stream` (SSE), `.../preference-proposals/:id/resolve` | Lists/creates/deletes conversations, streams `status`/`delta`/`done`/`error`, renders 4-row comparisons, multi-citations, allergy/education notices, and proposal confirm/dismiss. |
| `12`–`15` Scan & Label | `/scan`, `/scan/confirm`, `/scan/result`, `/scan/label` | `POST /v1/media/uploads` (raw binary), `POST /v1/scans`, `GET /v1/catalog/foods`, `POST /v1/scans/:id/confirmations`, `POST /v1/journal-entries` | Explicit save with UUID `saveId`, `mealType`, and `consumedAt`; deterministic recalculation via `expectedRevision`; decimal-string nutrition values (`fibreG`). |
| `16` History | `/history` | `GET /v1/journal-entries`, `GET /v1/journal-entries/sync`, `GET/PATCH/DELETE /v1/journal-entries/:id`, `POST .../{removals,restorations}`, `GET /v1/media/:id/content`, `DELETE /v1/journal-entries/:id/media` | Cursor pagination, optimistic locking (`expectedVersion`), 5-minute undo (`restoreUntil`), private Bearer image loading with `410 MEDIA_EXPIRED` placeholder fallback. |
| `17` Profile | `/profile` | `GET /v1/me`, `PATCH /v1/me/{profile,preferences}`, `GET /v1/me/data-summary`, `GET/DELETE /v1/me/media`, `POST /v1/me/deletions`, `GET /v1/me/deletions/status`, `POST /v1/auth/google/link`, `POST /v1/auth/logout` | Uses `hasPassword` & `googleLinked` from `GET /v1/me`; enforces `'HAPUS AKUN'` + password confirmation on account deletion and clears local session. |

## 3. Phased Execution Checklist

- **Phase 0 (Foundation & API pre-integration):** Raise Fastify `requestTimeout` (`30s`), add `hasPassword` & `googleLinked` to `GET /v1/me`, guard production `seed.ts`, sync `storage.md`, add Flutter core HTTP/SSE/session/storage infrastructure and unify bottom-nav routes.
- **Phase 1 (Splash, Legal, & Auth):** Live `GET /v1/legal/current`, email registration/OTP/resend/change-email (`challengeId` + `operationId`), login, password reset confirmation, logout, and startup session/onboarding routing.
- **Phase 2 (Onboarding, Profile, & Google Sign-In):** Unify focus/allergy enums, connect Onboarding `07`–`09` and Profile `17` (`data-summary`, server media management, `HAPUS AKUN` + password + receipt status), and Google native sign-in/linking flow.
- **Phase 3 (Home & History):** Connect `HomeScreen` to `GET /v1/home` and `HistoryScreen` to live journal CRUD, pagination, 5-minute undo, and Bearer private media loader (`410` fallback).
- **Phase 4 (Scan, Catalog, & Media):** Connect camera/gallery picker, raw binary media upload, meal scan + candidate review + catalog search + confirmation, label scan + full nutrient editor, and explicit idempotent journal save (`saveId`).
- **Phase 5 (Assistant SSE, Multi-Turn, & RAG):** Upgrade backend assistant with multi-turn context & persisted confirmed preference proposals; connect `AssistantScreen` with conversation management, SSE streaming, citations, comparison table, proposal resolution, and `Tanya AI` deep links.
- **Phase 6 (Verification & Hardening):** Run full Flutter + API verification suites, check local integration / live staging boundaries, and report exact passed vs external-dependency checks.
