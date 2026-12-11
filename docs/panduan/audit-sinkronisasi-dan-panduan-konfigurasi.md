# Audit Sinkronisasi 4-Arah & Panduan Konfigurasi Lengkap (`seporsee`)

Dokumen ini merupakan hasil pengecekan menyeluruh lintas **4 lapisan utama proyek**:
1. **Desain UI SVG/PNG** (`assets/ui-design/svg/00..17` & `png/00..17`)
2. **Aplikasi Flutter** (`app/lib/` & `app/test/`)
3. **Backend API Fastify + PostgreSQL** (`api/src/`, `api/migrations/`, `api/tests/`)
4. **Dokumentasi & Kontrak OpenSpec** (`docs/`, `openspec/`, `api/README.md`)

Di bagian kedua, dokumen ini merangkum **seluruh daftar tindakan, file konfigurasi, secret, layanan eksternal, dan langkah verifikasi** yang harus disiapkan oleh pengembang/operator (**Rafi**) di luar kode agar aplikasi siap diuji end-to-end di lokal maupun diluncurkan ke staging/produksi.

---

## 1. Matriks Sinkronisasi 18 Layar Desain (`00`–`17`)

| No | Desain SVG/PNG | Layar & Rute Flutter | Endpoint Backend Terhubung | Status Sinkronisasi | Catatan / Batas Perangkat |
| --- | --- | --- | --- | --- | --- |
| `00` | `00-component-sheet` | Komponen bersama (`app/lib/core/widgets/`, `core/theme/`) | — | **Sinkron** | Token warna, tipografi, tombol, dan bottom nav bersama. |
| `01` | `01-splash-screen` | `SplashScreen` (`/`) | `GET /health`, `GET /v1/me` (restore sesi & `onboardingStep` `1`–`4`) | **Sinkron** | Otomatis mengarahkan ke Beranda, Onboarding sesuai step, atau Getting Started. |
| `02` | `02-getting-started` | `GettingStartedScreen` (`/getting-started`) | — (lokal `SharedPreferences`) | **Sinkron** | Transisi ke `/register` dan `/login`. |
| `03` | `03-daftar-akun` | `RegisterScreen` (`/register`) | `GET /v1/legal/current`, `POST /v1/auth/register`, `POST /v1/auth/google/challenges`, `POST /v1/auth/google` | **Sinkron** | Validasi sandi 15–128 karakter, tampilkan error inline `WEAK_PASSWORD`, versi legal live. |
| `04` | `04-verifikasi-otp-email` | `VerifyEmailOtpScreen` (`/verify-email-otp`) | `POST /v1/auth/email/verify`, `POST /v1/auth/email/resend`, `PATCH /v1/auth/email/address`, `POST /v1/auth/google` | **Sinkron** | `challengeId` hanya di memori, `operationId` UUID, cooldown 60 detik, legal version live pada alternatif Google. |
| `05` | `05-masuk-akun` | `LoginScreen` (`/login`) | `POST /v1/auth/login`, `POST /v1/auth/google/challenges`, `POST /v1/auth/google`, `POST /v1/auth/password/reset-requests`, `POST /v1/auth/password/resets` | **Sinkron** | Termasuk dialog alur 2 tahap Lupa Kata Sandi (minta email + masukkan token & sandi baru). |
| `06` | `06-ketentuan-privasi` | `LegalDocumentsScreen` (`/legal`) | `GET /v1/legal/current` | **Sinkron** | Menampilkan dokumen aktif + tanggal berlaku `Asia/Jakarta` + retry jika offline. |
| `07` | `07-onboarding-1-fokus` | `OnboardingFocusScreen` (`/onboarding/focus`) | `PATCH /v1/me/preferences` (`onboardingStep: 2`) | **Sinkron** | Multi-fokus (`daily-nutrition`, `compare-labels`, `local-foods`, `daily-journal`) & Lewati. |
| `08` | `08-onboarding-2-alergi` | `OnboardingAllergiesScreen` (`/onboarding/allergies`) | `PATCH /v1/me/preferences` (`onboardingStep: 3`) | **Sinkron** | Membedakan `unanswered`, `none`, dan `reported` (alergen baku + kustom). |
| `09` | `09-onboarding-3-gaya-belajar` | `OnboardingStyleScreen` (`/onboarding/style`) | `PATCH /v1/me/preferences` (`onboardingStep: 4`) | **Sinkron** | Gaya `concise`/`detailed`/`unset`, toggle `showHomeSummary`, otomatis invalidate cache Profil & Beranda. |
| `10` | `10-beranda` | `HomeScreen` (`/home`) | `GET /v1/home`, `GET /v1/me`, `POST /v1/media/uploads` (via galeri) | **Sinkron** | Grafik tren energi 7 hari live, ringkasan `Asia/Jakarta`, 5 entri terbaru, tombol Galeri terhubung ke `ImagePicker` + `scanWorkflowProvider`. |
| `11` | `11-asisten` | `AssistantScreen` (`/assistant`) | `POST/GET/DELETE /v1/conversations*`, `POST .../messages/stream` (SSE), `POST .../messages`, `POST .../preference-proposals/{id}/resolve`, `GET /v1/knowledge/*` | **Sinkron** | Streaming SSE real-time, riwayat chat, tabel perbandingan 4 baris, multi-sitasi, konfirmasi preferensi, multi-turn (6 pesan), lepas konteks awal saat `Chat baru`. |
| `12` | `12-scan-kamera` | `ScanCameraScreen` (`/scan`) | `POST /v1/media/uploads` (lewat `scanWorkflowProvider`) | **Sinkron** | Kamera & galeri (`image_picker`), tombol toggle mode **Hidangan / Label** ke `/scan/confirm` atau `/scan/label`. *ML Kit food gate on-device masih tahap native perangkat.* |
| `13` | `13-scan-konfirmasi-porsi` | `ScanPortionConfirmScreen` (`/scan/confirm`) | `POST /v1/media/uploads`, `GET /v1/catalog/foods`, `POST /v1/scans`, `POST /v1/scans/{id}/confirmations` | **Sinkron** | Thumbnail foto tangkapan, `Foto ulang` kembali ke kamera, pencarian katalog pangan, input `Gram` (1–5000 g), 4 cara olah. |
| `14` | `14-scan-hasil-estimasi` | `ScanEstimationResultScreen` (`/scan/result`) | `POST /v1/scans/{id}/confirmations` (revisi porsi tanpa vision ulang), `POST /v1/journal-entries` (`saveId` UUID) | **Sinkron** | Render hasil deterministik live (serat/natrium/catatan/alergen/sumber), sheet `Edit Porsi` menghitung ulang via API, tombol `Tambahkan ke Jurnal` & `Tanya AI` terhubung. |
| `15` | `15-scan-label-gizi` | `ScanNutritionLabelScreen` (`/scan/label`) | `POST /v1/scans` (`kind: label`), `POST /v1/scans/{id}/confirmations`, `POST /v1/journal-entries` | **Sinkron** | Edit per baris & modal `Edit semua` (termasuk nama produk, takaran saji, jumlah sajian/kemasan, konsumsi, karbo, lemak jenuh, garam), selalu konfirmasi revisi terbaru sebelum simpan jurnal. *OCR Latin otomatis on-device masih tahap native perangkat.* |
| `16` | `16-riwayat` | `HistoryScreen` (`/history`) | `GET /v1/journal-entries` (cursor), `GET /sync`, `PATCH /v1/journal-entries/{id}`, `POST /removals`, `POST /restorations`, `DELETE /v1/journal-entries/{id}`, `GET /v1/media/{id}/content`, `DELETE .../media` | **Sinkron** | Thumbnail & dialog zoom memakai foto privat berotorisasi Bearer, banner informatif jika foto >10 hari (`410`) / dihapus, rincian gizi lengkap (termasuk serat/gula/natrium), mutasi langsung memperbarui Beranda. |
| `17` | `17-profil-saya` | `ProfileScreen` (`/profile`) | `GET /v1/me`, `PATCH /v1/me/profile`, `PATCH /v1/me/preferences`, `GET /v1/me/data-summary`, `GET/DELETE /v1/me/media`, `POST /v1/auth/google/link`, `POST /v1/auth/logout`, `POST /v1/me/deletions`, `GET /v1/me/deletions/status` | **Sinkron** | Edit nama/alergi/preferensi (langsung refresh Beranda), ringkasan data server, hapus massal foto server, tautkan Google, keluar akun → `/login`, hapus akun (`HAPUS AKUN` + kata sandi jika `hasPassword`) + tampilkan struk & tombol `Periksa status penghapusan`. |

---

## 2. Ringkasan Perbaikan Sinkronisasi yang Telah Dikerjakan

### A. Lapisan Flutter (`app/`)
- **Klien Jaringan & Auth (`core/network/`)**: Single-flight refresh mutex (mencegah dua request `401` paralel memicu rotasi ganda), parser amplop galat Fastify (`{error, message, requestId}`), raw binary upload/download media privat, parser SSE (`status`/`delta`/`done`/`error`), dan port default `8888`.
- **Beranda (`10`)**: Menggambar grafik tren energi 7 hari secara dinamis dari `GET /v1/home`, menampilkan hingga 5 entri terbaru, dan menghubungkan tombol `Galeri` ke `ImagePicker` → `scanWorkflowProvider`.
- **Pemindaian (`12`–`15`)**: Menambahkan sakelar mode `Hidangan`/`Label` di kamera, thumbnail foto & pencarian katalog `GET /v1/catalog/foods` di layar konfirmasi porsi, re-kalkulasi live `Edit Porsi` di layar hasil, serta form lengkap + revisi otomatis pada layar label gizi.
- **Riwayat (`16`)**: Memuat foto privat berotorisasi Bearer di daftar dan dialog zoom, menampilkan pemberitahuan retensi 10 hari bila foto kedaluwarsa/dihapus, menampilkan zat gizi tambahan (`fibreG`, `sugarG`, `sodiumMg`, `saturatedFatG`, `saltG`), serta meng-invalidate `homeDashboardProvider` di setiap mutasi.
- **Profil (`17`), OTP (`04`), Onboarding (`09`), & Asisten (`11`)**: Mengekspos tombol cek status penghapusan (`GET /v1/me/deletions/status`) saat struk `pending`, mengarahkan layar nonaktif ke `/login`, membuka `/legal` penuh di router, membaca versi legal live pada tombol alternatif Google di OTP, meng-invalidate Profil & Beranda seusai onboarding selesai, dan memutus konteks awal (`Membahas:`) saat pengguna memulai `Chat baru` di Asisten.

### B. Lapisan Backend (`api/`) & Dokumentasi (`docs/`)
- **Fallback Vision DeepSeek (`api/src/modules/scans/vision-provider.ts`)**: Menambahkan `try/catch` dan fallback otomatis ke `proposeLocalMealCandidates` ketika request DeepSeek vision gagal jaringan, timeout, status non-2xx, atau JSON tidak valid (selaras dengan `assistant/provider.ts`).
- **Kontrak OpenAPI Operator (`api/src/modules/knowledge/knowledge-routes.ts`)**: Menambahkan deklarasi `security: [{ operatorToken: [] }]` pada endpoint `/publish` dan `/revoke` (diverifikasi di `api/tests/contract.test.ts`).
- **Kontrak Asisten & Profil**: `requestTimeout: 30_000` untuk SSE, `hasPassword` & `googleLinked` pada `/v1/me*`, riwayat multi-turn 6 pesan + `confirmedPreferences` pada Asisten, guard `NODE_ENV=production` penuh di `api/src/postgres/seed.ts`, dan pemangkasan `api/src/modules/assistant/provider.ts` agar tetap `<= 200` baris (`198` baris).
- **Sinkronisasi Dokumentasi**: Menyelaraskan peta nomor layar `00`–`17` di `daftar-endpoint.md` & `api/README.md`, menambahkan catatan `hasPassword`/`googleLinked`, perilaku no-op `seed.ts` di produksi, catatan `POSTGRES_PASSWORD` & TLS pada `--profile with-db`, serta jumlah operasi (`51/51`) dan jumlah tes aktual (`74` tes backend + `92` tes Flutter).

---

## 3. Status Pengujian: Sudah Terverifikasi vs Belum Dapat Diuji Lokal

### Pengecekan Asisten dan akses produksi 11 Desember 2026

- [x] Pakai header logo seporsee dan navbar bawah. Isi ruang di antaranya dengan pesan, kolom ketik, dan lampiran. Terapkan gelembung Warm Lime-Mint dan teks pesan 16 sp.
- [x] Uji batal dari Galeri tanpa meninggalkan draf. Gunakan rute kamera lampiran khusus dan hilangkan badge pada pratinjau Scan.
- [x] Jalankan Object Detection, Image Labeling sebagai pemeriksaan cadangan, dan OCR Latin lokal. Uji urutan kiri ke kanan untuk angka dan satuan dari tabel dua kolom.
- [x] Uji tiga gambar sintetis langsung pada Samsung SM A366B dengan Android 16. Hidangan diterima, tabel terbaca sebagai 140 kkal dan 110 mg natrium, dan gambar non-pangan ditolak. Fixture ada di `app/integration_test/scan_photo_gate_test.dart`.
- [ ] Uji tombol jepret dan pemilih Galeri dengan foto pengguna dari awal sampai lampiran terkirim. Tes widget mencakup navigasi kamera, batal dari Galeri, dan draf yang tetap tersimpan.
- [x] Baca skema Supabase melalui koneksi runtime. Skema `seporsee` berisi 27 tabel, 19 migrasi, 2 dokumen legal, 34 pangan terbit, dan 6 dokumen RAG terbit. Skema `public` kosong. Klien memakai TLS dengan verifikasi sertifikat.
- [ ] Alihkan koneksi runtime Supabase ke role khusus dengan hak minimum dan verifikasi operasi aplikasi dari role tersebut. Konfigurasi yang diperiksa masih memakai `postgres`.
- [x] Cek tunnel, respons `/ready`, dan OpenAPI terlindungi. Ketiganya dapat dijangkau.
- [x] Cek daftar model DeepSeek, respons chat, visi dari JPEG sintetis sekitar 12 KB, dan pencarian publik. Semua merespons HTTP 200. Satu probe visi dengan PNG asli melewati batas waktu 12 detik.
- [x] Cek daftar bucket R2 dengan permintaan S3 bertanda tangan. Bucket pengetahuan memuat 6 objek PDF dan satu PDF berhasil dibaca. Bucket media dapat dijangkau dan kosong saat diperiksa.
- [ ] Cocokkan arsip PDF dengan versi RAG aktif. Keenam objek PDF memiliki struktur kunci arsip yang benar, tetapi tidak ada yang cocok dengan pasangan ID dokumen dan versi terbit di Supabase saat diperiksa.
- [ ] Uji unggah, baca, dan hapus foto secara menyeluruh di lingkungan staging.
- [x] Cek domain pengirim Resend dan status pengiriman yang sudah tercatat. Domain terverifikasi dan enam pengiriman terbaru dari pengirim yang diperiksa berstatus `delivered`.
- [x] Cek konfigurasi client ID Google dan akses JWKS. Endpoint kunci publik merespons HTTP 200.
- [ ] Uji login Google dari perangkat dengan APK rilis dan akun uji.

Bootstrap memverifikasi 1.111 berkas tooling dan 81 bundel skill. Pemeriksaan Flutter lulus 112 tes, analisis statis, dan build APK debug. Backend lulus lint, typecheck, build, dan 49 tes. Validasi OpenSpec juga lulus.

### A. Sudah Terverifikasi Otomatis & Live Provider (2026-12-10)
| Lapisan | Perintah / Target | Hasil |
| --- | --- | --- |
| Skills & Bootstrap | `python -B .agents/verify-skills.py --bootstrap` | **Lulus** (1.111 berkas terlacak, 81 bundel skill) |
| Backend Lint | `pnpm api:lint` | **Lulus** (Biome 119 berkas, 0 error/warning) |
| Backend Typecheck & Build | `pnpm api:typecheck` & `pnpm api:build` | **Lulus** (`tsc --noEmit` & `api/dist/` bersih) |
| Backend Unit, Kontrak 51 Op & Security | `pnpm api:test` | **Lulus** (`46/46` tes lulus, mencakup 51/51 operasi OpenAPI, CSP, CORS, & ekstraksi PDF BGN + Permenkes 41/2014) |
| Backend Integrasi PostgreSQL & Mailpit | `pnpm api:test:postgres` & `pnpm api:test:mailpit` | **Lulus** (`21/21` PostgreSQL + `9/9` Mailpit, 0 gagal) |
| Audit Dependensi | `pnpm audit` | **Lulus** (0 kerentanan) |
| Flutter Static Analysis, Tests & APK | `flutter analyze --fatal-infos`, `flutter test`, `flutter build apk --release` | **Lulus** (0 isu, `96/96` tes lulus, signed Release APK dengan `google_sign_in` + ML Kit Image Labeling + ML Kit Text Recognition) |
| Live Cloud & Tunnel | `pnpm api:doctor` (`9/9 [OK]`), `https://api.rafitesting.cloud/ready` (`200`), `/v1/legal/current` (`200`), Swagger guard (`404`/`200`) | **Terhubung Penuh** (Supabase 19 migrasi + 2 dokumen legal UU PDP + 34 pangan TKPI + 6 PDF resmi terkompresi 733 chunk di RAG & R2, Resend verified, DeepSeek, Google JWKS) |

### B. Langkah Terakhir Sebelum Uji Produksi di HP Android
1. **Daftarkan Release SHA-1 ke Google Cloud Console:** tambahkan 1 OAuth Client Android baru (`id.seporsee.app`) dengan SHA-1 keystore release (`C8:2A:6E:AE:16:DF:82:CD:22:16:37:7D:B8:A6:24:8B:37:CF:B5:72`) dan klik **Publish app** (atau tambahkan akun uji di *Test users*).
2. **Nyalakan API & Worker Permanen di Server Host:** jalankan `pnpm api:start` + `pnpm api:worker:start` (atau `docker compose up -d`) dengan `NODE_EXTRA_CA_CERTS` menunjuk ke `api/.local/prod-ca-2021.crt` agar `https://api.rafitesting.cloud` selalu aktif.
3. **Instal APK Release & Uji E2E di Perangkat Android Fisik:** instal `app/build/app/outputs/flutter-apk/app-release.apk` di HP Android, uji login Google & Email OTP (Resend), kamera ML Kit food gate, OCR label gizi, simpan jurnal (foto R2), dan chat Asisten AI SSE (RAG 6 regulasi + DeepSeek).
4. **Hardening Pasca-Prototipe (Sebelum Publik Luas):** pisahkan role `seporsee_runtime` di Supabase, pasang rate-limit Cloudflare WAF pada endpoint berbayar (`/v1/scans`, `/v1/media/uploads`, `/v1/conversations/*/messages*`), dan uji backup/restore.

---

## 4. Checklist Tindakan & Konfigurasi untuk Rafi (Di Luar Kode)

Berikut seluruh hal teknis yang **harus Anda siapkan atau konfigurasi secara manual** di mesin lokal, dasbor cloud, dan build Android.

### Langkah 1 — Uji End-to-End Penuh di Mesin Windows Lokal
Semua biner lokal sudah tersedia di folder `api/.local/` (diabaikan oleh Git).

1. **Lengkapi `.env` lokal di root repo** (periksa terhadap [.env.example](../../.env.example)):
   - Pastikan dua key baru ikut ada agar `pnpm api:doctor` melaporkan 100% parity:
     ```env
     CORS_ALLOWED_ORIGINS=http://localhost:8080,http://127.0.0.1:8080
     GOOGLE_SERVER_CLIENT_ID=
     ```
     *(Kosongkan `CORS_ALLOWED_ORIGINS` jika hanya menguji di Android Emulator; isi origin localhost saat menguji lewat Flutter Web).*
   - Salin nilai `accessKey` dan `secretKey` dari `api/.local/seaweedfs/s3-dev.json` ke `S3_ACCESS_KEY_ID` dan `S3_SECRET_ACCESS_KEY` di `.env`.
2. **Nyalakan 3 layanan lokal** (tiap layanan di terminal PowerShell terpisah atau sebagai background service):
   ```powershell
   # 1. PostgreSQL lokal port 55432 (sesuaikan path pg_ctl sesuai instalasi PostgreSQL Anda)
   pg_ctl -D "api\.local\postgres\data" -o "-p 55432 -k ." start

   # 2. Mailpit (SMTP 1025 + Web UI http://127.0.0.1:8025)
   .\api\.local\mailpit\mailpit.exe --smtp 127.0.0.1:1025 --listen 127.0.0.1:8025

   # 3. SeaweedFS dev (S3 8333 — wajib ganti filer.port dari 8888 agar tidak bentrok dengan API!)
   .\api\.local\seaweedfs\weed.exe server -dir="api\.local\seaweedfs\dev" -ip=127.0.0.1 -master.port=9333 -volume.port=8081 -filer=true -filer.port=18889 -s3=true -s3.port=8333 -s3.config="api\.local\seaweedfs\s3-dev.json"
   ```
   *(Untuk menjalankan `pnpm api:test:s3`, nyalakan juga SeaweedFS test di port `28333` menggunakan `s3-test.json` sesuai [docs/engineering/backend/deployment.md](../engineering/backend/deployment.md#native-seaweedfs-on-windows)).*
3. **Jalankan setup DB, seed, doctor, dan seluruh 74 tes backend**:
   ```powershell
   .\scripts\seporsee.ps1 setup
   .\scripts\seporsee.ps1 test-all
   ```
4. **Jalankan Backend API + Worker**:
   ```powershell
   # Terminal A: API di http://127.0.0.1:8888 (Swagger UI: http://127.0.0.1:8888/docs)
   .\scripts\seporsee.ps1 dev

   # Terminal B: Background worker (pengiriman email reset sandi, cleanup OTP/sesi & foto >10 hari)
   .\scripts\seporsee.ps1 worker
   ```
5. **Jalankan Aplikasi Flutter ke Backend Lokal**:
   ```powershell
   Set-Location app

   # Android Emulator (10.0.2.2 memetakan ke 127.0.0.1 host Windows)
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8888

   # Perangkat Android fisik (via kabel USB + adb reverse, tidak perlu ubah IP):
   adb reverse tcp:8888 tcp:8888
   flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8888

   # Flutter Web (pastikan port 8080 ada di CORS_ALLOWED_ORIGINS pada .env):
   flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://127.0.0.1:8888
   ```
   > **Akun demo siap pakai (non-produksi)**: `demo@seporsee.local`, `melia@seporsee.local`, `hasan@seporsee.local`, `budi@seporsee.local`, `siti@seporsee.local` — seluruhnya memakai kata sandi **`seporsee-demo-2026`**.

---

### Langkah 2 — Siapkan Secret & Variabel `.env` Produksi / Staging
Jangan pernah memakai nilai contoh dari `.env.example` di server staging/produksi. Generate nilai acak baru:
```powershell
# Jalankan 2 kali: untuk REGISTRATION_OTP_KEY dan AUTH_RATE_LIMIT_KEY (64 hex / 32 byte)
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"

# Jalankan 2 kali: untuk OPERATOR_API_KEY dan DOCS_TOKEN (>= 32 karakter)
node -e "console.log(require('node:crypto').randomBytes(24).toString('hex'))"
```
Pastikan variabel inti produksi pada `.env` server terisi:
- `NODE_ENV=production`
- `PORT=8888` dan `HOST=0.0.0.0` (di dalam Docker `compose.yaml`, terikat ke host `127.0.0.1:8888`)
- `TRUST_PROXY=1` (wajib di belakang Cloudflare Tunnel agar rate limit membaca IP asli klien)
- `APP_TIMEZONE=Asia/Jakarta`
- `CORS_ALLOWED_ORIGINS=` (kosongkan untuk Android native saja, atau isi origin `https://...` persis untuk web)
- `ENABLE_IN_PROCESS_JOBS=false` (karena `compose.yaml` menjalankan container `worker` tersendiri)

---

### Langkah 3 — PostgreSQL Managed (Supabase atau PostgreSQL Produksi Ber-TLS)
1. Siapkan database PostgreSQL produksi dengan dua role terpisah:
   - **`seporsee_migrator`** (untuk `MIGRATION_DATABASE_URL`, dipakai hanya saat migrasi/setup).
   - **`seporsee_runtime`** (untuk `DATABASE_URL`, hanya mendapat hak minimum dari `api/src/postgres/grants.sql`).
2. Tambahkan **`?sslmode=verify-full`** pada kedua URL koneksi (backend memblokir startup produksi tanpa verifikasi TLS untuk host non-loopback).
3. Jalankan migrasi & grant minimum:
   ```bash
   docker compose run --rm api node api/dist/postgres/setup.js
   ```
4. **Peringatan Docker `--profile with-db`**: Container PostgreSQL bawaan di `compose.yaml` memakai `POSTGRES_PASSWORD` (default `seporsee_local_pg`) dan **tidak menyediakan sertifikat TLS** untuk `sslmode=verify-full`. Gunakan `--profile with-db` hanya untuk pengembangan/uji lokal, bukan produksi.

---

### Langkah 4 — Google Cloud Console (Google Sign-In Native Android)
1. Buka Google Cloud Console → **Google Auth Platform / OAuth Consent Screen**:
   - Konfigurasikan nama aplikasi `seporsee`, email dukungan, serta scope minimal (`openid`, `email`, `profile`).
   - Tambahkan akun penguji (Test Users) selama mode testing sebelum publikasi.
2. Buat **Android OAuth 2.0 Client ID**:
   - Package name: `id.seporsee.app`
   - Daftarkan sidik jari **SHA-1** dari keystore **debug** (untuk uji lokal) **dan** keystore **release / Play App Signing** (untuk produksi).
3. Buat **Web Application OAuth 2.0 Client ID**:
   - Salin Client ID-nya (`xxxx.apps.googleusercontent.com`) ke:
     - `.env` backend: `GOOGLE_SERVER_CLIENT_ID=<web-client-id>`
     - Build Flutter: `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>`
4. **Catatan implementasi Android native**: Saat ini `app/lib/features/auth/data/google_id_token_provider.dart` masih menyediakan interface stub yang mengembalikan pesan informatif sampai paket resmi `google_sign_in` (Android Credential Manager) dipasang dan diuji di perangkat Android asli dengan SHA-1 terdaftar.

---

### Langkah 5 — DeepSeek API (`DEEPSEEK_API_KEY`)
1. Buat API key sisi server di DeepSeek Platform dan simpan di `.env`:
   ```env
   DEEPSEEK_API_KEY=sk-...
   DEEPSEEK_BASE_URL=https://api.deepseek.com
   DEEPSEEK_CHAT_MODEL=deepseek-flash
   DEEPSEEK_VISION_MODEL=deepseek-flash
   ```
2. **Verifikasi penting model vision**: `api/src/modules/scans/vision-provider.ts` mengirim gambar dalam format OpenAI-compatible `image_url` (`data:image/jpeg;base64,...`). Pastikan model yang diisi pada `DEEPSEEK_VISION_MODEL` mendukung input multimodal `image_url` pada akun/endpoint DeepSeek Anda (atau arahkan `DEEPSEEK_BASE_URL` ke gateway OpenAI-compatible yang mendukung vision). Bila API vision menolak atau timeout, backend kini otomatis jatuh aman ke pencocok katalog lokal (`proposeLocalMealCandidates`) sehingga alur scan tetap tidak crash.

---

### Langkah 6 — Resend + Cloudflare DNS (Email OTP & Reset Sandi Produksi)
1. Siapkan subdomain pengirim khusus di Cloudflare DNS, misalnya **`mail.rafitesting.cloud`**.
2. Verifikasi domain di dasbor **Resend** dan pasang seluruh record **SPF**, **DKIM**, dan **DMARC** yang diberikan Resend di Cloudflare DNS.
3. Buat API key Resend (`re_...`) khusus pengiriman dan setel di `.env`:
   ```env
   EMAIL_TRANSPORT=resend
   EMAIL_FROM=seporsee <noreply@mail.rafitesting.cloud>
   RESEND_API_KEY=re_...
   ```
4. Uji pengiriman OTP dan reset kata sandi ke kotak masuk Gmail & Outlook asli untuk memastikan tidak masuk folder spam.

---

### Langkah 7 — Cloudflare R2 (Penyimpanan Foto Privat 10 Hari & PDF RAG)
1. Buat **2 bucket privat terpisah** di Cloudflare R2:
   - Bucket foto pengguna (`S3_BUCKET_MEDIA`, mis. `seporsee-media-prod`)
   - Bucket PDF pengetahuan gizi (`S3_BUCKET_KNOWLEDGE`, mis. `seporsee-knowledge-prod`)
2. **Matikan public access dan subdomain `r2.dev`** pada kedua bucket (semua akses harus lewat API Fastify + Bearer token).
3. Buat R2 API Token dengan izin khusus hanya untuk 2 bucket tersebut, lalu isi `.env`:
   ```env
   S3_ENDPOINT=https://<ACCOUNT_ID>.r2.cloudflarestorage.com
   S3_REGION=auto
   S3_BUCKET_MEDIA=seporsee-media-prod
   S3_BUCKET_KNOWLEDGE=seporsee-knowledge-prod
   S3_ACCESS_KEY_ID=<r2-access-key>
   S3_SECRET_ACCESS_KEY=<r2-secret-key>
   ```

---

### Langkah 8 — Cloudflare Tunnel & Docker Produksi (`api.rafitesting.cloud`)
1. Pastikan Cloudflare Tunnel (`cloudflared`) mengarahkan **`https://api.rafitesting.cloud` → `http://localhost:8888`**.
2. Jalankan build & deploy Docker Compose:
   ```bash
   docker compose build
   docker compose run --rm api node api/dist/postgres/setup.js
   docker compose up -d
   ```
3. Verifikasi liveness, readiness, dan proteksi Swagger di produksi:
   ```bash
   curl -sS https://api.rafitesting.cloud/ready
   # Harus 404 tanpa token, dan 200 dengan header x-docs-token:
   curl -i https://api.rafitesting.cloud/docs/json
   curl -sS -H "x-docs-token: $DOCS_TOKEN" https://api.rafitesting.cloud/docs/json | head -c 200
   ```
4. Uji endpoint SSE (`POST /v1/conversations/{id}/messages/stream`) melalui `https://api.rafitesting.cloud` untuk memastikan Cloudflare Tunnel mengalirkan chunk `event: status` / `delta` / `done` tanpa buffering tertahan.

---

### Langkah 9 — Publikasi Data Produksi Wajib (PENTING!)
> **Peringatan Keras:** Saat `NODE_ENV=production`, perintah `pnpm api:db:seed` / `node api/dist/postgres/seed.js` adalah **no-op penuh** (sengaja melewatkan semua data sintetis & 5 akun demo agar tidak bocor ke produksi).
> Akibatnya, database produksi yang baru selesai `setup.js` akan **kosong** pada tabel legal, katalog pangan, dan pengetahuan RAG hingga Anda menerbitkan data aslinya!

Yang **wajib diterbitkan** sebelum membuka produksi ke pengguna:
1. **Dokumen Legal Resmi (`seporsee.legal_documents`)**: Masukkan teks resmi Syarat & Ketentuan + Kebijakan Privasi berbahasa Indonesia dengan versi dan tanggal efektif resmi (tanpa ini, `GET /v1/legal/current` dan `POST /v1/auth/register` mengembalikan `503`).
2. **Katalog Pangan Terkurasi (`seporsee.food_catalog_items`)**: Masukkan data TKPI Kemenkes RI / sumber pangan resmi berstatus `published` (dibutuhkan untuk pencarian katalog, estimasi hidangan deterministik, dan perbandingan 2 makanan).
3. **PDF Pengetahuan Gizi Resmi (RAG)**: Dokumen lokal `api/.local/knowledge/incoming/peraturan-bgn-no-5-2026-mbg.pdf` sudah terverifikasi dapat diekstrak 8 halaman penuh. Intake dan terbitkan PDF resmi Anda via CLI atau endpoint operator:
   ```powershell
   # 1. Ekstrak PDF ke status in_review
   pnpm api:intake:pdf -- --file api/.local/knowledge/incoming/peraturan-bgn-no-5-2026-mbg.pdf --slug bgn-mbg-2026 --title "Peraturan BGN Nomor 5 Tahun 2026" --publisher "Badan Gizi Nasional RI" --version 2026.1

   # 2. Terbitkan versi setelah ditinjau (ganti <versionId> dari output langkah 1)
   pnpm api:intake:pdf -- --publish <versionId> --notes "Terverifikasi oleh tim gizi"
   ```

---

### Langkah 10 — Android Release Signing (`app/android/app/build.gradle.kts`)
Saat ini baris 36 di [build.gradle.kts](../../app/android/app/build.gradle.kts#L32-L38) masih memakai `signingConfig = signingConfigs.getByName("debug")` untuk build `release`. Sebelum merilis APK/AAB:
1. Buat keystore release di lokasi aman **di luar folder Git**:
   ```powershell
   keytool -genkey -v -keystore C:\secure-keys\seporsee-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias seporsee
   ```
2. Ambil sidik jari SHA-1 dari keystore tersebut (`keytool -list -v -keystore ...`) dan daftarkan di Google Cloud Console (Langkah 4).
3. Buat file `app/android/key.properties` (pastikan di-ignore Git) dan perbarui `signingConfigs` di `app/android/app/build.gradle.kts` untuk membaca `key.properties`.
4. Build rilis mengarah ke API produksi:
   ```powershell
   Set-Location app
   flutter build appbundle --release `
     --dart-define=API_BASE_URL=https://api.rafitesting.cloud `
     --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>
   ```

---

### Langkah 11 — Tahap Native Lanjutan (Opsional Pasca-Integrasi Dasar)
Dua kemampuan on-device khusus Android dari PRD/OpenSpec yang sengaja dipisahkan dari integrasi HTTP agar bisa dipasang bertahap di perangkat fisik:
1. **ML Kit Food Gate (`12-scan-kamera`)**: menyaring foto non-makanan di perangkat sebelum diunggah ke `POST /v1/media/uploads`.
2. **OCR Latin Lokal (`15-scan-label-gizi`)**: pra-isi otomatis angka label gizi kemasan dari kamera sebelum pengguna meninjau/mengoreksi dan mengonfirmasi ke `POST /v1/scans`.
3. **Plugin Google Sign-In Android (`google_sign_in`)**: implementasi konkret `GoogleIdTokenProvider` memakai Credential Manager untuk menghubungkan tombol Google ke `/v1/auth/google/challenges` & `/v1/auth/google`.
