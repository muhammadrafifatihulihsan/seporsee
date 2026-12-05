# Modul Backend seporsee (`api/src/modules/`)

Direktori ini menandai batas modul backend **TypeScript** dari bagian 16.4 [PRD v1.1](../../../docs/product/seporsee-prd-v1.1.md). Untuk prototipe Android, ikuti [rancangan OpenSpec](../../../openspec/changes/plan-android-backend-prototype/design.md).

- `auth/` & `users/` & `profiles/` — Autentikasi, OTP email / Google OAuth, dan profil alergi pengguna
- `food-catalog/` & `nutrition-data/` — Pencarian makanan dan data komposisi pangan (TKPI)
- `food-recognition/` — Validasi hasil scan gambar & OCR label gizi
- `ai-assistant/` & `rag/` — Orkestrasi DeepSeek API, retrieval sumber terkurasi, dan validasi respons
- `food-journal/` — Entri yang sengaja ditambahkan pengguna, sumber data untuk Riwayat dan ringkasan Beranda
