# ADR 0001 — Fastify, PostgreSQL, dan penyimpanan portabel

**Status** diterima untuk rancangan · **Tanggal** 6 Desember 2026

## Konteks

Android memerlukan satu API untuk akun, scan, jurnal, dan Asisten. Tim perlu menguji PostgreSQL dan object storage secara lokal, kemudian menjalankan hasil build yang sama pada layanan hosting yang kompatibel dengan biaya prototipe rendah.

## Keputusan

- Gunakan **TypeScript dan Fastify** sebagai runtime aplikasi di Node.js LTS, serta **PostgreSQL** sebagai sumber data utama. Pertahankan satu workspace pnpm. Mulai dengan satu proses API dan pekerjaan terjadwal yang menggunakan artefak build dan modul yang sama.
- Gunakan PostgreSQL melalui koneksi standar TLS dan object storage privat melalui operasi S3 dasar yang telah lolos pengujian kontrak. Koneksi, bucket, kredensial, email, konfigurasi Google, dan DeepSeek berasal dari lingkungan server.
- Gunakan Google Credential Manager pada Android dan verifikasi Google ID token di Fastify. Untuk akun email, seporsee mengelola password, OTP, dan sesi. Provider email mengirim kode yang dihasilkan backend.
- Gunakan **PostgreSQL, SeaweedFS, dan Mailpit di lokal**. Simpan volume SeaweedFS di `api/.local/uploads/` dengan endpoint S3 lokal. Untuk production gunakan **Cloudflare R2** dan **Resend melalui HTTPS**. Pilihan awal database production adalah **PostgreSQL managed di Supabase**, dengan paket yang memenuhi uji ketersediaan, backup, dan pemulihan. Pilihan tersebut belum mengaktifkan layanan berbayar.
- Target hostname API adalah `api.rafitesting.cloud` melalui Cloudflare. `rafi-local-server` dapat dipakai untuk uji integrasi jika route dan origin terverifikasi. Origin production harus memenuhi gerbang rilis. [Panduan deployment](../engineering/backend/deployment.md)
- **OpenAPI dan Swagger UI** wajib hadir sejak fondasi Fastify. Setiap operasi API memiliki pengujian otomatis, kasus keamanan yang relevan, dan skenario penerimaan manual. Swagger di production memerlukan akses operator terotorisasi jika diaktifkan. [Panduan tes API](../engineering/backend/api-testing.md)

## Konsekuensi

- Deploy pada target yang mendukung proses Node atau container, koneksi PostgreSQL, HTTPS keluar, serta penjadwalan cleanup independen. Pindah antartarget yang memenuhi kontrak dilakukan melalui konfigurasi dan migrasi data. Layanan dengan API penyimpanan berbeda membutuhkan adapter yang kompatibel sebelum digunakan.
- Kontrol kepemilikan, sesi, retensi, dan backup merupakan tanggung jawab aplikasi dan operasi. Hasil benchmark menentukan ukuran host, pool, serta kapan layanan gratis perlu diganti.
- Fitur runtime masih mengikuti [checklist OpenSpec](../../openspec/changes/plan-android-backend-prototype/tasks.md). Bukti kesiapan produksi dikumpulkan pada build, integrasi, deployment, dan simulasi pemulihan.
