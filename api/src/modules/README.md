# Modul Backend seporsee (`api/src/modules/`)

Direktori ini menandai batas modul backend **TypeScript** dari bagian 16.4 [PRD v1.1](../../../docs/product/seporsee-prd-v1.1.md). Untuk prototipe Android, ikuti [rancangan OpenSpec](../../../openspec/changes/plan-android-backend-prototype/design.md).

- `auth/` dan `profiles/` — Sesi, OTP email (Mailpit/Resend), identitas Google OIDC, persetujuan, profil, ringkasan data, dan penghapusan akun
- `legal/` — Versi dokumen Syarat & Ketentuan serta Kebijakan Privasi aktif
- `food-catalog/` dan `scans/` — Katalog pangan terkurasi, kalkulasi gizi deterministik, pemindaian hidangan, dan OCR label gizi
- `journal/`, `home/`, dan `media/` — Entri konsumsi sukarela, Riwayat, sinkronisasi tombstone, ringkasan Beranda (`Asia/Jakarta`), serta unggah/retensi foto 10 hari
- `assistant/` dan `knowledge/` — Percakapan konsultasi/perbandingan, alat baca terotorisasi, validasi sitasi/alergi, serta intake PDF & pencarian RAG halaman

Nama direktori mengikuti [struktur tujuan](../../../docs/engineering/backend/architecture.md). Tambahkan modul bersamaan dengan irisan yang pertama memakainya.
