# Panduan Ringkas Testing, Contoh `curl`, & Troubleshooting

---

## 1. Menjalankan Pengujian

| Tujuan | Linux / macOS / WSL | Windows PowerShell | Cakupan |
| --- | --- | --- | --- |
| **Cek cepat (tanpa DB)** | `./scripts/seporsee.sh check` | `.\scripts\seporsee.ps1 check` | Skills, Biome lint, typecheck, build, 45 unit/kontrak 51 ops/keamanan, `pnpm audit`. |
| **Semua tes (76 tes)** | `./scripts/seporsee.sh test-all` | `.\scripts\seporsee.ps1 test-all` | `check` + 20 Postgres (RAG, SSE, akun demo) + 9 Mailpit + 2 SeaweedFS S3. |
| **Cek kondisi `.env` & DB** | `./scripts/seporsee.sh doctor` | `.\scripts\seporsee.ps1 doctor` | Parity `.env`, PostgreSQL, seed/RAG, email, S3/R2, Google, DeepSeek. |
| **Per suite (manual)** | `pnpm api:test` · `api:test:postgres` · `api:test:mailpit` · `api:test:s3` | Sama (pakai `pnpm.cmd` jika perlu) | Menjalankan satu lapisan pengujian saja. |

---

## 2. Contoh Uji Cepat via `curl` (Port `8888`)

### A. Cek Kesehatan & Login Akun Seed Demo

```bash
# 1. Cek liveness & readiness
curl -sS http://127.0.0.1:8888/health
curl -sS http://127.0.0.1:8888/ready

# 2. Login salah satu dari 5 akun seed demo (password sama: seporsee-demo-2026) -> ambil accessToken
curl -sS -X POST http://127.0.0.1:8888/v1/auth/login \
  -H "content-type: application/json" \
  -d '{"email":"demo@seporsee.local","password":"seporsee-demo-2026"}'
```

### B. Cek Profil, Beranda, & Pencarian RAG

```bash
TOKEN="<accessToken-dari-login>"

curl -sS http://127.0.0.1:8888/v1/me -H "authorization: Bearer $TOKEN"
curl -sS http://127.0.0.1:8888/v1/home -H "authorization: Bearer $TOKEN"
curl -sS "http://127.0.0.1:8888/v1/knowledge/search?q=gizi" -H "authorization: Bearer $TOKEN"
```

### C. Uji Real-Time Chat Streaming (SSE)

```bash
# 1. Buat percakapan mode perbandingan
CONV_ID="<conversationId-dari-POST-/v1/conversations>"

# 2. Stream jawaban SSE (pakai -N agar curl tidak menahan buffer)
curl -N -X POST "http://127.0.0.1:8888/v1/conversations/$CONV_ID/messages/stream" \
  -H "authorization: Bearer $TOKEN" \
  -H "content-type: application/json" \
  -d '{"mode":"comparison","message":"Bandingkan protein tempe goreng dan tempe rebus per 100 gram"}'
```

### D. Akses Swagger di Produksi (`DOCS_TOKEN`)

```bash
curl -sS https://api.rafitesting.cloud/docs/json -H "x-docs-token: $DOCS_TOKEN"
```

---

## 3. Troubleshooting Cepat

| Masalah | Penyebab Umum | Solusi |
| --- | --- | --- |
| `EADDRINUSE` pada port `8888` | SeaweedFS dev atau proses lama masih memakai port `8888`. | Pastikan SeaweedFS dev dijalankan dengan `-filer.port=18889` (lihat [deployment.md](../engineering/backend/deployment.md#native-seaweedfs-on-windows)). |
| `pnpm` ditolak di Windows PowerShell | ExecutionPolicy memblokir `pnpm.ps1`. | Gunakan `.\scripts\seporsee.ps1 ...` atau `pnpm.cmd ...`. |
| `api:test:postgres` gagal izin `permission denied` | Role `seporsee_test_runtime` belum mendapat grant terbaru. | Jalankan `pnpm api:db:setup` ke DB test (`RUNTIME_DB_ROLE=seporsee_test_runtime`). |
| Startup gagal di `production` | `DATABASE_URL` atau `AUTH_RATE_LIMIT_KEY` kosong, atau URL DB non-lokal tanpa `?sslmode=verify-full`. | Lengkapi `.env` lalu verifikasi dengan `./scripts/seporsee.sh doctor`. |
| Swagger `/docs` mengembalikan `404` | Mode `production` atau bind non-loopback tanpa token. | Set `DOCS_TOKEN` (≥32 char) lalu kirim header `x-docs-token`. |
| Email OTP tidak terkirim lokal | Mailpit belum berjalan di `127.0.0.1:1025` atau `REGISTRATION_OTP_KEY` kosong. | Nyalakan `api/.local/mailpit/mailpit.exe` dan pastikan kunci 64-hex terisi. |
