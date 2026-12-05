# Modul Backend seporsee (`api/src/modules/`)

Direktori ini menandai batas modul backend **TypeScript** dari bagian 16.4 [PRD v1.1](../../../docs/product/seporsee-prd-v1.1.md). Untuk prototipe Android, ikuti [rancangan OpenSpec](../../../openspec/changes/plan-android-backend-prototype/design.md).

- `auth/` dan `profiles/` — Sesi, OTP email, identitas Google, persetujuan, dan profil
- `food-catalog/` dan `food-recognition/` — Katalog pangan, kalkulasi gizi, scan hidangan, dan OCR label gizi
- `journal/` dan `media/` — Entri konsumsi sukarela, Riwayat, ringkasan Beranda, serta akses dan retensi foto
- `assistant/` dan `knowledge/` — Orkestrasi DeepSeek, sumber gizi terkurasi, impor PDF, dan validasi respons

Nama direktori mengikuti [struktur tujuan](../../../docs/engineering/backend/architecture.md). Tambahkan modul bersamaan dengan irisan yang pertama memakainya.
