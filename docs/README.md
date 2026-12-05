# Indeks dokumentasi seporsee

| Cari | Buka |
| --- | --- |
| Produk, cakupan, dan keputusan terbuka | [PRD v1.1](product/seporsee-prd-v1.1.md) |
| Penulisan nama produk, bahasa, dan format lokal | [Kebijakan bahasa dan locale](product/language-and-locale-policy.md) |
| Aturan lintas agen dan lokasi skill | [AGENTS.md](../AGENTS.md), [panduan alat agen](engineering/development-workflow.md#alat-agen), [audit bootstrap](engineering/bootstrap-audit.md) |
| Branch, commit lokal, review, dan pengaturan GitHub | [Panduan kolaborasi](engineering/team-git.md) |
| Alur pengembangan dan pemeriksaan | [Alur pengembangan](engineering/development-workflow.md), [quality gates](engineering/quality-gates.md) |
| Tooltip, dialog, konfirmasi, dan pemulihan tindakan | [Pedoman interaksi UI](engineering/ui-interaction-guidelines.md) |
| Batas keamanan dan pengelolaan dependensi | [Baseline keamanan](engineering/security-baseline.md), [kebijakan monorepo](engineering/monorepo-dependency-policy.md) |
| Spesifikasi perubahan | [Konfigurasi OpenSpec](../openspec/config.yaml) |
| Rencana backend prototipe Android | [Proposal](../openspec/changes/plan-android-backend-prototype/proposal.md), [kontrak dan peta layar](../openspec/changes/plan-android-backend-prototype/design.md#7-peta-layar-dan-kontrak-http), [checklist implementasi](../openspec/changes/plan-android-backend-prototype/tasks.md) |
| Aset logo, ikon, dan palet warna | [Aset brand](../assets/brand/README.md) |
| Desain layar & komponen Android (SVG) | [Desain UI Android](../assets/ui-design/README.md) |
| Ilustrasi & fixture foto pangan sintetis | [Ilustrasi & fixture pangan](../assets/illustrations/README.md) |
| Fondasi awal aplikasi Flutter (Android & Web) | [Panduan aplikasi Flutter](../app/README.md) |
| Penanda dasar backend API (Node.js + TypeScript) | [Panduan backend API](../api/README.md) |
| Panduan tetap backend Fastify dan PostgreSQL | [Arsitektur, auth, media, deployment, pengujian, dan skill](engineering/backend/README.md) |
| Keputusan stack backend | [ADR 0001](decisions/0001-backend-stack.md) |

## Modul aplikasi & verifikasi awal

| Modul | Entry point | Tanggung jawab | Kontrak & tes | Perintah verifikasi |
| --- | --- | --- | --- | --- |
| Klien Flutter (`app/`) | [main.dart](../app/lib/main.dart), [bootstrap.dart](../app/lib/app/bootstrap.dart), [app_router.dart](../app/lib/app/router/app_router.dart) | Fondasi aplikasi Android (`id.seporsee.app`) dan Web dengan struktur Feature-First Clean Architecture (`core/` + `features/`) | [api_endpoints.dart](../app/lib/core/network/api_endpoints.dart), [health_repository.dart](../app/lib/features/home/domain/repositories/health_repository.dart), [widget_test.dart](../app/test/widget_test.dart) | Dari `app/`: `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --fatal-infos`, `flutter test`, `flutter build web` |
| Penanda Backend (`api/`) | [index.ts](../api/src/index.ts), [app.ts](../api/src/app.ts) | Penanda layanan HTTP dasar (`GET /`, `GET /health`) dan batas direktori modul PRD | [app.ts](../api/src/app.ts), [env.ts](../api/src/config/env.ts), [health.test.ts](../api/tests/health.test.ts) | Dari root: `pnpm install --frozen-lockfile`, `pnpm api:typecheck`, `pnpm api:build`, `pnpm api:test` |

Saat modul aplikasi baru ditambahkan, catat jalur entry point, tanggung jawab modul, lokasi kontrak dan tes, serta perintah verifikasinya. Perbarui baris terkait ketika jalur atau perintah berubah.
