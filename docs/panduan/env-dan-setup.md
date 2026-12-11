# Panduan Ringkas `.env`, Kredensial, & Deploy Produksi

Salin [.env.example](../../.env.example) menjadi `.env` di root repo (jangan pernah commit `.env`). Cek kapan saja dengan `pnpm api:doctor`.

---

## 1. Daftar Variabel `.env`

### Server & Jaringan

| Variabel | Lokal | Produksi | Keterangan |
| --- | --- | --- | --- |
| `NODE_ENV` | `development` | `production` | Di produksi: wajib `DATABASE_URL` + `AUTH_RATE_LIMIT_KEY`, Swagger tertutup default, dan `db:seed` otomatis melewati seluruh data sintetis & akun demo. |
| `PORT` | `8888` | `8888` | Selaras dengan Cloudflare Tunnel `api.rafitesting.cloud` → `http://localhost:8888`. |
| `HOST` | `127.0.0.1` | `0.0.0.0` (Docker) | Loopback untuk native lokal; di `compose.yaml` dipetakan ke `127.0.0.1:8888:8888`. |
| `APP_TIMEZONE` | `Asia/Jakarta` | `Asia/Jakarta` | Batas hari bisnis untuk ringkasan Beranda & tren 7 hari. |
| `TRUST_PROXY` | `false` | `1` | Wajib `1` di belakang Cloudflare Tunnel agar rate limit membaca IP klien asli. |
| `CORS_ALLOWED_ORIGINS` | *(kosong)* | *(kosong / origin web)* | Kosongkan jika hanya diakses aplikasi Android native. |
| `ENABLE_IN_PROCESS_JOBS` | `false` | `false` | Set `true` hanya bila tidak menjalankan container/proses `worker` terpisah. |

### Database PostgreSQL

| Variabel | Fungsi | Catatan Penting |
| --- | --- | --- |
| `DATABASE_URL` | Koneksi role runtime aplikasi (`seporsee_runtime`) | **Wajib** di staging/produksi. Wajib `?sslmode=verify-full` untuk host non-loopback (mis. Supabase). |
| `MIGRATION_DATABASE_URL` | Koneksi role migrator (`seporsee_migrator`) | Hanya dipakai `db:setup`, `migrate`, dan `db:seed`. |
| `TEST_DATABASE_URL` | Database terisolasi (`seporsee_test`) | Opsional lokal saja untuk `api:test:postgres` & `api:test:mailpit`. |

> **Catatan Supabase TLS & Session Pooler:** Unduh sertifikat Root CA (`prod-ca-2021.crt`) dari Supabase (*Project Settings → Database → SSL Configuration*), simpan di luar Git (mis. `api/.local/prod-ca-2021.crt`), lalu set `NODE_EXTRA_CA_CERTS=<path-ke-prod-ca-2021.crt>` sebelum menjalankan Node. Saat menggunakan Session Pooler (user `<role>.<project-ref>`), set `RUNTIME_DB_ROLE=<role>` ketika menjalankan `pnpm api:db:setup`.

### Kunci Keamanan & Token Operator

Generate nilai acak lewat Node.js:

```bash
# Kunci 64 karakter hex (32 byte) -> REGISTRATION_OTP_KEY & AUTH_RATE_LIMIT_KEY
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"

# Token >= 32 karakter -> OPERATOR_API_KEY & DOCS_TOKEN
node -e "console.log(require('node:crypto').randomBytes(24).toString('hex'))"
```

| Variabel | Aturan | Fungsi |
| --- | --- | --- |
| `REGISTRATION_OTP_KEY` | 64 char hex | Kunci HMAC untuk digest OTP email & token reset sandi. |
| `AUTH_RATE_LIMIT_KEY` | 64 char hex (**wajib prod**) | Kunci HMAC pembatas laju login sandi & Google challenge. |
| `OPERATOR_API_KEY` | ≥ 32 char | Header `x-operator-token` untuk terbit/cabut dokumen RAG via HTTP. |
| `DOCS_TOKEN` | ≥ 32 char (opsional) | Header `x-docs-token` untuk membuka `/docs` & `/docs/json` di produksi. |

### Storage S3 Privat (SeaweedFS Lokal / Cloudflare R2 Produksi)

| Variabel | Lokal (SeaweedFS) | Produksi (Cloudflare R2) |
| --- | --- | --- |
| `S3_ENDPOINT` | `http://127.0.0.1:8333` | `https://<account-id>.r2.cloudflarestorage.com` |
| `S3_REGION` | `us-east-1` | `auto` |
| `S3_BUCKET_MEDIA` | `seporsee-media-dev` | Nama bucket privat foto (retensi 10 hari) |
| `S3_BUCKET_KNOWLEDGE` | `seporsee-knowledge-dev` | Nama bucket privat PDF pengetahuan |
| `S3_ACCESS_KEY_ID` / `S3_SECRET_ACCESS_KEY` | Dari `api/.local/seaweedfs/s3-dev.json` | R2 API Token khusus bucket terkait |

### Email (Mailpit Lokal / Resend Produksi)

| Variabel | Lokal (Mailpit) | Produksi (Resend) |
| --- | --- | --- |
| `EMAIL_TRANSPORT` | `smtp` | `resend` |
| `SMTP_HOST` / `SMTP_PORT` | `127.0.0.1` / `1025` | *(abaikan saat `resend`)* |
| `EMAIL_FROM` | *(kosong)* | Pengirim terverifikasi, mis. `seporsee <noreply@mail.rafitesting.cloud>` |
| `RESEND_API_KEY` | *(kosong)* | Kunci `re_...` dari dashboard Resend |

### Google Sign-In & DeepSeek AI

| Variabel | Keterangan |
| --- | --- |
| `GOOGLE_SERVER_CLIENT_ID` | **Web OAuth 2.0 Client ID** dari Google Cloud Console (dipakai memverifikasi `aud` token ID Android Credential Manager). |
| `DEEPSEEK_API_KEY` | Kunci API DeepSeek sisi server. Jika kosong, API otomatis berjalan dalam mode lokal deterministik (katalog + RAG tetap aktif). |
| `DEEPSEEK_BASE_URL` | Default `https://api.deepseek.com` (wajib `https:` di luar loopback, anti-SSRF). |
| `DEEPSEEK_VISION_MODEL` / `DEEPSEEK_CHAT_MODEL` | Default `deepseek-flash`. Model visi harus mendukung input gambar. |

---

## 2. Langkah Deploy Produksi (Docker + Cloudflare Tunnel)

```bash
# 1. Isi .env produksi (NODE_ENV=production, PORT=8888, TRUST_PROXY=1, DB TLS, Resend, R2, Google, DeepSeek)
cp .env.example .env

# 2. Build image, jalankan migrasi + grant minimum, lalu nyalakan API (port 8888) + worker
./scripts/seporsee.sh docker-up
# Opsional (khusus pengembangan/uji lokal, bukan produksi TLS verify-full):
# pakai PostgreSQL 18 di Docker (set POSTGRES_PASSWORD jika perlu, default seporsee_local_pg):
./scripts/seporsee.sh docker-up --with-db

# 3. Cek kesiapan lokal & publik lewat Cloudflare Tunnel
curl -sS http://127.0.0.1:8888/ready
curl -sS https://api.rafitesting.cloud/ready
```

## 3. Memasukkan, Mengompresi, & Menerbitkan PDF Pengetahuan RAG & Data Baseline

```bash
# 0. Terbitkan dokumen legal resmi (UU PDP) + 34 katalog pangan TKPI ke database produksi
pnpm api:db:publish-baseline

# 1. Kompres PDF sebelum diunggah ke R2 (lapisan teks tetap utuh)
python -B scripts/compress-knowledge-pdf.py path/ke/asli.pdf path/ke/kompres.pdf

# 2. Ekstrak PDF ke status in_review (simpan nomor halaman & potongan teks)
./scripts/seporsee.sh intake-pdf --file path/ke/kompres.pdf --slug bgn-2026 --title "Standar Gizi BGN" --publisher "Badan Gizi Nasional RI" --version 2026.1

# 3. Terbitkan versi setelah ditinjau (pakai versionId hasil langkah 2)
./scripts/seporsee.sh intake-pdf --publish <versionId> --notes "Terverifikasi"
# Bila PDF resmi memiliki halaman ilustrasi tanpa teks (mis. Permenkes 41/2014):
pnpm api:intake:pdf -- --publish <versionId> --allow-partial-pages --notes "Halaman teks terverifikasi"
```
