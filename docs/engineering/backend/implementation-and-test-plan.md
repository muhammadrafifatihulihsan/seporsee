# Backend implementation and test plan

The Android SVG and PNG audit found five of 34 planned product HTTP operations registered at `5d8401a`. This plan follows the prototype OpenSpec and uses native PostgreSQL, Mailpit and SeaweedFS with synthetic data. Product work lands as runnable modules with OpenAPI, defensive tests and acceptance evidence. The current scope is the backend.

| Checkpoint | Backend deliverable | Verification available now |
| --- | --- | --- |
| [x] Session lifecycle and current account | Shared issuance and bearer validation, current-account read, refresh rotation/reuse detection and device logout. | PostgreSQL and loopback HTTP verified expiry, ownership, simultaneous refresh, predecessor reuse and per-session revocation. |
| [x] Password login | Neutral password login and shared durable throttling by address and request origin. | PostgreSQL verifies valid credentials, wrong and unknown credentials, passphrase preservation and cooldown across case variants. |
| [x] Password recovery | Neutral request, queued email, purpose-bound single-use token and atomic session revocation. | Native Mailpit and PostgreSQL verify dispatch, retry, expiry, concurrent consumption and re-login. |
| [x] Profile and onboarding | Read and update owned profile, focuses, allergies, explanation style, summary visibility and onboarding state. | PostgreSQL tests verify ownership, field validation, concurrent partial updates, skip versus explicit no allergies and monotonic completion. |
| [x] Google identity and Resend transport | Challenge nonce, RS256 Google ID token verification, collision check (`ACCOUNT_LINK_REQUIRED`), authenticated link and Resend HTTPS adapter (`Idempotency-Key`). | PostgreSQL and unit tests verify signup without OTP, replay rejection, wrong audience/issuer/expiry, email collision + link and Resend payload redaction. Approved legal copy and release APK smoke remain staging inputs. |
| [x] Structured label scans | Owned label drafts, confirmations and immutable revisions; normalize per-serving, per-100 g and per-100 ml input to serving, package and consumption amounts. | Tests cover missing versus zero, unknown serving counts, concurrent stale revisions, cross-account access, a serving and a whole package. |
| [x] Reviewed composition catalog | Store source versions, edible basis, preparation, allergens and full-text search to support meal estimates and comparisons. | PostgreSQL verifies published-only visibility (`in_review`/`revoked` excluded) and deterministic calculation with synthetic TKPI-aligned fixtures. |
| [x] Journal save, history and home | Deliberate save of an immutable confirmed revision, stable save ID, list/detail, pagination and Jakarta-day aggregates for both label and meal scans. | PostgreSQL verifies explicit save, concurrent idempotency, ownership, stale drafts, preserved result versions, day rollover and missing versus zero. |
| [x] Journal edits and reversible removal | Versioned edits of the owned entry, removal and five-minute undo without changing the original save or photo deadline. | PostgreSQL verifies stale edits, home recomputation, duplicate saves while removed, concurrent restoration and undo expiry. |
| [x] Journal permanent deletion, cross-device sync and account deletion | Permanent entry deletion with tombstones, change-sequence sync cursor, data summary and receipt-backed account deletion. | PostgreSQL verifies tombstones block old-client re-save (`409`), sync feeds propagate deletions and account deletion revokes sessions and issues short-lived header receipts. |
| [x] Meal recognition and private media | Bounded JPEG/PNG uploads with EXIF stripping, SeaweedFS/R2 SigV4 client, meal candidates and deterministic recalculation, original ten-day deadline, early deletion and cleanup job. | Unit, PostgreSQL and native SeaweedFS (`api:test:s3`) tests verify EXIF removal, owner-only streaming, `410` after expiry/delete, injected-clock cleanup and portion-only meal recalculation without re-calling vision. |
| [x] Knowledge PDF RAG and nutrition assistant | Private PDF intake (`pdfjs-dist`), page provenance, review/publish/revoke/rollback, full-text RAG search, owned conversations, per-100 g comparisons, allergy notices and confirmation-gated preference proposals. | Unit and PostgreSQL tests verify synthetic PDFs and the local 8-page BGN Standar Gizi PDF (`in_review` excluded, page-cited retrieval after publish, immediate removal on revoke), Screen 11 Tempe comparison, expired-photo follow-up and cross-account `404`. |
| [ ] Release verification | Isolated staging, hosted CI, approved data, hosted cleanup, ingress, backups/restore and rollback. | Keep local and provider results distinct. Re-run the full verified backend flow against the same release artifact. |

## Inputs for real-provider acceptance

| Input | Required for |
| --- | --- |
| Approved Terms and Privacy text, document versions and effective dates | Publish the legal pair and test consent with the release copy. Synthetic versions already cover the local contract. |
| OAuth project, Android package and signing fingerprints, expected audience/client IDs and test users | Verify the release-signed Google exchange and account linking. Share public identifiers in an approved channel and keep provider secrets in server-side secret storage. |
| Resend test sender with verified domain, scoped key and test inboxes | Verify actual delivery and provider failure handling without contacting customers. |
| Isolated staging PostgreSQL, private R2 bucket with scoped access and a dedicated DeepSeek staging key with agreed quota | Verify provider interoperability, ownership, retention and realistic model responses. |
| Approved nutrition sources and synthetic or consented samples with expected values | Review catalog basis and citations. Supply composition tables, including preparation and units, and Indonesian meal/label samples. The existing BGN PDF covers a source-intake fixture. |
| Authorized GitHub PR run and assigned staging operator | Capture hosted CI and recovery evidence for the release commit. |

Keep real credentials in the ignored environment or the staging secret store. Local fixtures remain synthetic. Record observed outcomes in [API testing](api-testing.md) and update [handoff checkpoints](handoff.md#implementation-checkpoints) after verification.
