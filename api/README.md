# seporsee Backend API (`api/`)

Direktori ini merupakan **penanda base awal backend TypeScript** di dalam pnpm monorepo **seporsee** (selaras dengan kebijakan dependensi di [kebijakan monorepo](../docs/engineering/monorepo-dependency-policy.md)).

Rencana backend prototipe Android tersedia di [OpenSpec](../openspec/changes/plan-android-backend-prototype/proposal.md). Gunakan [rancangan teknis](../openspec/changes/plan-android-backend-prototype/design.md) dan [checklist implementasi](../openspec/changes/plan-android-backend-prototype/tasks.md) untuk mengambil pekerjaan per irisan.

[Panduan backend Fastify dan PostgreSQL](../docs/engineering/backend/README.md) mencatat struktur tujuan, Google Android, OTP email, PostgreSQL, object storage, dan gerbang rilis. Perintah berikut menjalankan penanda yang sekarang tersedia.

[Panduan Swagger dan pengujian API](../docs/engineering/backend/api-testing.md) menetapkan dokumentasi `/docs` dan `/docs/json` serta bukti tes otomatis dan manual per operasi. Keduanya masih merupakan target implementasi Fastify.

## Perintah Umum (Jalankan dari Root Monorepo)

- Install dependensi: `pnpm install`
- Cek tipe TypeScript: `pnpm api:typecheck`
- Build output JavaScript ke `api/dist`: `pnpm api:build`
- Jalankan unit test: `pnpm api:test`
- Jalankan server lokal: `pnpm api:dev` (atau `pnpm api:start` setelah build)

## Entry Point & Kontrak Awal

- Entry point server: [src/index.ts](src/index.ts)
- Handler HTTP: [src/app.ts](src/app.ts) (`GET /` dan `GET /health`)
- Konfigurasi runtime: [src/config/env.ts](src/config/env.ts) (zona waktu default `Asia/Jakarta`)
- Penanda modul PRD: [src/modules/README.md](src/modules/README.md)
