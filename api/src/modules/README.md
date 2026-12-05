# Modul Backend seporsee (`api/src/modules/`)

Direktori ini disiapkan sebagai penanda batas modul backend **TypeScript** sesuai bagian 16.4 pada [PRD v1.1](../../../docs/product/seporsee-prd-v1.1.md). Implementasi fitur akan ditambahkan per modul terpisah sesuai spesifikasi OpenSpec:

- `auth/` & `users/` & `profiles/` — Autentikasi, OTP email / Google OAuth, dan profil alergi pengguna
- `food-catalog/` & `nutrition-data/` — Pencarian makanan dan data komposisi pangan (TKPI)
- `food-recognition/` — Validasi hasil scan gambar & OCR label gizi
- `ai-assistant/` & `rag/` — Orkestrasi DeepSeek API, retrieval sumber terkurasi, dan validasi respons
- `food-journal/` & `scan-history/` — Riwayat pindai dan entri jurnal sukarela
