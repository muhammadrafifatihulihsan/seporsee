# Design

## Context

[Proposal](proposal.md) defines the Android prototype. At bootstrap commit `616937b`, TypeScript supplied `GET /` and `GET /health`, and Flutter displayed local status. The [PRD v1.1](../../../docs/product/seporsee-prd-v1.1.md) gives domain context. The [SVG masters and rendered PNGs](../../../assets/ui-design/README.md) establish the screen and component scope. This change specifies prototype behavior where the earlier PRD assigned a different phase or left a decision open.

| PRD direction | Prototype decision |
| --- | --- |
| Scan history and journal are distinct | Use one journal history of explicitly saved entries. Temporary scan results are available in the active flow. |
| Media lifetime open | Server journal media expires ten days after the save action. Entry data on the server and the app-private local copy remain subject to user control. |
| Voice Mode includes spoken conversation and playback | The microphone is for optional scan-description dictation. Full voice and TTS are deferred. |
| OCR, journal and summary have later phases | Include the three designed features with email/OTP and Google account access. |
| Web learning, CMS and barcode catalog | Track separately. Internal PDF intake needs no management UI. |

## Goals / Non-Goals

- Test every backend-dependent design component and keep client responsibilities explicit. Share the scan contract across camera, gallery, label shortcut and assistant camera.
- Verify confirmed data, nutrition lineage, media lifecycle and personalization independently of model guesses.
- Measure provider performance on fixtures. Begin with a single TypeScript service and independently scheduled jobs. Web management and model weight training are later initiatives.

## Decisions

### 1. Service and data boundaries

Preserve the pnpm workspace and API entry points. Use Fastify on Node.js with TypeScript and PostgreSQL for resource ownership, result versions and atomic journal operations. Development uses local PostgreSQL and SeaweedFS with `api/.local/uploads/`. Production uses managed PostgreSQL, initially Supabase subject to release gates, and private Cloudflare R2. Target `api.rafitesting.cloud`. Journal data and photos have separate private, persistent storage on Flutter per account. Use independent cleanup jobs built from the same server source. [Architecture](../../../docs/engineering/backend/architecture.md) · [Object keys](../../../docs/engineering/backend/storage.md) · [Deployment](../../../docs/engineering/backend/deployment.md)

| Data | Minimum state |
| --- | --- |
| Identity and preferences | Account ID, provider identity, verification, accepted legal versions, onboarding progress, focuses, allergy state, explanation style, home-summary visibility. |
| Draft and analysis revisions | Owner, scan type, state, candidates and origins, corrections, serving basis and catalog/calculation versions. Server draft lifetime is short. |
| Journal entry | Save ID, owner, consumed time and portion, meal type, result revision, value snapshot and source references. |
| Media | Private ID, owner, draft or entry relationship, state and `expiresAt`. Every relevant server original and derivative shares its journal deadline. |
| Knowledge and evaluation | Catalog row, source version, page or passage, proposed candidate, operator/user correction and review state. Personal journal, chat and cross-user evaluation have distinct purposes and access controls. |

### 2. Identity and preferences

Google Credential Manager opens the Android account picker. Fastify validates signature, issuer, audience, expiry, provider subject and the replay protection specified in the [auth guide](../../../docs/engineering/backend/auth.md). Then it issues seporsee sessions. For email accounts, use Argon2id and send six-digit registration OTP using Mailpit locally and Resend HTTPS in staging and production. OTP and reset challenges are purpose-bound, rate-limited and single-use. Responses for account recovery protect against enumeration. Logout and confirmed account deletion revoke affected sessions. Both register paths record versions of accepted legal documents, and those documents are accessible before login.

Store multiple focus selections. The profile summary shows a primary focus when chosen or a count. Preserve predefined and custom allergens, with exclusive **Tidak ada** and an independent unanswered state. Explanation style shapes response presentation. The home-summary toggle controls visibility. Use a local sample avatar. Support nickname, preference and allergen updates, and reverify an address change if a profile email update is exposed.

### 3. Input, recognition, and nutrition

The Android viewfinder uses a 3:4 portrait frame. Home, Scan, and Assistant share photo preparation and eligibility. On Android API 28 and later, the platform decoder reads the file and scales it before passing an oriented SDR JPEG to ML Kit. The local image is bounded to 1,920 pixels on the longest side. General scans run food classification followed by Latin OCR, using label evidence when both checks match. The label shortcut runs OCR. OCR orders words left to right and recognizes nutrition table keywords or a composition heading with multiple food ingredient markers. Distinguish unreadable files, unavailable checks, and photos with no relevant evidence. An eligible upload is at most 1,280 pixels on the longest side and 5 MiB. Re-encoding removes EXIF, including location data.

```text
Camera / Gallery / Assistant camera
  → local gate after capture or selection
     → eligible meal → review details + compress → DeepSeek vision
         → candidates → confirm/correct → catalog match → estimate
     → nutrition table evidence → local OCR → review/correct → label calculation
     → unclear or unrecognized → retake guidance
  → result → Tanya AI and/or Tambahkan ke Jurnal
```

- **Meal path.** Use the ML Kit classified food signal as an eligibility gate. Use bounding boxes and detection state as local camera guidance. Keep preview frames local. After reviewing portion, cooking method and description, the user taps **Analisis dengan AI**, then the client sends the compressed photo. DeepSeek Flash proposes possible food identities and components. Allow confirmation, name or cooking-method changes, component addition/removal and manual lookup for eligible uncertain meals. Image evidence alone cannot determine exact weight, oil, or hidden ingredients.
- **Label path.** Prefer table/packaging evidence during auto-detection. A likely unreadable label stays in the label retake flow. The dedicated shortcut focuses on nutrition-table evidence. Run Latin OCR on a sharp image or crop and normalize spaces and decimal commas. Require combined structure such as `Informasi Nilai Gizi`, `Takaran Saji` or `Jumlah per Sajian`, plus numeric rows and units such as `Energi`, `Protein`, `Lemak`, `Gula`, `Serat`, and `Natrium`. Support applicable `g`, `mg`, `ml` and `kkal` units and different serving bases. A brand, barcode, isolated nutrition keyword or unrelated text is insufficient. Try rotation/crop/contrast when useful. Request a retake when essential fields stay illegible. Provide individual or bulk edits for eligible labels. Keep sodium and salt separate. Show package totals only on known serving basis and count.
- **Nutrition calculation.** Match alias, raw/cooked condition, preparation, edible portion, and basis. For values per 100 g of edible portion, multiply each source value by normalized edible grams divided by 100. Sum available ingredients with a partial-data marker where needed. Prefer matching TKPI records, product labels for corresponding packaged entries, and compatible supplementary datasets or explainable recipe assumptions. Include oil/seasoning when the evidence or an explicit source-based assumption supports it. Version sources and method. Display a range or **Cukup**/**Moderat** only where reviewed thresholds and context support it.
- **Image quality and server validation.** OCR runs before aggressive compression. Choose resize rules by purpose. Strip location EXIF from uploaded variants. Validate actual file type, byte and decoded limits, schema and ownership independently in Fastify. Label calculation can send structured values alone, and the user may upload a photo when saving. Bind model results to the input revision to prevent stale responses from overwriting newer edits.

### 4. Save, sync, and delete

Create one stable save operation ID per confirmed **Tambahkan ke Jurnal**. Start the ten-day deadline at the save action. Normalize plausible device timestamps and cap future timestamps at first server receipt. For delayed offline sync after expiry, save entry data and skip server media. Retries, edits, reads and second-device downloads preserve the original deadline. Save explicit journal data and the photo locally before sync. Surface a pending state and retry with the same operation ID.

At `expiresAt`, stop serving the server image and derivatives. Signed URLs must end no later than the same instant. An independent job deletes the covered objects, retries safely and reports deletion lag. Keep entry, nutrition and source versions accessible. Render the account's local file, then active server media, then a bundled placeholder. An explicit user deletion synchronizes to devices and removes local copies in scope. Automatic expiry affects server media only.

Show one timeline with date, meal type, portion, **Lihat hasil analisis** and **Tanya AI**. Merge client and server data by stable ID. Use server revision/cursor and deletion markers to avoid restoring deleted entries with an old client. Store timestamps as instants and group business days in `Asia/Jakarta`. Seven-day summaries identify dates, energy, entry count and completeness. Keep cache, results and photos private to the account. Images past the server deadline use a placeholder after reinstall if there is no local copy.

### 5. Assistant, preferences, and sources

Classify intent, authorize requested result/journal references and retrieve the minimum relevant context. Use explicit preferences, relevant confirmed journal aggregates and active messages. Apply recorded allergy constraints and explain unknown ingredients. Sweet taste and numeric sugar are separate facts. Infer patterns only with a measured window and sufficient evidence, using comparable periods for relative trends. Address a current request such as “hari ini ingin yang manis” in the session. Ask before saving a durable preference inferred from chat. Entry edits, deletion and allergy or profile changes affect subsequent retrieval.

Start with DeepSeek Flash on suitable vision and chat benchmarks. Internal tools read catalog, calculation/comparison, journal summaries and reviewed sources. Validate documented provider endpoints and model capabilities before real staging use. Bound tool loops and validate owner, schema, values and citations before presenting paragraph, table, warning or citation blocks. **Tanya AI** from history references the result version. Accessible structured data remains usable after server photo expiry. Benchmark Pro for difficult text, Tool Search once the real tool catalog warrants it, and DeepSeek ASR for Indonesian if local dictation underperforms. Store user-approved transcript text and process audio temporarily.

The chat composer uses consultation for ordinary text and comparison for explicit comparison requests. It accepts two same-kind photos, either prepared meals or packaged products. The first attachment stays local. Sending uploads both approved photos as private scan drafts and supplies their IDs to the existing SSE operation. The server verifies ownership and expiry and passes the two images to Flash vision for a qualitative comparison. Nutrition figures still require structured evidence.

The chat room fills the space between the shared branded header and bottom navigation. Opening the system gallery leaves the chat route and draft in place. Taking a photo uses the shared camera in a dedicated attachment route without the main tab bar. The main Scan viewfinder keeps framing guides and includes instructions when permissions or processing need attention. ML Kit Image Labeling checks the full image when object detection yields no food classification. Latin OCR groups neighboring fragments on each row before reading them left to right.

Image Labeling accepts one strong food label or two distinct supporting food labels. Packaging OCR compensates for tilted rows and may reread a small image at higher scale when nutrient values are missing. A usable value from the first read takes priority.

The app restores the account's latest conversation when the room first opens. Inference receives the opening exchange and up to sixteen recent messages in chronological order. If DeepSeek reports a length limit or returns invalid JSON, the adapter retries once within the same timeout. The client displays only the final validated answer and retains the draft when delivery fails. A reply may use short paragraphs, bold phrases, lists, and occasional emoji in casual exchanges.

SSE sends a processing status and then a validated answer. The client displays pending messages immediately and builds visible messages lazily. Public recipe or menu queries can use the [DeepSeek Search API](https://api-docs.deepseek.com/api/search/). Queries use allowlisted food terms. Web sources are identified separately from curated nutrition sources and the search request contains no journal entries, profile or images.

### 6. PDFs, catalog versions, and evaluation

Use private team PDF intake with provenance, rights or license, hash, language, publisher, page, edition, review status and timestamp. Separate extraction and review from publishing. Chunk explanatory PDFs with page-level citation IDs. Normalize and validate composition tables, including units and serving basis, before versioned publication. Exclude unpublished and revoked references from current guidance. Start with text retrieval and metadata filters. Evaluate semantic retrieval if citation quality and coverage warrant it.

Measure pre-correction candidates and post-correction outcomes by model, parser, prompt and catalog version. Store only field-level correction signals needed for approved improvements. Select cross-user examples based on agreed purpose, authority, minimization, applicability and human review. Separate a fixed evaluation holdout from tuning data. Use synthetic and team-approved sources first. Owner-only journal context is distinct from development use of user data. Approve the applicable policy and provider retention before any real-data pilot. Keep keys server-side and keep real photos, audio, chat and credentials out of Git.

### 7. Screen map and HTTP contract

| Screen | Design assets | Data, action, and client responsibility |
| --- | --- | --- |
| 00 Design system | [SVG](../../../assets/ui-design/svg/00-design-system-and-components.svg) · [PNG](../../../assets/ui-design/preview/00-design-system-and-components.png) | Form errors and OTP use the API contract. Confirm permanent removal, and support a distinct undo for removing a journal item. Navigation states, icons and nutrition chart visuals render locally. |
| 01 Splash | [SVG](../../../assets/ui-design/svg/01-splash-screen.svg) · [PNG](../../../assets/ui-design/preview/01-splash-screen.png) | Restore the session and obtain onboarding status. Distinguish expired credentials from network failure. Logo, slogan and progress indicator remain client-owned. |
| 02 Getting Started | [SVG](../../../assets/ui-design/svg/02-getting-started.svg) · [PNG](../../../assets/ui-design/preview/02-getting-started.png) | Local illustration, copy and **Mulai Sekarang** navigation to auth. |
| 03 Registration | [SVG](../../../assets/ui-design/svg/03-daftar-akun.svg) · [PNG](../../../assets/ui-design/preview/03-daftar-akun.png) | Nickname, email, password, legal consent versions, and Google signup. Show/hide is local. The password hint reads “15–128 karakter. Spasi boleh dipakai.” Show the `WEAK_PASSWORD` error beside the password field. |
| 04 Email OTP | [SVG](../../../assets/ui-design/svg/04-verifikasi-otp-email.svg) · [PNG](../../../assets/ui-design/preview/04-verifikasi-otp-email.png) | Destination address and **Ubah**, six-digit input, resend countdown, expiry and attempts, delivery guidance, and the separate Google alternative. |
| 05 Login | [SVG](../../../assets/ui-design/svg/05-login-masuk.svg) · [PNG](../../../assets/ui-design/preview/05-login-masuk.png) | Password login, password reset, Google, legal links, and session. Tab navigation and password reveal remain local. |
| 06 Terms and privacy | [SVG](../../../assets/ui-design/svg/06-syarat-ketentuan-dan-privasi.svg) · [PNG](../../../assets/ui-design/preview/06-syarat-ketentuan-dan-privasi.png) | Render both effective legal versions with dates, education/estimate/allergy limitations, data purposes and access, retention and deletion. |
| 07 Focus | [SVG](../../../assets/ui-design/svg/07-onboarding-1-fokus.svg) · [PNG](../../../assets/ui-design/preview/07-onboarding-1-fokus.png) | Multiple focus choices, saved progress, continue and skip. |
| 08 Allergies | [SVG](../../../assets/ui-design/svg/08-onboarding-2-alergi.svg) · [PNG](../../../assets/ui-design/preview/08-onboarding-2-alergi.png) | Standard chips, custom ingredient add/remove, exclusive **Tidak ada**, skip and photo limitations. |
| 09 Explanation and journal | [SVG](../../../assets/ui-design/svg/09-onboarding-3-gaya-belajar.svg) · [PNG](../../../assets/ui-design/preview/09-onboarding-3-gaya-belajar.png) | Explanation preferences, summary visibility toggle, complete or skip. |
| 10 Home | [SVG](../../../assets/ui-design/svg/10-beranda.svg) · [PNG](../../../assets/ui-design/preview/10-beranda.png) | Today's energy/macros and source context, seven-day energy trend, newest entries, and scan, gallery, assistant and label shortcuts. Graph rendering and navigation are local. |
| 11 Assistant | [SVG](../../../assets/ui-design/svg/11-asisten.svg) · [PNG](../../../assets/ui-design/preview/11-asisten.png) | Consultation/comparison, camera, send, comparable table, source cards, educational/allergy notices, local clipboard, and follow-up context. |
| 12 Scan | [SVG](../../../assets/ui-design/svg/12-scan-kamera.svg) · [PNG](../../../assets/ui-design/preview/12-scan-kamera.png) | Local permissions, preview, flash, bounding box, detection status, shutter, gallery and meal/label routing. |
| 13 Meal details | [SVG](../../../assets/ui-design/svg/13-scan-konfirmasi-porsi.svg) · [PNG](../../../assets/ui-design/preview/13-scan-konfirmasi-porsi.png) | Retake, small/medium/large/grams, cooking method, editable optional description and microphone. User chooses analysis and confirms or corrects candidates in detail/result flow. |
| 14 Meal result | [SVG](../../../assets/ui-design/svg/14-scan-hasil-estimasi.svg) · [PNG](../../../assets/ui-design/preview/14-scan-hasil-estimasi.png) | Edit portion, energy estimate and supported range, macros, fibre/sodium, cited calculation notes, **Tanya AI** and **Tambahkan ke Jurnal**. |
| 15 Label result | [SVG](../../../assets/ui-design/svg/15-scan-label-gizi.svg) · [PNG](../../../assets/ui-design/preview/15-scan-label-gizi.png) | Product name and net weight when known, serving size, warning, individual or all-field edits, per-package summary, confirm/ask and save. |
| 16 Journal history | [SVG](../../../assets/ui-design/svg/16-riwayat.svg) · [PNG](../../../assets/ui-design/preview/16-riwayat.png) | Timeline date, meal type/time, consumed portion, image enlargement, result detail, ask assistant and applicable removal. |
| 17 Profile | [SVG](../../../assets/ui-design/svg/17-profil.svg) · [PNG](../../../assets/ui-design/preview/17-profil.png) | Identity, sample local avatar, profile edit, allergies, preferences, legal documents, stored data and photo controls, logout and account/data deletion. |

These routes are integration candidates. Each slice defines Fastify schemas, accessible Swagger, tests, relevant security cases, and a manual record per `operationId`. Preserve `GET /health`. Use stable errors with an Indonesian message, request ID and validated recoverability hints where applicable. [Swagger and API testing](../../../docs/engineering/backend/api-testing.md)

| Domain | Candidate operations and invariants |
| --- | --- |
| Access | `GET /v1/legal/current`, `POST /v1/auth/register`, `POST /v1/auth/email/verify`, `POST /v1/auth/google`, password login, OTP resend/address change, recovery, refresh and revoke. |
| Profile | `GET /v1/me`, `PATCH /v1/me/profile`, and `PATCH /v1/me/preferences`. Include onboarding state, active settings, consent and confirmed account deletion. |
| Analysis | `POST /v1/scans`, `GET /v1/scans/{id}`, and `POST /v1/scans/{id}/confirmations`. Distinguish pending, correction-needed, confirmed, unavailable and retryable failure. |
| Journal and media | `POST /v1/journal-entries`, list, detail, edit, remove/undo, explicit delete and authorized media reads. Include save ID, timestamps, version, media state, revision and sync cursor. |
| Home | `GET /v1/home` returns summary, trend and latest entries. The client can show a provisional view when local changes are pending. |
| Assistant | `POST /v1/conversations` and `POST /v1/conversations/{id}/messages`. Mode and authorized references enter, typed text/table/warning/source blocks exit. |
| Operator jobs | Document protected PDF intake/review, expiry cleanup, and retry/reconciliation operations separately from the Android surface. |

## Risks / Trade-offs

- **Coarse food signal.** Measure false acceptance and rejection for Indonesian meals, raw ingredients, front-of-pack images, ordinary objects and unready detectors. Use device results to choose thresholds and image limits.
- **Retained copies.** Verify signed URL lifetimes, private caching, object versioning, backup and legal/provider retention. Measure the lag between access cutoff and physical deletion.
- **Sparse journaling.** Describe patterns as observations from recorded entries and distinguish missing data from zero. Test conflicting preferences.
- **Plausible wrong output.** Compare returned claims and citations to authorized sources and calculation results. Keep untrusted OCR, PDF and model text behind validation and tool permissions.
- **Efficiency.** Measure successful outcomes, correction rates, p50/p95, upload bytes, calls, retries, token/cache behavior and citation coverage. Use synthetic fixtures and derive thresholds from evidence.

## Migration Plan

The bootstrap has no product data. Add migrations per slice and validate in a test environment. Promote reviewed sources by version with rollback to the previous active version. Provider outages disable only dependent actions while existing saved entries stay available. Retention and deletion jobs must continue where data already exists.

## Primary references and fixtures

- [ML Kit Object Detection](https://developers.google.com/ml-kit/vision/object-detection) · [Android text recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2/android) · [Android private storage](https://developer.android.com/training/data-storage/app-specific) · [Google ID tokens](https://developers.google.com/identity/gsi/web/guides/verify-google-id-token)
- [DeepSeek vision](https://api-docs.deepseek.com/guides/vision/) · [Responses API](https://api-docs.deepseek.com/api/create-response/) · [Models](https://api-docs.deepseek.com/api/list-models/) · [Tool calls and tool search](https://api-docs.deepseek.com/guides/tool_calls/) · [Context cache](https://api-docs.deepseek.com/guides/kv_cache/) · [ASR](https://api-docs.deepseek.com/guides/asr/) · [TTS](https://api-docs.deepseek.com/guides/tts/)
- [TKPI 2020 from Kemenkes](https://repository.kemkes.go.id/book/668) · [USDA FoodData Central](https://fdc.nal.usda.gov/data-documentation/) · [BPOM nutrition labels](https://jdih.pom.go.id/view/slide/1758/10/2026/07a9e29fbc790b3dd342731eb800cde4) · [Indonesian personal data law](https://peraturan.bpk.go.id/Details/229798/uu-no-27-tahun-2022?id=fnb) · [DeepSeek terms](https://cdn.deepseek.com/policies/en-US/deepseek-open-platform-terms-of-service.html)
- The synthetic biscuit photograph shows **20 g, 110 kcal, about eight servings and salt**. Screen 15 shows **30 g, 140 kcal, four servings and sodium**. Use the first for OCR and the second for UI/calculation. Obtain independent expected values for other design examples. [Synthetic fixtures](../../../assets/illustrations/README.md)
