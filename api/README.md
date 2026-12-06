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

## Ringkasan Grup Endpoint (47 Operasi OpenAPI di `/docs`)

- **Status & Legal**: `GET /`, `GET /health`, `GET /ready`, `GET /v1/legal/current`
- **Auth Email, Sesi & Pemulihan**: `POST /v1/auth/register`, `/email/verify`, `/email/resend`, `PATCH /email/address`, `POST /login`, `/refresh`, `/logout`, `/password/reset-requests`, `/password/resets`
- **Google Sign-In**: `POST /v1/auth/google/challenges`, `POST /v1/auth/google`, `POST /v1/auth/google/link`
- **Profil & Kontrol Data**: `GET /v1/me`, `PATCH /v1/me/profile`, `PATCH /v1/me/preferences`, `GET /v1/me/data-summary`, `POST /v1/me/deletions`, `GET /v1/me/deletions/status`
- **Katalog & Pemindaian (Label & Hidangan)**: `GET /v1/catalog/foods`, `POST /v1/scans`, `GET /v1/scans/{id}`, `POST /v1/scans/{id}/confirmations`
- **Jurnal, Sync & Beranda**: `POST/GET /v1/journal-entries`, `GET /v1/journal-entries/sync`, `GET/PATCH/DELETE /v1/journal-entries/{id}`, `POST /removals`, `POST /restorations`, `GET /v1/home`
- **Media Privat (Retensi 10 Hari)**: `POST /v1/media/uploads`, `GET /v1/media/{id}/content`, `DELETE /v1/journal-entries/{id}/media`
- **Pengetahuan RAG**: `GET /v1/knowledge/documents`, `GET /v1/knowledge/search`, `POST /v1/internal/knowledge/versions/{id}/publish`, `POST /v1/internal/knowledge/versions/{id}/revoke`
- **Asisten Gizi AI**: `POST/GET /v1/conversations`, `GET /v1/conversations/{id}`, `POST /v1/conversations/{id}/messages`, `POST /v1/conversations/{id}/preference-proposals/{proposalId}/resolve`

---

## Akses Swagger UI (`/docs`)
- **Lokal (`NODE_ENV=development` + loopback `127.0.0.1`)**: langsung terbuka di `http://127.0.0.1:<PORT>/docs`.
- **Staging / Produksi**: tertutup secara default; jika perlu akses operator, isi `DOCS_TOKEN` (minimal 32 karakter) di `.env` lalu kirim header `x-docs-token` pada permintaan ke `/docs` atau `/docs/json`.

## Referensi Arsitektur & Runbook
- [Indeks Backend](../docs/engineering/backend/README.md) · [Arsitektur Modul](../docs/engineering/backend/architecture.md) · [Deploy & Layanan Native](../docs/engineering/backend/deployment.md) · [Bukti Pengujian](../docs/engineering/backend/api-testing.md)
