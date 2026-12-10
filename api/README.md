# seporsee Backend API (`api/`)

Layanan backend **Fastify + strict TypeScript + PostgreSQL** untuk aplikasi Android **seporsee**. Satu kontrak konfigurasi (`.env.example`) dan perintah yang sama dipakai untuk mesin lokal, mesin rekan tim, CI, staging, maupun produksi (native atau Docker Compose) pada port default **`8888`** — selaras langsung dengan Cloudflare Tunnel **`api.rafitesting.cloud` → `http://localhost:8888`**.

---

## 1. Mulai Cepat 1 Perintah (Linux / macOS / WSL / Windows PowerShell)

Seluruh skrip runner terpusat rapi di [scripts/](../scripts/README.md) agar tidak perlu mengetik perintah satu per satu:

```bash
# Linux / macOS / WSL / Git Bash
./scripts/seporsee.sh setup       # install + siapkan .env + migrasi + seed (akun demo) + doctor
./scripts/seporsee.sh dev         # cek doctor lalu jalankan server dev pada port 8888
./scripts/seporsee.sh test-all    # jalankan skills, lint, typecheck, build, audit + 74 tes backend
./scripts/seporsee.sh docker-up   # build Docker produksi + migrasi + jalankan API & worker
```

```powershell
# Windows PowerShell 5.1 / 7+
.\scripts\seporsee.ps1 setup
.\scripts\seporsee.ps1 dev
.\scripts\seporsee.ps1 test-all
.\scripts\seporsee.ps1 docker-up
```

Atau jalankan langkah manual dari **root repositori** (di Windows PowerShell ketat, pakai `pnpm.cmd`):

```powershell
# 1. Pasang dependensi sesuai lockfile
pnpm install --frozen-lockfile

# 2. Salin templat lingkungan lalu isi koneksi DB & kunci rahasia di .env
Copy-Item .env.example .env

# 3. Jalankan migrasi (001–019) + grant minimum role runtime + seed awal (termasuk akun demo)
pnpm api:db:setup
pnpm api:db:seed

# 4. Cek kesiapan seluruh layanan, lalu jalankan API di http://127.0.0.1:8888
pnpm api:doctor
pnpm api:dev
```

### 5 Akun Seed Demo (Langsung Bisa Login)

`pnpm api:db:seed` menanam data legal sintetis, katalog pangan TKPI, dokumen RAG dasar, serta **5 akun demo terverifikasi** dengan **password yang sama: `seporsee-demo-2026`** (seluruh seed sintetis otomatis dilewati saat `NODE_ENV=production`):

| Email | Nama | Kondisi Profil |
| --- | --- | --- |
| `demo@seporsee.local` | Rafi Demo | Selesai onboarding (`4`), beranda tampil, punya 1 scan + 1 jurnal + 1 chat |
| `melia@seporsee.local` | Melia | Selesai onboarding (`4`), alergi kacang/kedelai/wijen, gaya detail |
| `hasan@seporsee.local` | Hasan | Selesai onboarding (`4`), alergi kerang/susu, ringkasan beranda tersembunyi |
| `budi@seporsee.local` | Budi Baru | Belum onboarding (`1`), alergi belum dijawab (untuk uji layar `05`–`08`) |
| `siti@seporsee.local` | Siti | Selesai onboarding (`4`), tanpa alergi (akun kedua untuk uji isolasi lintas akun) |

---

## 2. Deploy Produksi (Docker Compose atau Native)

### Opsi A — Docker Compose (Direkomendasikan untuk Server / Cloudflare Tunnel)

File [api/Dockerfile](Dockerfile), [.dockerignore](../.dockerignore), dan [compose.yaml](../compose.yaml) sudah siap pakai (non-root `node`, read-only filesystem, `HEALTHCHECK`, port host `127.0.0.1:8888:8888` untuk `api.rafitesting.cloud`):

```bash
# 1. Pastikan .env berisi NODE_ENV=production, PORT=8888, TRUST_PROXY=1, DB TLS, Resend, R2, dll.
docker compose build
docker compose run --rm api node api/dist/postgres/setup.js
docker compose up -d                    # menjalankan API (port 8888) + Worker terpisah
# Opsional: tambah PostgreSQL 18 lokal dalam Docker jika tidak memakai Supabase/DB eksternal:
docker compose --profile with-db up -d
```

### Opsi B — Native Node.js (Tanpa Docker)

```powershell
pnpm api:db:setup
pnpm api:build
pnpm api:doctor
pnpm api:start         # menjalankan api/dist/index.js di port 8888
pnpm api:worker:start  # worker latar belakang (reset sandi, cleanup sesi & foto 10 hari)
```

> Tip single-process: setel `ENABLE_IN_PROCESS_JOBS=true` jika ingin `pnpm api:start` menjalankan API sekaligus worker dalam satu proses.

---

## 3. Daftar Perintah Resmi (Dari Root Repo)

| Kategori | Perintah | Fungsi |
| --- | --- | --- |
| **Database** | `pnpm api:db:setup` | Migrasi SQL (`001`–`019`) + terapkan `api/src/postgres/grants.sql` ke role runtime. |
| **Database** | `pnpm api:db:seed` | Seed idempoten: legal, katalog pangan, RAG dasar, dan akun demo (non-produksi). |
| **Database** | `pnpm api:migrate` | Hanya menjalankan migrasi SQL tertunda. |
| **Diagnostik** | `pnpm api:doctor` | Cek parity `.env` vs `.env.example`, PostgreSQL, seed/RAG, S3/R2, Email, Google, DeepSeek. |
| **Server** | `pnpm api:dev` / `api:build` / `api:start` | Jalankan dev watch, kompilasi `api/dist/`, atau jalankan hasil build di port `8888`. |
| **Worker** | `pnpm api:worker` / `api:worker:start` | Loop worker (reset sandi 30 dtk, cleanup sesi/OTP & foto 10 hari 5 mnt). |
| **Job Satuan** | `pnpm api:cleanup:registration`, `api:cleanup:media`, `api:deliver:password-resets` | Jalankan satu batch pekerjaan pemeliharaan secara terpisah. |
| **RAG PDF** | `pnpm api:intake:pdf -- --file <pdf> --slug <slug> --title "<judul>" --publisher "<penerbit>" --version <v>` | Ekstrak PDF ke status `in_review` dengan sitasi halaman. Terbitkan via `--publish <versionId>`. |
| **Pengujian** | `pnpm api:lint`, `api:typecheck`, `api:test`, `api:test:postgres`, `api:test:mailpit`, `api:test:s3` | Linting, typecheck, unit+kontrak 51 operasi+keamanan, dan seluruh suite integrasi. |

---

## 4. Ringkasan 51 Operasi OpenAPI (`/docs`) & Real-Time Chat SSE

- **Status & Legal (4)**: `GET /`, `GET /health`, `GET /ready`, `GET /v1/legal/current`
- **Auth Email, Sesi & Pemulihan (9)**: `POST /v1/auth/register`, `/email/verify`, `/email/resend`, `PATCH /email/address`, `POST /login`, `/refresh`, `/logout`, `/password/reset-requests`, `/password/resets`
- **Google Sign-In (3)**: `POST /v1/auth/google/challenges` (throttle 30/15 mnt), `POST /v1/auth/google`, `POST /v1/auth/google/link`
- **Profil, Foto Tersimpan & Kontrol Data (8)**: `GET /v1/me`, `PATCH /v1/me/profile`, `PATCH /v1/me/preferences`, `GET /v1/me/data-summary`, `GET /v1/me/media`, `DELETE /v1/me/media`, `POST /v1/me/deletions`, `GET /v1/me/deletions/status`
- **Katalog & Pemindaian (4)**: `GET /v1/catalog/foods`, `POST /v1/scans`, `GET /v1/scans/{id}` (`?revision=N`), `POST /v1/scans/{id}/confirmations`
- **Jurnal, Sync & Beranda (9)**: `POST/GET /v1/journal-entries`, `GET /v1/journal-entries/sync`, `GET/PATCH/DELETE /v1/journal-entries/{id}`, `POST /removals`, `POST /restorations`, `GET /v1/home`
- **Media Privat 10 Hari (3)**: `POST /v1/media/uploads`, `GET /v1/media/{id}/content`, `DELETE /v1/journal-entries/{id}/media`
- **Pengetahuan RAG (4)**: `GET /v1/knowledge/documents`, `GET /v1/knowledge/search`, `POST /v1/internal/knowledge/versions/{id}/publish`, `/revoke`
- **Asisten Gizi AI & Streaming SSE (7)**: `POST/GET /v1/conversations`, `GET/DELETE /v1/conversations/{id}`, `POST /v1/conversations/{id}/messages` (JSON), **`POST /v1/conversations/{id}/messages/stream` (SSE real-time)**, `POST /v1/conversations/{id}/preference-proposals/{proposalId}/resolve`

### Pemetaan 18 Layar Desain (`00`–`17`) ke Endpoint

| Layar | Fungsi Utama | Endpoint Backend |
| --- | --- | --- |
| `01`–`02` Splash & Mulai | Cek sesi, `onboardingStep` & legal | `GET /health`, `GET /v1/me`, `GET /v1/legal/current` |
| `03`–`06` Daftar, OTP, Masuk & Legal | Daftar + OTP, verifikasi, kirim ulang, ubah email, login sandi, Google, reset sandi, legal | `GET /v1/legal/current`, `POST /v1/auth/register`, `/email/verify`, `/email/resend`, `PATCH /email/address`, `POST /login`, `/google/challenges`, `/google`, `/password/*` |
| `07`–`09` Onboarding 1–3 | Simpan fokus, alergi, gaya bahasa & toggle beranda | `GET /v1/me`, `PATCH /v1/me/preferences` |
| `10` Beranda | Ringkasan harian `Asia/Jakarta`, tren 7 hari & 5 entri terbaru | `GET /v1/home`, `GET /v1/me` |
| `11` Asisten Gizi & Perbandingan | Chat real-time SSE / JSON, tabel 4 baris, sitasi RAG, hapus chat | `POST/GET /v1/conversations`, `GET/DELETE /v1/conversations/{id}`, `POST .../messages/stream`, `POST .../messages`, `POST .../resolve`, `GET /v1/knowledge/*` |
| `12`–`13` Kamera & Analisis Hidangan | Unggah foto (EXIF dibersihkan) & kandidat hidangan | `POST /v1/media/uploads`, `POST /v1/scans` (`kind: meal`), `GET /v1/catalog/foods` |
| `14`–`15` Hasil Analisis & Label Gizi | Konfirmasi revisi, hitung ulang porsi, simpan ke jurnal | `POST /v1/scans`, `GET /v1/scans/{id}?revision=`, `POST /v1/scans/{id}/confirmations`, `POST /v1/journal-entries` |
| `16` Riwayat & Detail Entri | Daftar, sinkronisasi, edit, hapus+undo, hapus permanen, hapus foto | `GET /v1/journal-entries`, `/sync`, `GET/PATCH/DELETE /v1/journal-entries/{id}`, `/removals`, `/restorations`, `DELETE .../media` |
| `17` Profil & Pengaturan | Edit profil/preferensi, tautkan Google, kelola/hapus foto, keluar, hapus akun | `GET /v1/me`, `PATCH /v1/me/*`, `GET/DELETE /v1/me/media`, `GET /v1/me/data-summary`, `POST /v1/auth/google/link`, `POST /v1/auth/logout`, `POST /v1/me/deletions`, `GET /v1/me/deletions/status` |

---

## 5. Keamanan, Swagger UI & Referensi Lengkap

- **Header Keamanan**: `x-request-id`, `x-content-type-options: nosniff`, `x-frame-options: DENY`, `referrer-policy: no-referrer`, `permissions-policy`, dan `content-security-policy: default-src 'none'; frame-ancestors 'none'` pada rute API.
- **Swagger UI (`/docs`)**: terbuka otomatis pada loopback lokal (`http://127.0.0.1:8888/docs`); tertutup default di produksi kecuali mengirim header `x-docs-token` yang cocok dengan `DOCS_TOKEN` (≥32 karakter).
- **Panduan Ringkas Bahasa Indonesia (`.env`, 51 Endpoint, Testing, Troubleshooting)**: [docs/panduan/README.md](../docs/panduan/README.md)
- **Panduan Teknis Lengkap `.env`, Kredensial Provider, SSE & Docker**: [docs/engineering/backend/env-and-setup.md](../docs/engineering/backend/env-and-setup.md) · [Indeks Backend](../docs/engineering/backend/README.md) · [Arsitektur](../docs/engineering/backend/architecture.md) · [Deploy](../docs/engineering/backend/deployment.md) · [Bukti Pengujian](../docs/engineering/backend/api-testing.md)
