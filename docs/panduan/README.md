# Panduan Ringkas Backend seporsee (Bahasa Indonesia)

Folder ini merangkum seluruh kebutuhan harian tim backend, frontend Flutter, dan operator server secara ringkas dan padat.

| Topik | Berkas | Isi Utama |
| --- | --- | --- |
| **Audit Sinkronisasi & Panduan Konfigurasi** | [audit-sinkronisasi-dan-panduan-konfigurasi.md](audit-sinkronisasi-dan-panduan-konfigurasi.md) | Matriks sinkronisasi 4-arah (`00`–`17` Desain ↔ Flutter ↔ API ↔ Docs), status verifikasi, dan checklist lengkap konfigurasi lokal hingga produksi. |
| **Konfigurasi `.env` & Deploy** | [env-dan-setup.md](env-dan-setup.md) | Daftar lengkap variabel `.env`, cara generate kunci, kredensial provider, Docker Compose, dan Cloudflare Tunnel (`8888`). |
| **Daftar 51 Endpoint API** | [daftar-endpoint.md](daftar-endpoint.md) | Seluruh method, URL path, header/auth, SSE streaming chat, RAG PDF, dan pemetaan 18 layar (`00`–`17`). |
| **Testing & Troubleshooting** | [testing-dan-troubleshooting.md](testing-dan-troubleshooting.md) | Cara jalanin semua tes, contoh `curl` cepat (login demo, SSE, Swagger), dan solusi kendala umum. |

---

## Mulai Cepat (1 Perintah)

Semua skrip ada di [scripts/](../../scripts/README.md):

```bash
# Linux / macOS / WSL / Git Bash
./scripts/seporsee.sh setup       # install + .env + migrasi + seed + doctor
./scripts/seporsee.sh dev         # nyalakan API di http://127.0.0.1:8888
./scripts/seporsee.sh test-all    # jalankan seluruh quality gate + 74 tes backend
./scripts/seporsee.sh docker-up   # build & jalankan Docker produksi (port 8888)
```

```powershell
# Windows PowerShell 5.1 / 7+
.\scripts\seporsee.ps1 setup
.\scripts\seporsee.ps1 dev
.\scripts\seporsee.ps1 test-all
.\scripts\seporsee.ps1 docker-up
```

## Ringkasan Info Penting

- **Base URL Lokal**: `http://127.0.0.1:8888`
- **Base URL Produksi (Cloudflare Tunnel)**: `https://api.rafitesting.cloud` → `http://localhost:8888`
- **Swagger UI**: `http://127.0.0.1:8888/docs` (di produksi tertutup; buka dengan header `x-docs-token`)
## 5 Akun Seed Demo (Non-Produksi — dari `pnpm api:db:seed`)

Semua akun demo memakai **password yang sama**: **`seporsee-demo-2026`** (seluruh data seed sintetis otomatis dilewati saat `NODE_ENV=production`).

| Email | Nama | Onboarding | Alergi | Ringkasan Beranda | Cocok Untuk Uji |
| --- | --- | --- | --- | --- | --- |
| `demo@seporsee.local` | Rafi Demo | Selesai (`4`) | Tidak ada | Tampil | Akun utama (sudah ada 1 scan, 1 jurnal hari ini, 1 chat asisten) |
| `melia@seporsee.local` | Melia | Selesai (`4`) | Kacang, kedelai, wijen | Tampil | Uji peringatan alergi pada Asisten Gizi & Perbandingan |
| `hasan@seporsee.local` | Hasan | Selesai (`4`) | Kerang, susu | Tersembunyi | Uji tampilan Beranda saat ringkasan dimatikan (`summary: null`) |
| `budi@seporsee.local` | Budi Baru | Baru (`1`) | Belum diisi | Tersembunyi | Uji alur Onboarding dari awal (layar `05`–`08`) |
| `siti@seporsee.local` | Siti | Selesai (`4`) | Tidak ada | Tampil | Akun pembanding untuk uji isolasi data lintas akun (`404`) |
