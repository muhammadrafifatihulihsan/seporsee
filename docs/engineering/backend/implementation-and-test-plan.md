# Backend implementation and test plan

The Android SVG and PNG audit found five of 34 planned product HTTP operations registered at `5d8401a`. This plan follows the prototype OpenSpec and uses native PostgreSQL, Mailpit and SeaweedFS with synthetic data. Product work lands as runnable modules with OpenAPI, defensive tests and acceptance evidence. The current scope is the backend.

| Checkpoint | Backend deliverable | Verification available now |
| --- | --- | --- |
| [x] Session lifecycle and current account | Shared issuance and bearer validation, current-account read, refresh rotation/reuse detection and device logout. | PostgreSQL and loopback HTTP verified expiry, ownership, simultaneous refresh, predecessor reuse and per-session revocation. |
| [x] Password login | Neutral password login and shared durable throttling by address and request origin. | PostgreSQL verifies valid credentials, wrong and unknown credentials, passphrase preservation and cooldown across case variants. |
| [x] Password recovery | Neutral request, queued email, purpose-bound single-use token and atomic session revocation. | Native Mailpit and PostgreSQL verify dispatch, retry, expiry, concurrent consumption and re-login. |
| [x] Profile and onboarding | Read and update owned profile, focuses, allergies, explanation style, summary visibility and onboarding state. | PostgreSQL tests verify ownership, field validation, concurrent partial updates, skip versus explicit no allergies and monotonic completion. |
| [ ] Google identity and legal publication | Challenge and token verification, provider identity linkage with collision checks, and approved legal releases. | Test failure states with synthetic identity fixtures. Real Android credentials and approved documents are separate acceptance inputs. |
| [x] Structured label scans | Owned label drafts, confirmations and immutable revisions; normalize per-serving, per-100 g and per-100 ml input to serving, package and consumption amounts. | Tests cover missing versus zero, unknown serving counts, concurrent stale revisions, cross-account access, a serving and a whole package. |
| [ ] Reviewed composition catalog | Store source versions, edible basis and preparation to support meal estimates and comparisons. | Use reviewed catalog samples and synthetic calculation fixtures with known matches and gaps. |
| [x] Journal save, history and home | Deliberate save of an immutable confirmed revision, stable save ID, list/detail, pagination and Jakarta-day aggregates. | PostgreSQL verifies explicit save, concurrent idempotency, ownership, stale drafts, preserved result versions, day rollover and missing versus zero. |
| [x] Journal edits and reversible removal | Versioned edits of the owned entry, removal and five-minute undo without changing the original save or photo deadline. | PostgreSQL verifies stale edits, home recomputation, duplicate saves while removed, concurrent restoration and undo expiry. |
| [ ] Journal permanent deletion and cross-device sync | Permanent result deletion, change cursors and deletion signals across devices. | Verify old clients cannot restore deleted data and that retries preserve tombstones and media deadlines. |
| [ ] Meal recognition and private media | Bounded temporary uploads, meal candidates and corrections, media authorization, original ten-day deadline, deletion jobs and account deletion receipt. | Test local SeaweedFS, format and size limits, owned reads, old revisions, clock boundaries, concurrent delete and retries. Exercise a provider adapter against controlled responses until staging is available. |
| [ ] Knowledge and assistant | Private PDF intake, page provenance, review/publish/revoke, owned conversations and validated answers from catalog and journal. | Test good and unreadable pages, unpublished citations, stale sources, units, provider failure, restricted tools and references across accounts. |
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
