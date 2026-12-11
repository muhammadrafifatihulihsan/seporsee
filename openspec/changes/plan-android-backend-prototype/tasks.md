# Tasks

Read the [proposal](proposal.md), [design and screen map](design.md), applicable specifications, and [implementation handoff](../../../docs/engineering/backend/handoff.md). Each slice updates Swagger/OpenAPI, automated and defensive security checks, and manual evidence per operation. Keep HTTP, business logic, persistence and adapters reviewable in the owning module. [Module boundaries](../../../docs/engineering/backend/architecture.md#fastify-and-module-boundaries)

## 1. Foundation and accounts

- [x] 1.1 Set up the Fastify factory, PostgreSQL driver, initial migration, error contract, and Swagger/OpenAPI. Preserve `GET /` and `GET /health`. Test `GET /ready`, `/docs`, `/docs/json`, production documentation access, request/response validation, and the error contract.
- [ ] 1.2 Provide versioned legal documents and consent records. Verify public access to the displayed versions and save accepted versions when creating an account.
- [ ] 1.3 Implement email registration, password and OTP delivery to the registration address. Match the Indonesian password hint to the [password policy](../../../docs/engineering/backend/auth.md#email-registration-password-and-recovery). Test password boundaries, single use, changed address, resend, throttling, provider failure and Mailpit delivery.
- [ ] 1.4 Add the native Android Google account picker and account linking. Test wrong audience, expiry, replay, cancellation, address collision and Google signup without seporsee email OTP.
- [x] 1.5 Implement password recovery, login, refresh and session revocation. Test single-use recovery, login with the new password, logout and rejection of revoked sessions.
- [ ] 1.6 Connect onboarding and profile. Test multiple focuses, skipped choices, custom allergens, **Tidak ada**, explanation preference and home-summary toggle.
- [x] 1.7 Set up local PostgreSQL, SeaweedFS S3 with the development uploads volume, and Mailpit. Test startup, isolated test volumes, private buckets, the used S3 operations and local delivery.
- [x] 1.8 Add CI for formatting/lint, types, unit, OpenAPI, local integration, dependency and secret checks. Prove that contract and coverage checks detect an undocumented or untested operation.

**Checkpoint.** Screens 01–09 support registration, login and onboarding. Test pending verification, lost connectivity and exact legal version consent.

## 2. Meal and label scanning

- [ ] 2.1 Prepare a small reviewed catalog and calculation fixtures. Verify preparation and source basis, missing values, mixed ingredients, and source versions.
- [ ] 2.2 Connect camera, gallery, permissions, flash, local ML Kit gate and detection state. Test nonfood photos, mixed plates, front-of-pack photos, labels and a detector that is unready.
- [ ] 2.3 Separate meal resize/compression from label crop/OCR and implement temporary upload. Test removed location metadata, dimensions, file limits, account isolation, retakes and draft cleanup.
- [ ] 2.4 Connect DeepSeek vision for accepted meal photos. Test multiple candidates, unusable output, provider errors, user correction and late responses to superseded revisions.
- [ ] 2.5 Calculate from the confirmed food and portion revision. Test portion-only recalculation with the same image and identity, energy and macro display, and ranges or qualitative labels only when supported.
- [ ] 2.6 Add optional description dictation. Test microphone controls, stopping, transcript edits and fallback to text. Benchmark ASR if device dictation is inadequate.
- [ ] 2.7 Add Latin OCR and the nutrition-table parser. Test clear labels, decimal comma, g/mg, advertising with nutrition words, cropped or blurred label retake, and the different photo versus design fixture values.
- [ ] 2.8 Connect single-row and bulk OCR correction with per-serving and per-package calculation. Test 140 kcal for one serving and 560 kcal for four, unknown serving count and separate sodium/salt fields.
- [ ] 2.9 Verify the shared portrait camera and gallery on Android hardware, including Home and Assistant entry points, rejected photos, product ingredients and compressed uploads.

**Checkpoint.** Screens 12–15 work from camera and gallery. Only an eligible meal photo reaches DeepSeek after **Analisis dengan AI**.

## 3. Journal, media, and home

- [ ] 3.1 Save explicit entries with consumption portion, time, meal type, result version, save ID and a local copy. Verify a scan or assistant question never implies save and retries create one entry.
- [ ] 3.2 Sync entries and private images using the original ten-day deadline. Test a future device clock, late offline sync, before/after expiry access, derivative deletion, and retries after partial failure.
- [ ] 3.3 Implement journal history and photo enlargement with local, active remote, and placeholder priority. Test original device, second device, wrong account, expired photo and still-available results.
- [ ] 3.4 Implement edit, remove with **Urungkan**, and permanent media/result deletion. Verify summaries after undo, sync conflict, cancellation and local cleanup on explicit deletion.
- [ ] 3.5 Implement home, recent entries, energy/macro summaries and seven-day trend. Test Asia/Jakarta date change, missing versus zero, partial values, client/server deduplication, summary visibility and functional shortcuts.
- [ ] 3.6 Connect final account deletion confirmation and cleanup status. Test denial after revocation, cancellation before confirmation, and cleanup of data and derivatives following transient failure.

**Checkpoint.** Screens 00, 10, 16 and 17 reflect actual state. Use an injected clock for the ten-day boundary and keep entry details available after server photos expire.

## 4. Knowledge and assistant

- [ ] 4.1 Implement internal PDF intake, page extraction, review and publishing. Verify a synthetic PDF, unreadable pages, a revoked version, page citations and rollback of the active source.
- [ ] 4.2 Connect basic retrieval and read tools for catalog, labels, scan results and sources. Test untrusted input, owner filtering and unpublished references.
- [ ] 4.3 Connect consultation and comparison modes, attachments, structured response, copy, and follow-up from scan and journal. Verify comparable units, citations, expired photos, invalid output and safe retry.
- [ ] 4.4 Add evidence-based journal patterns, allergen filtering and confirmation of long-term preferences from conversation. Test sparse or conflicting data, entry edits or deletion, changed allergy and general questions that need no journal.
- [ ] 4.5 Record approved quality signals and benchmark fixtures. Report correction counts, OCR success, candidate accuracy, appropriate abstention, citation quality, p50/p95 latency, retries, tokens/cache hits, and Flash/Pro comparison for selected text cases.
- [ ] 4.6 Verify the chat composer with text, matching photo pairs, mixed pairs, expired or foreign media, and conditional public recipe search. Measure time to first status and final validated answer on Android using the configured DeepSeek provider.

**Checkpoint.** Screen 11 and **Tanya AI** from results/history have the correct context. Validate intake with fixtures while awaiting team PDFs.

## 5. Cross-flow verification

- [ ] 5.1 Reconcile Fastify operations, Swagger, security checks and [manual evidence per operation ID](../../../docs/engineering/backend/api-testing.md). Run account → scan → correction → journal → home/history → assistant, including disconnect, expiry, duplicates and recovery. Record accessibility and error-message checks.
- [ ] 5.2 Run `pnpm api:typecheck`, `pnpm api:build`, and `pnpm api:test` from the root with the new suites included. Run `flutter analyze`, `flutter test`, and relevant Android smoke tests. Verify migrations, automatic cleanup and cross-account controls. Record actual commands and results.
- [ ] 5.3 Run the same build in staging with isolated PostgreSQL and R2. Verify Google with the release APK, sender-verified Resend, private R2, protected Swagger, independent cleanup, restore and rollback before real data. Verify `api.rafitesting.cloud` route and TLS during authorized cutover. Record [release evidence](../../../docs/engineering/backend/quality.md#release-evidence).
