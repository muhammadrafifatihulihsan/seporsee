# ADR 0001 — Fastify, PostgreSQL, dan penyimpanan portabel

**Status** diterima untuk rancangan · **Tanggal** 6 Desember 2026

## Konteks

Android memerlukan satu API untuk akun, scan, jurnal, dan Asisten. Tim perlu menguji PostgreSQL dan object storage secara lokal, kemudian menjalankan hasil build yang sama pada layanan hosting yang kompatibel dengan biaya prototipe rendah.

## Keputusan

- Gunakan **TypeScript dan Fastify** sebagai runtime aplikasi di Node.js LTS, serta **PostgreSQL** sebagai sumber data utama. Pertahankan satu workspace pnpm. Mulai dengan satu proses API dan pekerjaan terjadwal yang menggunakan artefak build dan modul yang sama.
- Gunakan PostgreSQL melalui koneksi standar TLS dan object storage privat melalui operasi S3 dasar yang telah lolos pengujian kontrak. Koneksi, bucket, kredensial, email, konfigurasi Google, dan DeepSeek berasal dari lingkungan server.
- Gunakan Google Credential Manager pada Android dan verifikasi Google ID token di Fastify. Untuk akun email, seporsee mengelola password, OTP, dan sesi. Provider email mengirim kode yang dihasilkan backend.
- Prioritaskan PostgreSQL + storage S3 lokal untuk integrasi, serta **Supabase Free** untuk staging jika aktivasi akun cocok dengan syarat tim. Gunakan **Resend Free melalui HTTPS** untuk email transaksional dan **Mailpit** di lokal. Detail kuota, domain pengirim, dan perbandingan Cloudflare dan Firebase dicatat di [panduan deployment](../engineering/backend/deployment.md).

## Konsekuensi

- Deploy pada target yang mendukung proses Node atau container, koneksi PostgreSQL, HTTPS keluar, serta penjadwalan cleanup independen. Pindah antartarget yang memenuhi kontrak dilakukan melalui konfigurasi dan migrasi data. Layanan dengan API penyimpanan berbeda membutuhkan adapter yang kompatibel sebelum digunakan.
- Kontrol kepemilikan, sesi, retensi, dan backup merupakan tanggung jawab aplikasi dan operasi. Hasil benchmark menentukan ukuran host, pool, serta kapan layanan gratis perlu diganti.
- Fitur runtime masih mengikuti [checklist OpenSpec](../../openspec/changes/plan-android-backend-prototype/tasks.md). Bukti kesiapan produksi dikumpulkan pada build, integrasi, deployment, dan simulasi pemulihan.
