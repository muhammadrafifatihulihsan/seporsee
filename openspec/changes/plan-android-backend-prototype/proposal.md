# Proposal

## Why

The seporsee Android prototype has design screens 00–17. The bootstrap API currently provides a health check. The team needs a testable backend contract from photo input through journal and assistant, including storage limits and the origin of nutrition values.

## What Changes

- Add email registration and OTP, Google sign-in, account recovery, versioned legal documents, onboarding, and profile preferences.
- Gate photos on-device. ML Kit signals meal eligibility and DeepSeek analyzes eligible meal photos after the user asks. For packaged food and drinks, local OCR and a structured parser evaluate evidence of a nutrition table.
- Compute nutrition after users confirm food, portion, preparation, or label values. Add results to the journal only through **Tambahkan ke Jurnal**.
- Retain journal data on server and device. Delete server photos and thumbnails after ten days from the save action. Show an available local image or an illustrative placeholder while retaining results.
- Use the catalog, reviewed PDFs and relevant journal records for consultation and comparison. Provide an internal import and reviewed evaluation pipeline.
- Cover the complete Android design 00–17. Web learning, CMS, web-based monitoring, catalog barcode lookup, and standalone voice conversation are future initiatives.

## Capabilities

### New Capabilities

- `account-and-profile` — Identity, session, consent, onboarding, preferences, and account deletion.
- `food-and-label-scan` — Input gate, meal recognition, OCR, confirmation and nutrition calculation.
- `journal-and-home` — Explicit saves, journal history, home, synchronization and retention.
- `nutrition-assistant` — Consultation, comparison, journal context and traceable answers.
- `nutrition-knowledge` — PDF import, provenance and governed evaluation examples.

### Modified Capabilities

There are no baseline OpenSpec capabilities affected by this proposal.

## Impact

- `api/` uses Fastify and TypeScript with PostgreSQL, local SeaweedFS and production Cloudflare R2. `app/` owns the camera, local detection, compression and on-device storage.
- Android Google sign-in uses the native system picker. Fastify verifies Google ID tokens and handles email OTP, sessions and provider calls. [Stack decision](../../../docs/decisions/0001-backend-stack.md) · [Backend guide](../../../docs/engineering/backend/README.md)
- This proposal defines the Android prototype scope alongside PRD v1.1. See the [design](design.md) for changed decisions and screen mapping.
- Swagger UI and OpenAPI are required. Plan automated, defensive security and manual evidence per operation. [API testing](../../../docs/engineering/backend/api-testing.md)
