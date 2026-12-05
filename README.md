<p align="center">
  <img src="assets/brand/png/seporsee-app-icon-freshmint.png" alt="Ikon aplikasi seporsee berlatar Fresh Mint" width="136" />
</p>

<h1 align="center">seporsee</h1>

<p align="center">
  <strong>Aplikasi mobile untuk estimasi kandungan gizi makanan melalui pemindaian cerdas dan Asisten AI berbasis pedoman terkurasi.</strong><br />
  <em>Usulan slogan produk: "Kenali makananmu, pahami gizimu."</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Android%20%28Utama%29%20%C2%B7%20Web%20%28Pendukung%29-1E624B?style=for-the-badge" alt="Platform Android dan Web" />
  <img src="https://img.shields.io/badge/Client-Flutter%20%C2%B7%20Dart%203.13-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter dan Dart" />
  <img src="https://img.shields.io/badge/API%20Target-Fastify%20%C2%B7%20TypeScript%20%C2%B7%20PostgreSQL-2F9B76?style=for-the-badge&logo=typescript&logoColor=white" alt="Fastify TypeScript PostgreSQL" />
  <img src="https://img.shields.io/badge/Tahap-Fondasi%20%26%20Spesifikasi%20Siap-24543D?style=for-the-badge" alt="Tahap Fondasi dan Spesifikasi Siap" />
</p>

<p align="center">
  <a href="#ringkasan-eksekutif">Ringkasan</a> &bull;
  <a href="#mengapa-masalah-ini-nyata">Data Masalah</a> &bull;
  <a href="#cara-kerja-dan-nilai-produk">Cara Kerja</a> &bull;
  <a href="#segmen-pengguna">Pengguna</a> &bull;
  <a href="#pratinjau-desain-antarmuka">Desain UI</a> &bull;
  <a href="#arsitektur-dan-batasan-teknis">Arsitektur</a> &bull;
  <a href="#status-proyek-dan-peta-jalan">Status &amp; Roadmap</a> &bull;
  <a href="#memulai-di-lingkungan-lokal">Mulai Lokal</a> &bull;
  <a href="#sumber-data-dan-referensi">Sumber</a>
</p>

---

## Ringkasan Eksekutif

**seporsee** membantu pengguna di Indonesia mengenali makanan lewat kamera, memeriksa perkiraan kandungan gizinya dari sumber pangan terstruktur, dan berdiskusi dengan Asisten AI yang merujuk pada pedoman resmi. Produk menempatkan **pemindaian makanan (Scan)** sebagai pintu masuk utama dan **satu ruang Asisten AI** sebagai pusat edukasi gizi dalam Bahasa Indonesia (`id-ID`, `Asia/Jakarta`).

Rancangan produk memprioritaskan kejujuran data di atas tebakan model bahasa. Model visi komputer membantu mengenali kandidat hidangan dan membaca teks label kemasan, tetapi pengguna selalu mengonfirmasi nama makanan, komponen, metode olah, dan porsi sebelum backend menghitung estimasi gizi secara deterministik dari basis data komposisi pangan seperti **TKPI 2020** dan **USDA FoodData Central**.

### Posisi dan Batas Klaim Produk

| Yang dilakukan seporsee | Yang bukan merupakan seporsee |
| --- | --- |
| Mengenali kandidat makanan dan membaca teks label gizi kemasan lewat kamera atau galeri | Alat diagnosis penyakit atau penentu terapi medis |
| Menghitung estimasi energi, makro, serat, dan natrium dari basis data terstruktur sesuai porsi pilihan pengguna | Pengganti dokter, ahli gizi, atau alat ukur laboratorium |
| Menyajikan penjelasan zat gizi, perbandingan makanan, dan rujukan pedoman melalui Asisten AI | Jaminan bahwa makanan aman bagi penderita alergi hanya dari foto |
| Mencatat konsumsi harian secara sukarela lewat aksi eksplisit **Tambahkan ke Jurnal** | Sistem yang menyimpulkan bahan tersembunyi (minyak, gula, garam, kontaminasi silang) tanpa konfirmasi |

---

## Mengapa Masalah Ini Nyata

Masalah yang dipecahkan seporsee berakar pada tiga temuan empiris di Indonesia terkait pola konsumsi berisiko, literasi label kemasan, dan ketiadaan informasi gizi pada pangan siap santap.

### 1. Beban Pola Konsumsi Berisiko dan Obesitas Meningkat

Berdasarkan **Survei Kesehatan Indonesia (SKI) 2023** dari Badan Kebijakan Pembangunan Kesehatan (BKPK) Kementerian Kesehatan RI:

- **47,5%** penduduk Indonesia berusia &ge; 3 tahun memiliki kebiasaan mengonsumsi makanan atau minuman tinggi gula &ge; 1 kali per hari.
- Prevalensi obesitas penduduk dewasa (&ge; 18 tahun, IMT &gt; 27) naik dari **21,8%** pada Riskesdas 2018 menjadi **23,4%** pada SKI 2023, disertai prevalensi berat badan lebih (*overweight*) sebesar **14,3%**.
- **Permenkes RI Nomor 41 Tahun 2014** menetapkan batas anjuran konsumsi harian Gula, Garam, dan Lemak (GGL) sebesar maksimum **50 g gula**, **2.000 mg natrium (5 g garam)**, dan **67 g lemak** per orang per hari untuk menekan risiko penyakit tidak menular.

### 2. Label Kemasan Dibaca Sekilas, Bukan Tabel Gizinya

Studi **Mauludyani dkk. (2021)** di *Jurnal Gizi dan Pangan* (IPB University) terhadap 400 responden dewasa di Indonesia menemukan kesenjangan antara kebiasaan melihat kemasan dan pemahaman tabel gizi:

- Hampir **70%** responden menyatakan membaca label kemasan secara umum (seperti tanggal kedaluwarsa atau penanda halal).
- Hanya **37,5%** responden yang benar-benar memperhatikan tabel **Informasi Nilai Gizi (ING)** sebelum membeli produk.
- Rata-rata skor pengetahuan objektif mengenai informasi gizi hanya **7,7 dari 14** (sekitar **55%**), menunjukkan angka takaran saji, satuan gram/miligram, dan % AKG masih sulit dipahami oleh masyarakat awam.

### 3. Titik Buta Kuliner Makanan Siap Santap

Berbeda dengan produk kemasan berpindai barcode, mayoritas makanan harian di Indonesia berupa hidangan piring atau masakan warung tanpa kemasan standar.

- Studi **Nasution dkk. (2024)** di *Journal of Consumer Sciences* (IPB University) melaporkan bahwa **92,5%** produsen makanan siap santap dalam studi tersebut tidak memiliki informasi kandungan gula, garam, dan lemak pada produknya; penyesuaian komposisi GGL umumnya baru dilakukan produsen jika diminta konsumen (2% hingga 11%).
- Studi eksperimental **Colozza dkk. (2026)** di *BMJ Public Health* terhadap **4.039 partisipan** berusia 16 sampai 78 tahun di Indonesia menunjukkan bahwa penyajian informasi gizi yang ringkas dan mudah dibandingkan membantu responden memilih makanan yang lebih sehat daripada format tabel konvensional saja.

### Peluang dan Kejujuran Bisnis (Sudut Pandang Founder &amp; Investor)

Banyak aplikasi pelacak kalori konvensional mengandalkan input manual berbasis gramasi baku Barat atau database *crowdsourced* tanpa penanda ketidakpastian. seporsee dirancang untuk konteks kuliner Indonesia dengan alur cepat *foto &rarr; konfirmasi &rarr; pahami*, serta memisahkan nilai estimasi model, pembacaan OCR, dan data sumber resmi.

Sesuai [PRD v1.1](docs/product/seporsee-prd-v1.1.md) bagian 2.1 dan 25.1, aspek berikut tetap dicatat terbuka sampai validasi lapangan selesai:

- Segmentasi pengguna prioritas, *willingness to pay*, harga, dan model bisnis berstatus **perlu riset dan validasi** (repositori ini belum mencatat pendapatan, transaksi, ataupun uji pengguna produksi).
- Metrik produk dan kualitas AI sudah ditetapkan kerangkanya di PRD v1.1 bagian 23, dan angka target baru akan dikunci setelah pengukuran baseline pada tahap implementasi prototipe.

---

## Cara Kerja dan Nilai Produk

### Alur Pengguna Utama

```text
Kamera / Galeri / Kamera Asisten
  ├── Cek lokal di perangkat (ML Kit gate & OCR)
  │     ├── Foto makanan layak ──► Atur porsi, cara olah & dikte opsional ──► Analisis dengan AI (DeepSeek)
  │     │                                                                        └── Konfirmasi/koreksi kandidat ──► Kalkulasi deterministik
  │     ├── Bukti tabel gizi terbaca ──► OCR Latin & parser tabel lokal ──► Koreksi field/massal ──► Kalkulasi per sajian & kemasan
  │     └── Bukan makanan / buram / tidak terbaca ──► Tahan unggahan & pandu foto ulang
  └── Hasil analisis ──► Tanya AI tentang makanan ini   atau   + Tambahkan ke Jurnal (eksplisit)
```

### Enam Prinsip Desain Produk

| Prinsip | Penerapan di seporsee |
| --- | --- |
| Gerbang on-device sebelum AI cloud | Google ML Kit memeriksa kelayakan foto makanan langsung di perangkat Android sebelum pengguna mengetuk **Analisis dengan AI**. Foto non-makanan atau buram ditahan secara lokal agar kuota server dan biaya API tidak terbuang. |
| Satu ruang Asisten terpadu | Konsultasi gizi, perbandingan dua makanan dengan satuan setara, edukasi label kemasan, dan tindak lanjut hasil scan berada dalam satu layar Asisten tanpa memecah fitur ke banyak menu terpisah. |
| Koreksi pengguna dan kalkulasi deterministik | Perubahan porsi pada hasil scan tidak memanggil model visi ulang. Perhitungan nutrisi memakai angka komposisi terstruktur atau hasil pembacaan label yang sudah dikonfirmasi pengguna. |
| Scan tidak sama dengan konsumsi | Memotret makanan atau bertanya kepada Asisten tidak otomatis menambah catatan harian. Data hanya masuk ke Riwayat dan ringkasan Beranda ketika pengguna menekan **Tambahkan ke Jurnal**. |
| Pengisian profil bertahap | Onboarding hanya meminta informasi awal yang ringkas (fokus tujuan, alergi makanan dengan opsi eksklusif **Tidak ada**, dan gaya penjelasan AI). Konteks sensitif seperti alergi dikirim secara minimal dan tidak memunculkan klaim aman mutlak dari foto. |
| Retensi foto server 10 hari | Foto dan thumbnail jurnal di server kedaluwarsa serta dihapus terjadwal 10 hari sejak aksi simpan. Data gizi, sumber rujukan, dan salinan foto privat di perangkat tetap tersedia selama tidak dihapus oleh pengguna. |

---

## Segmen Pengguna

PRD v1.1 bagian 3.3 merumuskan lima kelompok pengguna awal untuk diuji melalui wawancara, survei, dan uji prototipe:

- Masyarakat umum yang ingin memahami perkiraan kandungan gizi dari makanan piring sehari-hari dan produk kemasan.
- Mahasiswa dan pelajar yang membutuhkan literasi pangan dan gizi berbasis sumber yang dapat ditelusuri.
- Keluarga yang ingin memahami komposisi masakan harian tanpa menimbang setiap bahan secara kaku.
- Pengguna dengan alergi atau preferensi makanan tertentu yang membutuhkan penyaringan saran menu beserta peringatan bahan tersembunyi.
- Komunitas atau institusi pendidikan yang memerlukan media edukasi gizi berbasis pedoman nasional.

---

## Pratinjau Desain Antarmuka

Seluruh **18 layar desain Android (`00` sampai `17`)** telah tersedia sebagai master SVG sliceable (`<g id="...">` terpisah, elemen `<text>` hidup) dan render PNG beresolusi tinggi di [assets/ui-design/](assets/ui-design/README.md).

> Catatan kejujuran: gambar di bawah ini adalah **aset desain antarmuka target (`assets/ui-design/preview/`)** beserta data fixture sintetis untuk panduan implementasi, bukan tangkapan layar aplikasi produksi yang sudah terhubung ke backend.

| Beranda (Layar 10) | Scan Kamera (Layar 12) | Detail &amp; Porsi (Layar 13) | Hasil Estimasi (Layar 14) |
| :---: | :---: | :---: | :---: |
| <img src="assets/ui-design/preview/10-beranda.png" width="185" alt="Desain Beranda seporsee" /> | <img src="assets/ui-design/preview/12-scan-kamera.png" width="185" alt="Desain Scan Kamera seporsee" /> | <img src="assets/ui-design/preview/13-scan-konfirmasi-porsi.png" width="185" alt="Desain Detail Makanan dan Porsi" /> | <img src="assets/ui-design/preview/14-scan-hasil-estimasi.png" width="185" alt="Desain Hasil Estimasi Gizi" /> |
| *Ringkasan harian, tren 7 hari, pintasan scan &amp; label* | *Deteksi otomatis makanan vs tabel gizi di perangkat* | *Pilihan porsi, cara olah, dan dikte suara opsional* | *Gauge energi, dot-matrix makro, sumber TKPI, &amp; simpan* |

| Label Gizi OCR (Layar 15) | Asisten Gizi AI (Layar 11) | Riwayat Jurnal (Layar 16) | Profil Saya (Layar 17) |
| :---: | :---: | :---: | :---: |
| <img src="assets/ui-design/preview/15-scan-label-gizi.png" width="185" alt="Desain Label Gizi OCR" /> | <img src="assets/ui-design/preview/11-asisten.png" width="185" alt="Desain Asisten Gizi AI" /> | <img src="assets/ui-design/preview/16-riwayat.png" width="185" alt="Desain Riwayat Jurnal" /> | <img src="assets/ui-design/preview/17-profil.png" width="185" alt="Desain Profil Pengguna" /> |
| *Koreksi per baris/massal dan ringkasan 1 kemasan* | *Mode konsultasi atau bandingkan makanan + sumber* | *Linimasa konsumsi, zoom foto lokal, &amp; Tanya AI* | *Alergi, preferensi, kelola data, &amp; hapus akun* |

Daftar lengkap layar `00` sampai `17` (termasuk Splash, Getting Started, Daftar, OTP 6 Digit, Login, Syarat &amp; Privasi, dan 3 tahap Onboarding) dapat ditinjau di [indeks desain UI/UX](assets/ui-design/README.md).

---

## Arsitektur dan Batasan Teknis

Bagian ini memisahkan **apa yang sudah ada di repositori hari ini** dari **arsitektur yang telah disepakati untuk diimplementasikan** agar tidak ada klaim berlebih.

### A. Yang Sudah Terpasang Saat Ini (Fase Persiapan / Bootstrap)

| Komponen | Lokasi | Kondisi aktual saat ini |
| --- | --- | --- |
| Aplikasi Flutter | `app/` | Package `seporsee` (`id.seporsee.app` Android &amp; Web SPA) dengan `flutter_riverpod` (`^3.5.0`), `go_router` (`^18.1.5`), lokalisasi `id`, font `Plus Jakarta Sans`, palet Warm Lime-Mint, layar fondasi [HomePlaceholderScreen](app/lib/features/home/presentation/screens/home_placeholder_screen.dart), dan kerangka 6 modul fitur (`auth`, `onboarding`, `scan`, `assistant`, `history`, `profile`). |
| Marker Backend API | `api/` | Workspace TypeScript strict (`@seporsee/api`) dengan `node:http` minimal untuk `GET /` dan `GET /health` (`Asia/Jakarta`) serta 2 unit test di [health.test.ts](api/tests/health.test.ts). Fastify, driver PostgreSQL, dan Swagger belum dipasang. |
| Spesifikasi OpenSpec | `openspec/changes/plan-android-backend-prototype/` | Proposal, peta desain layar `00` sampai `17`, **5 spesifikasi kapabilitas (44 skenario penerimaan)**, dan **30 task implementasi terbuka** (`1.1` sampai `5.3`). |
| Perangkat Kerja Agen | `.agents/` &amp; `AGENTS.md` | **81 bundle skill ter-pin** (diverifikasi via `verify-skills.py`), 13 paket plugin lokal, serta skill khusus [seporsee-backend](.agents/skills/seporsee-backend/SKILL.md). |

### B. Arsitektur Target yang Telah Disepakati ([ADR 0001](docs/decisions/0001-backend-stack.md) &amp; [OpenSpec Design](openspec/changes/plan-android-backend-prototype/design.md))

```text
+-------------------------------------------------------------------+
|  Android Client (Flutter · id.seporsee.app)                       |
|  - Google Credential Manager (native account picker)              |
|  - Google ML Kit on-device (food gate & Latin OCR)                |
|  - Kompresi foto, hapus EXIF lokasi, simpan salinan privat lokal  |
+---------------------------------+---------------------------------+
                                  | HTTPS (JSON + Multipart + Bearer)
                                  v
+-------------------------------------------------------------------+
|  Backend API (TypeScript strict · Fastify · OpenAPI / Swagger)    |
|  - Modul: auth, profiles, food-catalog, food-recognition,         |
|           journal, media, assistant, knowledge                    |
|  - Validasi schema JSON, otorisasi kepemilikan, audit redaksi log |
+--------+------------------------+------------------------+--------+
         |                        |                        |
         v                        v                        v
+-----------------+    +--------------------+    +------------------+
|  PostgreSQL     |    |  Private S3 Bucket |    |  Eksternal API   |
|  (Lokal /       |    |  - Lokal: SeaweedFS|    |  - DeepSeek Flash|
|   Supabase)     |    |  - Prod: CF R2     |    |  - Mailpit (dev) |
|  Data akun,     |    |  Retensi foto 10   |    |  - Resend HTTPS  |
|  jurnal, katalog|    |  hari + job hapus  |    |  - Google OIDC   |
+-----------------+    +--------------------+    +------------------+
```

### C. Ketentuan Keamanan, Privasi, dan Efisiensi

Google ID token diverifikasi di backend (signature, issuer, audience, expiry, dan nonce anti-replay) sebelum server menerbitkan sesi seporsee. Pendaftaran email memakai hash Argon2id, kebijakan minimal **15 karakter** (mendukung *passphrase* &ge; 64 karakter), serta OTP 6 digit sekali pakai dengan masa berlaku 10 menit, jeda kirim ulang 60 detik, dan batas 5 percobaan gagal.

Pada asumsi perencanaan **100 entri tersimpan/hari** dengan siklus aktif 10 hari dan ukuran 300 KB (foto + thumbnail), kebutuhan penyimpanan media aktif di server berada di kisaran **~300 MB** sebelum draf sementara, PDF sumber, dan jeda pembersihan ([deployment.md](docs/engineering/backend/deployment.md)).

Mulai slice Fastify pertama, setiap operasi API wajib memiliki `operationId`, skema request dan response JSON, dokumentasi Swagger (`/docs` dan `/docs/json`, dinonaktifkan atau dibatasi untuk operator di produksi), tes `fastify.inject()`, integrasi lokal (PostgreSQL + SeaweedFS + Mailpit), uji keamanan defensif, dan catatan uji manual ([api-testing.md](docs/engineering/backend/api-testing.md)). Portal edukasi web, CMS pengelolaan, katalog barcode penuh, dan Voice Mode real-time dengan TTS penuh dicatat terpisah sebagai tahap lanjutan agar implementasi prototipe Android `00` sampai `17` tetap terarah ([handoff.md](docs/engineering/backend/handoff.md)).

---

## Status Proyek dan Peta Jalan

| Tahap | Cakupan utama | Status saat ini | Rujukan |
| --- | --- | --- | --- |
| **0. Fondasi &amp; Spesifikasi** | PRD v1.1, ADR 0001, 18 desain layar SVG/PNG, OpenSpec (44 skenario), bootstrap `app/` &amp; `api/`, 81 skill terverifikasi | **Selesai** | [Handoff](docs/engineering/backend/handoff.md) |
| **1. Fondasi API &amp; Akun** | Fastify factory, PostgreSQL + migrasi, Swagger/OpenAPI, dokumen legal berversi, Email/OTP, Google sign-in, reset sandi, onboarding, Docker lokal (SeaweedFS + Mailpit), CI | **Belum dikerjakan** (Task `1.1`–`1.8`) | [Tasks §1](openspec/changes/plan-android-backend-prototype/tasks.md#1-foundation-and-accounts) |
| **2. Scan Makanan &amp; Label OCR** | Katalog &amp; fixture uji, gerbang kamera/ML Kit, kompresi/hapus EXIF, DeepSeek vision, kalkulasi porsi deterministik, dikte opsional, parser OCR tabel gizi | **Belum dikerjakan** (Task `2.1`–`2.8`) | [Tasks §2](openspec/changes/plan-android-backend-prototype/tasks.md#2-meal-and-label-scanning) |
| **3. Jurnal, Media &amp; Beranda** | Simpan eksplisit &amp; idempoten, sinkronisasi offline, retensi &amp; cleanup 10 hari, timeline Riwayat, edit/urungkan/hapus permanen, Beranda `Asia/Jakarta`, hapus akun | **Belum dikerjakan** (Task `3.1`–`3.6`) | [Tasks §3](openspec/changes/plan-android-backend-prototype/tasks.md#3-journal-media-and-home) |
| **4. Pengetahuan &amp; Asisten AI** | Intake/review/publish PDF internal, retrieval &amp; read tools terotorisasi, mode konsultasi &amp; perbandingan, personalisasi berbasis bukti, benchmark Flash/Pro | **Belum dikerjakan** (Task `4.1`–`4.5`) | [Tasks §4](openspec/changes/plan-android-backend-prototype/tasks.md#4-knowledge-and-assistant) |
| **5. Verifikasi Lintas Alur &amp; Staging** | Rekonsiliasi OpenAPI + uji manual per operasi, uji end-to-end Android, verifikasi staging (Supabase, R2, Resend, Google APK release, `api.rafitesting.cloud`) | **Belum dikerjakan** (Task `5.1`–`5.3`) | [Tasks §5](openspec/changes/plan-android-backend-prototype/tasks.md#5-cross-flow-verification) |

---

## Memulai di Lingkungan Lokal

### Struktur Monorepo

```text
seporsee/
├── AGENTS.md                 # Aturan kerja bersama agen & alur startup wajib
├── app/                      # Aplikasi Flutter (Android id.seporsee.app & Web)
├── api/                      # Backend TypeScript dalam pnpm workspace
├── assets/
│   ├── brand/                # Logo, ikon, wordmark, dan palet Matcha Emerald
│   ├── illustrations/        # Ilustrasi & foto pangan sintetis (non-produksi)
│   └── ui-design/            # 18 master layar SVG (00-17), preview PNG, & font OFL
├── docs/
│   ├── decisions/            # Architecture Decision Records (ADR 0001)
│   ├── engineering/          # Standar kode, Git tim, keamanan, & runbook backend
│   └── product/              # PRD v1.1 dan kebijakan bahasa/lokal
├── openspec/                 # Spesifikasi perilaku (44 skenario) & 30 task implementasi
└── .agents/                  # 81 skill bundle ter-pin, plugin lokal, & script verifikasi
```

### Prasyarat Terverifikasi

Lingkungan yang tercatat pada [audit bootstrap](docs/engineering/bootstrap-audit.md): Node.js `>= 22.0.0` (terverifikasi pada v26.13.0), `pnpm` `12.16.1`, Python `3.9+`, Flutter SDK `3.47.9` / Dart `3.13.7`, Git, dan OpenSpec CLI (`1.16.1`). Di Windows, gunakan `openspec.cmd` atau `pnpm.cmd` jika PowerShell memblokir launcher `.ps1`.

### 1. Verifikasi Workspace dan Tooling Agen (Dari Root)

```bash
git status --short --branch
python -B .agents/verify-skills.py --bootstrap
openspec --version
openspec list --json
```

### 2. Menjalankan dan Memverifikasi Fondasi Backend (`api/`)

```bash
# Dari root monorepo (menggunakan pnpm secara eksklusif)
pnpm install --frozen-lockfile
pnpm api:typecheck
pnpm api:build
pnpm api:test
pnpm api:dev
```

Salin `.env.example` menjadi `.env` jika ingin menimpa konfigurasi bawaan (`PORT=3000`, `HOST=127.0.0.1`, `APP_TIMEZONE=Asia/Jakarta`). Jangan pernah memasukkan kredensial atau token asli ke Git.

### 3. Menjalankan dan Memverifikasi Fondasi Flutter (`app/`)

```bash
cd app
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
flutter build web
```

Untuk menjalankan pada emulator Android dengan alamat server lokal host:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

### Indeks Dokumentasi Lengkap

| Kebutuhan | Dokumen |
| --- | --- |
| Peta dokumentasi dan entry point modul | [docs/README.md](docs/README.md) |
| Spesifikasi produk lengkap &amp; batasan klaim | [PRD seporsee v1.1](docs/product/seporsee-prd-v1.1.md) · [Kebijakan Bahasa &amp; Lokal](docs/product/language-and-locale-policy.md) |
| Handoff implementasi backend &amp; keputusan terakhir | [Handoff](docs/engineering/backend/handoff.md) · [Indeks Backend](docs/engineering/backend/README.md) · [ADR 0001](docs/decisions/0001-backend-stack.md) |
| Arsitektur, auth, storage, deployment, &amp; pengujian API | [Architecture](docs/engineering/backend/architecture.md) · [Auth](docs/engineering/backend/auth.md) · [Storage](docs/engineering/backend/storage.md) · [Deployment](docs/engineering/backend/deployment.md) · [API Testing](docs/engineering/backend/api-testing.md) · [Quality](docs/engineering/backend/quality.md) |
| Kontrak OpenSpec Android &amp; Backend | [Proposal](openspec/changes/plan-android-backend-prototype/proposal.md) · [Design &amp; Screen Map](openspec/changes/plan-android-backend-prototype/design.md) · [Tasks](openspec/changes/plan-android-backend-prototype/tasks.md) |
| Alur kerja tim Git, standar kode, keamanan, &amp; agen | [AGENTS.md](AGENTS.md) · [Team Git](docs/engineering/team-git.md) · [Standards](docs/engineering/implementation-standards.md) · [Security Baseline](docs/engineering/security-baseline.md) · [Skill Inventory](docs/engineering/skill-inventory.md) |

---

## Sumber Data dan Referensi

Seluruh angka masalah, aturan nutrisi, regulasi hukum, dan rujukan teknis pada repositori ini mengacu pada sumber berikut.

### A. Riset Empiris Kesehatan dan Literasi Pangan Indonesia

| Sumber | Lingkup dan temuan yang dikutip | Tautan resmi |
| --- | --- | --- |
| Kemenkes RI / BKPK (2023), *Survei Kesehatan Indonesia (SKI) 2023* | Konsumsi makanan/minuman tinggi gula &ge; 1x/hari (47,5%, usia &ge; 3 tahun); obesitas dewasa naik dari 21,8% (Riskesdas 2018) menjadi 23,4%, *overweight* 14,3% | [Fact Sheet SKI 2023](https://www.badankebijakan.kemkes.go.id/fact-sheet-survei-kesehatan-indonesia-ski-2023/) · [SKI Dalam Angka](http://www.badankebijakan.kemkes.go.id/repositori/id/eprint/5539) · [Laporan Tematik](http://www.badankebijakan.kemkes.go.id/repositori/id/eprint/5537) |
| Mauludyani, A. V. R., Nasution, Z., Aries, M., Rimbawan, &amp; Egayanti, Y. (2021), *Jurnal Gizi dan Pangan*, 16(1), 47-56 | Survei 400 orang dewasa Indonesia: ~70% membaca label kemasan secara umum, hanya 37,5% memperhatikan tabel ING sebelum membeli; rata-rata skor pengetahuan 7,7/14 (~55%) | [doi.org/10.25182/jgp.2021.16.1.47-56](https://doi.org/10.25182/jgp.2021.16.1.47-56) |
| Nasution, Z., Rimbawan, Fajriaty, D., Nasir, S. Q., Sutrisna, A., Sari, E. K., &amp; Susanti, E. (2024), *Journal of Consumer Sciences*, 9(3), 451-475 | 92,5% produsen makanan siap santap dalam studi tidak memiliki info kandungan GGL; penyesuaian GGL umumnya merespons permintaan konsumen (2%-11%) | [doi.org/10.29244/jcs.9.3.451-475](https://doi.org/10.29244/jcs.9.3.451-475) |
| Colozza, D. dkk. (2026), *BMJ Public Health*, 4(1), e004319 | Studi eksperimental 4.039 responden (16-78 tahun) di Indonesia tentang efektivitas format label gizi ringkas di bagian depan kemasan | [doi.org/10.1136/bmjph-2025-004319](https://doi.org/10.1136/bmjph-2025-004319) |

### B. Basis Data Komposisi Pangan dan Pedoman Gizi

| Sumber | Kegunaan di seporsee | Tautan resmi |
| --- | --- | --- |
| Kemenkes RI (2020), *Tabel Komposisi Pangan Indonesia (TKPI)* | Acuan utama komposisi zat gizi pangan lokal Indonesia | [repository.kemkes.go.id/book/668](https://repository.kemkes.go.id/book/668) |
| Kemenkes RI, *Isi Piringku* | Referensi edukasi proporsi piring makan gizi seimbang | [ayosehat.kemkes.go.id](https://ayosehat.kemkes.go.id/isi-piringku-kebutuhan-gizi-harian-seimbang) |
| Kemenkes RI, *Permenkes Nomor 41 Tahun 2014 tentang Pedoman Gizi Seimbang* | Landasan prinsip gizi seimbang dan batasan harian GGL (50 g gula, 2.000 mg natrium, 67 g lemak) | [peraturan.bpk.go.id (PDF)](https://peraturan.bpk.go.id/Download/109856/Permenkes%20Nomor%2041%20Tahun%202014.pdf) |
| USDA, *FoodData Central* | Pelengkap data komposisi pangan internasional bila entri lokal belum tersedia | [fdc.nal.usda.gov/data-documentation](https://fdc.nal.usda.gov/data-documentation/) |
| World Health Organization (WHO), *Healthy Diet* | Rujukan edukasi pola makan sehat yang disesuaikan dengan pedoman nasional | [who.int/news-room/fact-sheets/detail/healthy-diet](https://www.who.int/news-room/fact-sheets/detail/healthy-diet) |

### C. Regulasi Pangan dan Pelindungan Data Republik Indonesia

| Regulasi | Cakupan acuan | Tautan resmi |
| --- | --- | --- |
| Undang-Undang Nomor 18 Tahun 2012 tentang Pangan | Kerangka hukum pangan nasional | [peraturan.bpk.go.id/Details/39100](https://peraturan.bpk.go.id/Details/39100/uu-no-18-tahun-2012) |
| Peraturan Pemerintah Nomor 86 Tahun 2019 &amp; PP Nomor 1 Tahun 2026 | Ketentuan keamanan pangan dan perubahannya | [PP 86/2019](https://peraturan.bpk.go.id/Details/129230/pp-no-86-tahun-2019) · [PP 1/2026](https://peraturan.bpk.go.id/Details/348700/pp-no-1-tahun-2026) |
| Peraturan BPOM Nomor 10 Tahun 2026 tentang Informasi Nilai Gizi pada Label Pangan Olahan | Standar pembacaan, satuan, dan penjelasan label pangan kemasan | [peraturan.bpk.go.id/Details/357840](https://peraturan.bpk.go.id/Details/357840/peraturan-bpom-no-10-tahun-2026-informasi-nilai-gizi-pada-label-pangan-olahan) |
| Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi | Dasar tata kelola persetujuan, data profil/alergi, retensi, dan penghapusan akun | [peraturan.bpk.go.id/Details/229798](https://peraturan.bpk.go.id/Details/229798/uu-no-27-tahun-2022) |

### D. Dokumentasi Teknologi dan Keamanan Acuan

| Domain | Referensi resmi |
| --- | --- |
| On-device AI dan Android | [Google ML Kit Object Detection](https://developers.google.com/ml-kit/vision/object-detection) · [ML Kit Text Recognition v2 Android](https://developers.google.com/ml-kit/vision/text-recognition/v2/android) · [Android Credential Manager](https://developer.android.com/identity/sign-in/credential-manager-siwg-implementation) · [Android App-Specific Storage](https://developer.android.com/training/data-storage/app-specific) |
| LLM dan Vision API | [DeepSeek Vision](https://api-docs.deepseek.com/guides/vision/) · [Tool Calls &amp; Search](https://api-docs.deepseek.com/guides/tool_calls/) · [Context Cache](https://api-docs.deepseek.com/guides/kv_cache/) · [ASR](https://api-docs.deepseek.com/guides/asr/) · [Terms of Service](https://cdn.deepseek.com/policies/en-US/deepseek-open-platform-terms-of-service.html) |
| Backend, Storage, dan Keamanan | [Fastify Documentation](https://fastify.dev/docs/latest/) · [PostgreSQL Documentation](https://www.postgresql.org/docs/current/) · [Cloudflare R2 S3 API](https://developers.cloudflare.com/r2/api/s3/api/) · [Resend Domains](https://resend.com/docs/dashboard/domains/introduction) · [OWASP ASVS](https://cheatsheetseries.owasp.org/IndexASVS) |

---

## Tim dan Tata Kelola Repositori

Alur kerja kolaborasi mengikuti [panduan Git tim](docs/engineering/team-git.md): Rafi bekerja pada branch `rafi` sekaligus bertindak sebagai maintainer dan reviewer utama lewat [CODEOWNERS](.github/CODEOWNERS), Melia pada branch `melia`, dan Hasan pada branch `hasan`. Kontributor mengajukan perubahan melalui pull request ke `development`, dan maintainer mempromosikan `development` ke `main`.

Untuk berpartisipasi, pelajari [panduan kontribusi](.github/CONTRIBUTING.md), [kode etik](.github/CODE_OF_CONDUCT.md), dan [panduan dukungan](.github/SUPPORT.md). Temuan keamanan wajib dilaporkan melalui jalur privat sesuai [kebijakan keamanan](.github/SECURITY.md).

Repositori ini belum menyertakan berkas `LICENSE` di direktori root. Lisensi aset dan paket pihak ketiga mengikuti berkas masing-masing, termasuk font **Plus Jakarta Sans** di bawah **SIL Open Font License 1.1** ([app/assets/fonts/OFL.txt](app/assets/fonts/OFL.txt), [assets/ui-design/fonts/OFL.txt](assets/ui-design/fonts/OFL.txt)) serta lisensi setiap bundel skill di `.agents/`.
