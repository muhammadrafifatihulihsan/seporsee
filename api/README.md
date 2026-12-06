# seporsee Backend API (`api/`)

Layanan backend Fastify + strict TypeScript + PostgreSQL untuk aplikasi **seporsee**. Satu alur konfigurasi dan perintah yang sama dipakai untuk mesin lokal, mesin rekan tim, CI, staging, maupun produksi.

---

## Mulai Cepat (4 Langkah — Lokal maupun Produksi)

Jalankan seluruh perintah dari **root repositori**:

```powershell
# 1. Pasang dependensi sesuai lockfile
pnpm install --frozen-lockfile

# 2. Salin templat lingkungan lalu isi kredensial database / provider di .env
Copy-Item .env.example .env

# 3. Terapkan seluruh migrasi (001–019) + hak akses minimum role runtime + data awal
pnpm api:db:setup
pnpm api:db:seed

# 4. Cek kesiapan seluruh layanan, lalu jalankan API
pnpm api:doctor
pnpm api:dev        # mode pengembangan (auto-reload)
```

Untuk **produksi** (mis. di server atau belakang Cloudflare Tunnel `api.rafitesting.cloud`):

```powershell
pnpm api:db:setup
pnpm api:build
pnpm api:doctor
pnpm api:start         # menjalankan hasil build di api/dist/index.js
pnpm api:worker:start  # worker latar belakang (reset sandi, cleanup sesi & foto 10 hari)
```

> Tip single-process: setel `ENABLE_IN_PROCESS_JOBS=true` di `.env` jika ingin `pnpm api:start` menjalankan API sekaligus worker latar belakang dalam satu proses.

---

## Daftar Perintah Resmi (Dari Root Repo)

| Kategori | Perintah | Fungsi |
| --- | --- | --- |
| **Database** | `pnpm api:db:setup` | Jalankan migrasi SQL (`001`–`019`) + terapkan `api/src/postgres/grants.sql` ke role runtime (`DATABASE_URL`). |
| **Database** | `pnpm api:db:seed` | Isi data awal idempoten: dokumen legal, katalog pangan TKPI sampel, dan dokumen RAG dasar. |
| **Database** | `pnpm api:migrate` | Hanya menjalankan migrasi SQL tertunda (tanpa mengubah grant). |
| **Diagnostik** | `pnpm api:doctor` | Cek `.env` vs `.env.example`, koneksi PostgreSQL, status seed/RAG, S3/R2, Email, Google, dan DeepSeek. |
| **Jalankan API** | `pnpm api:dev` | Jalankan server lokal dengan watch mode (`src/index.ts`). |
| **Jalankan API** | `pnpm api:build` | Kompilasi TypeScript ke `api/dist/`. |
| **Jalankan API** | `pnpm api:start` | Jalankan server hasil kompilasi (`dist/index.js`). |
| **Worker & Job** | `pnpm api:worker` / `pnpm api:worker:start` | Jalankan loop worker terpadu (kirim reset sandi 30 dtk, cleanup sesi/OTP & media 10 hari 5 mnt). |
| **Worker & Job** | `pnpm api:cleanup:registration` | Jalankan satu batch pembersihan OTP/sesi/token kedaluwarsa. |
| **Worker & Job** | `pnpm api:cleanup:media` | Jalankan satu batch penghapusan foto >10 hari & penghapusan akun tertunda. |
| **Worker & Job** | `pnpm api:deliver:password-resets` | Jalankan satu batch pengiriman email reset sandi tertunda. |
| **RAG PDF** | `pnpm api:intake:pdf -- --file <pdf> --slug <slug> --title "<judul>" --publisher "<penerbit>" --version <v>` | Ekstrak PDF ke status `in_review` dengan nomor halaman & chunk RAG. Tambahkan `--publish <versionId>` setelah peninjauan. |
| **Kualitas & Tes** | `pnpm api:lint` | Cek format & aturan Biome (`--error-on-warnings`). |
| **Kualitas & Tes** | `pnpm api:typecheck` | Cek TypeScript strict tanpa build. |
| **Kualitas & Tes** | `pnpm api:test` | Jalankan seluruh unit test & validasi 100% cakupan OpenAPI (**tanpa perlu DB**). |
| **Kualitas & Tes** | `pnpm api:test:postgres` | Jalankan seluruh integrasi PostgreSQL + RAG + Asisten + Media (memakai `TEST_DATABASE_URL`). |
| **Kualitas & Tes** | `pnpm api:test:mailpit` | Jalankan integrasi pengiriman OTP & reset sandi ke Mailpit lokal (`127.0.0.1:1025`). |
| **Kualitas & Tes** | `pnpm api:test:s3` | Jalankan integrasi S3 SigV4 ke SeaweedFS lokal (`127.0.0.1:8333` & `28333`). |

> Di Windows PowerShell dengan kebijakan skrip ketat, gunakan `pnpm.cmd` sebagai pengganti `pnpm`.

---

## Ringkasan Grup Endpoint (50 Operasi OpenAPI di `/docs`)

- **Status & Legal (4)**: `GET /`, `GET /health`, `GET /ready`, `GET /v1/legal/current`
- **Auth Email, Sesi & Pemulihan (9)**: `POST /v1/auth/register`, `/email/verify`, `/email/resend`, `PATCH /email/address`, `POST /login`, `/refresh`, `/logout`, `/password/reset-requests`, `/password/resets`
- **Google Sign-In (3)**: `POST /v1/auth/google/challenges` (terbatas 30/15 mnt per asal), `POST /v1/auth/google`, `POST /v1/auth/google/link`
- **Profil, Foto Tersimpan & Kontrol Data (8)**: `GET /v1/me`, `PATCH /v1/me/profile`, `PATCH /v1/me/preferences`, `GET /v1/me/data-summary`, `GET /v1/me/media`, `DELETE /v1/me/media`, `POST /v1/me/deletions`, `GET /v1/me/deletions/status`
- **Katalog & Pemindaian Label/Hidangan (4)**: `GET /v1/catalog/foods`, `POST /v1/scans`, `GET /v1/scans/{id}` (mendukung `?revision=N`), `POST /v1/scans/{id}/confirmations`
- **Jurnal, Sync & Beranda (9)**: `POST/GET /v1/journal-entries`, `GET /v1/journal-entries/sync`, `GET/PATCH/DELETE /v1/journal-entries/{id}`, `POST /removals`, `POST /restorations`, `GET /v1/home`
- **Media Privat Retensi 10 Hari (3)**: `POST /v1/media/uploads`, `GET /v1/media/{id}/content`, `DELETE /v1/journal-entries/{id}/media`
- **Pengetahuan RAG (4)**: `GET /v1/knowledge/documents`, `GET /v1/knowledge/search`, `POST /v1/internal/knowledge/versions/{id}/publish`, `POST /v1/internal/knowledge/versions/{id}/revoke`
- **Asisten Gizi AI (6)**: `POST/GET /v1/conversations`, `GET/DELETE /v1/conversations/{id}`, `POST /v1/conversations/{id}/messages`, `POST /v1/conversations/{id}/preference-proposals/{proposalId}/resolve`

---

## Pemetaan 18 Layar Desain (`00`–`17`) ke Endpoint Backend

| Layar | Fungsi Utama | Endpoint Backend |
| --- | --- | --- |
| `00` Splash & `01` Selamat Datang | Cek layanan & versi legal | `GET /health`, `GET /v1/legal/current` |
| `02` Masuk Akun & `03` Daftar Akun | Login sandi, Google, daftar + OTP | `POST /v1/auth/login`, `/register`, `/google/challenges`, `/google`, `/password/reset-requests`, `/password/resets` |
| `04` Verifikasi Email | Verifikasi OTP, kirim ulang, ubah alamat | `POST /v1/auth/email/verify`, `/email/resend`, `PATCH /v1/auth/email/address` |
| `05`–`08` Onboarding (Profil, Fokus, Alergi, Gaya) | Simpan preferensi bertahap | `GET /v1/me`, `PATCH /v1/me/profile`, `PATCH /v1/me/preferences` |
| `09` Beranda | Ringkasan harian `Asia/Jakarta` & tren 7 hari | `GET /v1/home`, `GET /v1/journal-entries` |
| `10`–`11` Asisten Gizi & Perbandingan | Konsultasi RAG, tabel per 100 g, usulan preferensi, hapus chat | `POST/GET /v1/conversations`, `GET/DELETE /v1/conversations/{id}`, `POST .../messages`, `POST .../resolve`, `GET /v1/knowledge/*` |
| `12`–`13` Kamera & Analisis Hidangan | Unggah foto EXIF-stripped & kandidat hidangan | `POST /v1/media/uploads`, `POST /v1/scans` (`kind: meal`), `GET /v1/catalog/foods` |
| `14`–`15` Hasil Analisis & Label Gizi | Konfirmasi revisi, hitung ulang porsi, simpan ke jurnal | `POST /v1/scans`, `GET /v1/scans/{id}?revision=`, `POST /v1/scans/{id}/confirmations`, `POST /v1/journal-entries` |
| `16` Riwayat & Detail Entri | Daftar, sinkronisasi, edit, hapus+undo, hapus permanen, hapus foto | `GET /v1/journal-entries`, `/sync`, `GET/PATCH/DELETE /v1/journal-entries/{id}`, `/removals`, `/restorations`, `DELETE .../media` |
| `17` Profil & Pengaturan | Edit profil/preferensi, tautkan Google, kelola/hapus semua foto, keluar, hapus akun | `GET /v1/me`, `PATCH /v1/me/*`, `GET/DELETE /v1/me/media`, `GET /v1/me/data-summary`, `POST /v1/auth/google/link`, `POST /v1/auth/logout`, `POST /v1/me/deletions`, `GET /v1/me/deletions/status` |

---

## Keamanan & Akses Swagger UI (`/docs`)

- **Header Keamanan**: setiap respons memasang `x-request-id`, `x-content-type-options: nosniff`, `x-frame-options: DENY`, `referrer-policy: no-referrer`, `permissions-policy`, serta `content-security-policy: default-src 'none'; frame-ancestors 'none'` pada rute API.
- **Anti-SSRF & Fail-Fast Produksi**: `RESEND_ENDPOINT` dan `DEEPSEEK_BASE_URL` wajib `https:` (kecuali `http:` loopback untuk mock lokal); mode `staging`/`production` gagal cepat saat startup bila `DATABASE_URL` atau `AUTH_RATE_LIMIT_KEY` belum terisi.
- **Lokal (`NODE_ENV=development` + loopback `127.0.0.1`)**: Swagger langsung terbuka di `http://127.0.0.1:<PORT>/docs`.
- **Staging / Produksi**: Swagger tertutup secara default; isi `DOCS_TOKEN` (minimal 32 karakter) lalu kirim header `x-docs-token` untuk mengakses `/docs` atau `/docs/json`.

## Referensi Arsitektur & Runbook
- [Indeks Backend](../docs/engineering/backend/README.md) · [Arsitektur Modul](../docs/engineering/backend/architecture.md) · [Deploy & Layanan Native](../docs/engineering/backend/deployment.md) · [Bukti Pengujian](../docs/engineering/backend/api-testing.md)
