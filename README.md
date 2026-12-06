<p align="center">
  <img src="assets/brand/png/seporsee-app-icon-freshmint.png" alt="Ikon aplikasi seporsee berlatar Fresh Mint" width="136" />
</p>

<h1 align="center">seporsee</h1>

<p align="center">
  <strong>Seporsee: Estimasi Kandungan Gizi Makanan Berbasis Pemindai Cerdas dan Asisten AI Berlandaskan Pedoman Terkurasi Terintegrasi Mobile</strong><br />
  <em>"Kenali makananmu, pahami gizimu."</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Android%20%28Utama%29%20%C2%B7%20Web%20%28Pendukung%29-1E624B?style=for-the-badge" alt="Platform Android dan Web" />
  <img src="https://img.shields.io/badge/Flutter-Dart%203.13+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter dan Dart" />
  <img src="https://img.shields.io/badge/TypeScript-Fastify%20%C2%B7%20PostgreSQL-2F9B76?style=for-the-badge&logo=typescript&logoColor=white" alt="TypeScript Fastify PostgreSQL" />
  <img src="https://img.shields.io/badge/Vision-Google%20ML%20Kit%20%C2%B7%20DeepSeek-24543D?style=for-the-badge" alt="Google ML Kit dan DeepSeek" />
</p>

<p align="center">
  <a href="#tentang-seporsee">Tentang</a> &bull;
  <a href="#masalah-yang-dipecahkan">Masalah &amp; Data</a> &bull;
  <a href="#solusi-dan-fitur-aplikasi">Solusi &amp; Fitur</a> &bull;
  <a href="#cara-kerja-aplikasi">Cara Kerja</a> &bull;
  <a href="#antarmuka-aplikasi">Antarmuka</a> &bull;
  <a href="#arsitektur-dan-teknologi">Arsitektur</a> &bull;
  <a href="#memulai-di-lingkungan-lokal">Mulai Lokal</a> &bull;
  <a href="#sumber-data-dan-referensi">Sumber Data</a>
</p>

---

## Tentang seporsee

**seporsee** adalah aplikasi Android berbahasa Indonesia (`id-ID`, `Asia/Jakarta`) untuk mengenali makanan melalui kamera, memeriksa perkiraan kandungan gizinya dari basis data pangan terstruktur, dan berdiskusi dengan Asisten AI yang merujuk pada pedoman gizi resmi.

Aplikasi ini menggabungkan tiga pengalaman dalam satu alur terpadu:

1. **Food Recognition:** Pengguna memotret hidangan siap santap atau tabel nilai gizi kemasan, lalu mengonfirmasi kandidat makanan, komponen, cara pengolahan, dan porsi.
2. **Nutrition Intelligence:** Sistem menghitung perkiraan energi, karbohidrat, protein, lemak, serat, dan natrium secara deterministik berdasarkan data komposisi pangan seperti **TKPI 2020** dan **USDA FoodData Central** atau hasil pembacaan label yang sudah dikoreksi pengguna.
3. **Personalized Nutrition Learning:** Satu ruang percakapan Asisten AI membantu pengguna memahami fungsi zat gizi, membandingkan dua makanan dalam satuan setara, menyusun pilihan menu, dan memahami label pangan sesuai alergi serta preferensi pribadi.

| Ruang lingkup seporsee | Batasan penggunaan |
| --- | --- |
| Membantu mengenali kandidat makanan dan membaca teks label kemasan | Bukan alat diagnosis penyakit atau penentu terapi medis |
| Menghitung estimasi gizi dari basis data terstruktur sesuai konfirmasi porsi | Bukan pengganti dokter, ahli gizi, atau uji laboratorium |
| Menyajikan penjelasan zat gizi dan perbandingan makanan dengan sumber rujukan | Tidak menjamin makanan bebas alergen tersembunyi atau kontaminasi silang hanya dari foto |
| Menyimpan catatan konsumsi secara sukarela ke Riwayat Jurnal | Tidak menebak takaran minyak, gula, atau garam tersembunyi tanpa konfirmasi pengguna |

---

## Masalah yang Dipecahkan

Di Indonesia, akses informasi gizi harian menghadapi tiga hambatan nyata yang didukung oleh data survei nasional dan studi akademik.

### 1. Konsumsi Gula Berisiko dan Kenaikan Obesitas

Menurut **Survei Kesehatan Indonesia (SKI) 2023** dari Badan Kebijakan Pembangunan Kesehatan (BKPK) Kementerian Kesehatan RI:

- **47,5%** penduduk berusia &ge; 3 tahun mengonsumsi makanan atau minuman tinggi gula &ge; 1 kali setiap hari.
- Prevalensi obesitas penduduk dewasa (&ge; 18 tahun, IMT &gt; 27) meningkat dari **21,8%** pada Riskesdas 2018 menjadi **23,4%** pada SKI 2023, disertai prevalensi berat badan lebih (*overweight*) sebesar **14,3%**.
- **Permenkes Nomor 41 Tahun 2014** menetapkan batas anjuran harian Gula, Garam, dan Lemak (GGL) paling banyak **50 g gula**, **2.000 mg natrium (5 g garam)**, dan **67 g lemak** per orang per hari untuk menekan risiko penyakit tidak menular.

### 2. Label Kemasan Dibaca Sekilas, Bukan Tabel Gizinya

Penelitian **Mauludyani dkk. (2021)** di *Jurnal Gizi dan Pangan* (IPB University) terhadap 400 orang dewasa Indonesia menunjukkan bahwa hampir **70%** responden melihat label kemasan secara umum (seperti kedaluwarsa atau penanda halal), tetapi hanya **37,5%** yang memperhatikan tabel **Informasi Nilai Gizi (ING)** sebelum membeli. Skor rata-rata pengetahuan objektif cara membaca label gizi hanya **7,7 dari 14** (~**55%**), menandakan angka takaran saji, miligram, dan % AKG masih sulit diterjemahkan ke keputusan makan sehari-hari.

### 3. Makanan Siap Santap Tanpa Informasi Gizi

Mayoritas konsumsi harian masyarakat Indonesia berasal dari hidangan piring dan pangan siap santap yang tidak memiliki barcode atau label kemasan standar. Studi **Nasution dkk. (2024)** di *Journal of Consumer Sciences* (IPB University) menemukan **92,5%** produsen makanan siap santap dalam studi tersebut tidak menyediakan informasi kandungan gula, garam, dan lemak, sementara penyesuaian GGL umumnya hanya dilakukan saat diminta konsumen (2%-11%). Di sisi penyajian informasi, studi eksperimental **Colozza dkk. (2026)** di *BMJ Public Health* terhadap **4.039 partisipan** usia 16-78 tahun di Indonesia menunjukkan bahwa format informasi gizi yang ringkas dan komparatif membantu responden memilih pangan yang lebih sehat dibanding hanya mengandalkan tabel standar.

seporsee menjawab celah tersebut dengan menggabungkan pemindaian hidangan lokal berbasis **TKPI 2020**, pembacaan OCR tabel nilai gizi kemasan, konfirmasi porsi yang cepat, dan penjelasan Asisten AI yang dapat ditelusuri sumbernya.

---

## Solusi dan Fitur Aplikasi

Aplikasi dirancang dengan lima menu utama pada navigasi bawah: **Beranda**, **Asisten**, **Scan** (tombol tengah utama), **Riwayat**, dan **Profil**.

### Pemindai Makanan dan Label Gizi Dua Mode

Mode **Food Scanner** menangani hidangan piring atau makanan siap santap (seperti nasi, lauk, tumis sayur, sambal), sedangkan mode **Label Gizi** membaca tabel Informasi Nilai Gizi pada produk kemasan. Foto dapat diambil langsung dari kamera atau dipilih dari galeri. Pada layar detail sebelum analisis, pengguna dapat mengatur ukuran porsi (Kecil, Sedang, Besar, atau Gram), memilih cara pengolahan, dan menambahkan deskripsi lewat ketikan maupun dikte mikrofon opsional.

### Gerbang On-Device Google ML Kit

Sebelum mengirim foto ke server, Google ML Kit memeriksa kelayakan objek makanan langsung di perangkat Android. Foto non-makanan atau gambar yang terlalu buram ditahan secara lokal dengan panduan foto ulang. Untuk kemasan, OCR Latin lokal membaca struktur tabel gizi beserta satuan (`kkal`, `g`, `mg`, `ml`) sebelum gambar diproses lebih lanjut, sehingga kuota server dan panggilan AI hanya berjalan untuk gambar yang layak.

### Konfirmasi Pengguna dan Perhitungan Berbasis Sumber

Model visi AI hanya mengusulkan kandidat nama makanan dan komponen yang terlihat. Angka kandungan gizi dihitung secara deterministik di backend dari basis data **TKPI 2020**, **USDA FoodData Central**, atau angka label kemasan yang sudah dikonfirmasi/dikoreksi pengguna. Mengubah ukuran porsi pada halaman hasil langsung menghitung ulang nutrisi dari basis yang sama tanpa memanggil model visi lagi, serta menandai ketidakpastian atau rentang nilai apabila data bahan tidak lengkap.

### Satu Ruang Asisten Gizi AI Terpadu

Seluruh interaksi edukasi dipusatkan dalam satu ruang chat **Asisten** dengan dua mode input: **Konsultasi tanya biasa** dan **Bandingkan makanan**. Pengguna dapat mengirim teks, memotret makanan atau label, melanjutkan diskusi langsung dari hasil scan melalui tombol **Tanya AI tentang makanan ini**, membandingkan dua makanan dalam porsi setara (misalnya tempe goreng vs tempe rebus per 100 g), dan meninjau sumber pedoman yang dipakai pada setiap jawaban yang ada.

### Riwayat Jurnal Sukarela dan Retensi Foto 10 Hari

Memindai makanan atau bertanya ke Asisten tidak otomatis menambah catatan konsumsi harian. Catatan hanya disimpan ke **Riwayat Jurnal** dan masuk ke ringkasan **Beranda** (energi/makro hari ini dan tren 7 hari `Asia/Jakarta`) ketika pengguna menekan tombol **+ Tambahkan ke Jurnal**. Salinan foto dan hasil disimpan secara privat di perangkat; foto serta thumbnail yang disinkronkan ke server otomatis kedaluwarsa **10 hari** setelah aksi simpan dan dibersihkan secara terjadwal sementara data gizinya tetap tersimpan.

### Personalisasi Bertahap dan Peringatan Alergi

Onboarding terdiri dari 3 langkah ringkas: pilihan fokus tujuan, penandaan alergi makanan (chip alergen umum, tambah bahan sendiri, atau pilihan eksklusif **Tidak ada**), dan preferensi gaya penjelasan AI (*Ringkas & mudah dipahami* vs *Detail & lengkap*). Pengguna dapat melewati bagian opsional dan mengubahnya kapan saja di menu **Profil**, termasuk kendali penghapusan foto maupun akun sesuai ketentuan pelindungan data pribadi.

---

## Cara Kerja Aplikasi

```text
Kamera / Galeri / Kamera Asisten
  ├── Cek lokal di perangkat (ML Kit gate & OCR)
  │     ├── Hidangan terdeteksi ──► Atur porsi, cara olah & dikte opsional ──► Analisis dengan AI (DeepSeek)
  │     │                                                                        └── Konfirmasi/koreksi ──► Kalkulasi deterministik
  │     ├── Tabel nilai gizi terbaca ──► OCR Latin & parser tabel ──► Koreksi baris/massal ──► Ringkasan sajian & kemasan
  │     └── Bukan makanan / buram ──► Panduan foto ulang (tidak dikirim ke server)
  └── Hasil analisis ──► Tanya AI tentang makanan ini   atau   + Tambahkan ke Jurnal
```

| Tahap | Peran perangkat (Flutter + ML Kit) | Peran backend (API + Basis Data) |
| --- | --- | --- |
| 1. Pengambilan gambar | Menjalankan preview kamera, galeri, deteksi objek makanan, atau ekstraksi teks label OCR secara lokal. | Belum dipanggil hingga foto lolos gerbang perangkat dan pengguna meminta analisis. |
| 2. Identifikasi | Mengompres foto layak, menghapus metadata lokasi EXIF, dan mengirim detail porsi/olahan atau hasil OCR. | Mengirim foto makanan terkompres ke DeepSeek Vision untuk kandidat hidangan atau memvalidasi struktur tabel label. |
| 3. Estimasi gizi | Menampilkan kandidat makanan, opsi ganti komponen/olahan/porsi, atau form koreksi tabel OCR. | Mencocokkan makanan terkonfirmasi ke TKPI 2020/USDA dan menghitung nilai gizi + rentang secara deterministik. |
| 4. Edukasi & simpan | Menampilkan hasil, grafik makro, riwayat timeline lokal, dan ruang chat Asisten. | Menyediakan RAG sumber terkurasi, menyimpan entri jurnal idempoten, dan membersihkan media server lewat batas 10 hari. |

---

## Antarmuka Aplikasi

Seluruh **18 layar desain Android (`00` sampai `17`)** tersedia sebagai master SVG terstruktur dan render PNG beresolusi tinggi dengan data contoh sintetis di [assets/ui-design/](assets/ui-design/README.md).

| Beranda (Layar 10) | Scan Kamera (Layar 12) | Detail Makanan (Layar 13) | Hasil Estimasi (Layar 14) |
| :---: | :---: | :---: | :---: |
| <img src="assets/ui-design/preview/10-beranda.png" width="185" alt="Tampilan Beranda seporsee" /> | <img src="assets/ui-design/preview/12-scan-kamera.png" width="185" alt="Tampilan Scan Kamera seporsee" /> | <img src="assets/ui-design/preview/13-scan-konfirmasi-porsi.png" width="185" alt="Tampilan Detail Makanan dan Porsi" /> | <img src="assets/ui-design/preview/14-scan-hasil-estimasi.png" width="185" alt="Tampilan Hasil Estimasi Gizi" /> |
| *Ringkasan gizi harian, tren 7 hari, pintasan scan &amp; label* | *Deteksi otomatis hidangan vs label gizi di kamera* | *Pilihan porsi, cara olah, dan dikte deskripsi opsional* | *Gauge energi, dot-matrix makro, sumber TKPI, &amp; simpan* |

| Label Gizi OCR (Layar 15) | Asisten Gizi AI (Layar 11) | Riwayat Jurnal (Layar 16) | Profil Saya (Layar 17) |
| :---: | :---: | :---: | :---: |
| <img src="assets/ui-design/preview/15-scan-label-gizi.png" width="185" alt="Tampilan Hasil Label Gizi OCR" /> | <img src="assets/ui-design/preview/11-asisten.png" width="185" alt="Tampilan Asisten Gizi AI" /> | <img src="assets/ui-design/preview/16-riwayat.png" width="185" alt="Tampilan Riwayat Jurnal" /> | <img src="assets/ui-design/preview/17-profil.png" width="185" alt="Tampilan Profil Pengguna" /> |
| *Koreksi per baris/massal &amp; total 1 kemasan* | *Mode konsultasi atau bandingkan makanan + sumber* | *Linimasa konsumsi, perbesar foto lokal, &amp; Tanya AI* | *Kelola alergi, preferensi AI, foto tersimpan, &amp; akun* |

Layar lengkap tahap autentikasi dan onboarding (`01` Splash, `02` Getting Started, `03` Daftar Akun, `04` Verifikasi OTP 6 Digit, `05` Login, `06` Syarat &amp; Privasi, serta `07` sampai `09` Onboarding) tercantum di [indeks desain UI/UX](assets/ui-design/README.md).

---

## Arsitektur dan Teknologi

```text
+-------------------------------------------------------------------+
|  Mobile Client (Flutter · Android id.seporsee.app & Web)          |
|  - Feature-First Clean Architecture (Riverpod + GoRouter)         |
|  - Google Credential Manager (native Android sign-in)             |
|  - Google ML Kit on-device (food gate & Latin OCR)                |
|  - Kompresi foto, hapus EXIF lokasi, & cache privat perangkat     |
+---------------------------------+---------------------------------+
                                  | HTTPS (JSON + Multipart + Bearer)
                                  v
+-------------------------------------------------------------------+
|  Backend Service (TypeScript · Fastify · OpenAPI / Swagger)       |
|  - Modul: auth, profiles, food-catalog, food-recognition,         |
|           journal, media, assistant, knowledge                    |
|  - Validasi schema JSON, otorisasi per akun, & kalkulasi gizi     |
+--------+------------------------+------------------------+--------+
         |                        |                        |
         v                        v                        v
+-----------------+    +--------------------+    +------------------+
|  PostgreSQL     |    |  Private S3 Bucket |    |  Layanan Eksternal|
|  (Lokal /       |    |  - Lokal: SeaweedFS|    |  - DeepSeek Flash|
|   Supabase)     |    |  - Prod: CF R2     |    |  - Mailpit (dev) |
|  Akun, jurnal,  |    |  Retensi foto 10   |    |  - Resend HTTPS  |
|  katalog, & RAG |    |  hari + job hapus  |    |  - Google OIDC   |
+-----------------+    +--------------------+    +------------------+
```

| Lapisan | Teknologi utama | Fungsi di dalam aplikasi |
| --- | --- | --- |
| Aplikasi Klien | Flutter, Dart (`3.13+`), `flutter_riverpod`, `go_router`, `intl` (`id`) | Antarmuka Android `id.seporsee.app` dan Web pendukung dengan palet Warm Lime-Mint dan font Plus Jakarta Sans |
| On-Device Vision | Google ML Kit (Object Detection &amp; Text Recognition v2) | Gerbang kelayakan foto makanan serta pembacaan teks tabel nilai gizi sebelum pengiriman ke server |
| Backend API | Node.js (`>= 22`), TypeScript strict, Fastify, Swagger/OpenAPI | Orkestrasi layanan, validasi payload, autentikasi, kalkulasi nutrisi deterministik, dan penjadwalan retensi media |
| Basis Data &amp; Storage | PostgreSQL, SeaweedFS S3 (lokal), Cloudflare R2 (produksi) | Penyimpanan akun, jurnal, katalog komposisi pangan, sumber RAG berversi, serta bucket privat berbatas waktu 10 hari |
| Autentikasi &amp; Email | Google Credential Manager (ID Token), Argon2id, Mailpit, Resend HTTPS | Login Google native tanpa OTP tambahan, login kata sandi, serta verifikasi OTP email 6 digit dan pemulihan sandi |
| Model AI | DeepSeek API (`deepseek-flash` di backend) | Identifikasi kandidat makanan dari foto layak serta penyusunan penjelasan nutrisi berbasis retrieval dan tool read-only |

### Status Repositori Saat Ini

Repositori ini berada pada tahap **fondasi siap implementasi**: PRD v1.1, desain antarmuka `00` sampai `17`, spesifikasi OpenSpec (`5` kapabilitas / `44` skenario dan `30` task pada [tasks.md](openspec/changes/plan-android-backend-prototype/tasks.md)), kerangka aplikasi Flutter (`app/`), serta penanda HTTP backend (`api/` dengan `GET /` dan `GET /health`) sudah tersedia. Implementasi rute Fastify, PostgreSQL, integrasi ML Kit, penyimpanan S3/R2, dan alur penuh Android dijalankan bertahap sesuai checklist OpenSpec.

---

## Memulai di Lingkungan Lokal

### Struktur Proyek

```text
seporsee/
├── app/                      # Aplikasi Flutter (Android id.seporsee.app & Web)
├── api/                      # Backend TypeScript dalam pnpm workspace
├── assets/
│   ├── brand/                # Logo, ikon, wordmark, dan palet Matcha Emerald
│   ├── illustrations/        # Ilustrasi & foto pangan sintetis untuk pengujian
│   └── ui-design/            # 18 master layar SVG (00-17), preview PNG, & font OFL
├── docs/
│   ├── decisions/            # Architecture Decision Records (ADR 0001)
│   ├── engineering/          # Standar kode, kolaborasi Git, keamanan, & runbook backend
│   └── product/              # PRD v1.1 dan kebijakan bahasa/lokal
├── openspec/                 # Spesifikasi fitur (44 skenario) & 30 task implementasi
└── .agents/                  # Skill bundle terverifikasi & aturan kerja agen
```

### 1. Cek Workspace dan Tooling

Pastikan Node.js (`>= 22`), `pnpm` (`12.x`), Python (`3.9+`), Flutter SDK (`3.47+`), Git, dan OpenSpec CLI terpasang. Di Windows, gunakan `openspec.cmd` atau `pnpm.cmd` jika PowerShell membatasi skrip `.ps1`.

```bash
git status --short --branch
python -B .agents/verify-skills.py --bootstrap
openspec --version
openspec list --json
```

### 2. Menjalankan dan Menguji Backend (`api/`)

Gunakan `pnpm` dari root monorepo:

```bash
pnpm install --frozen-lockfile
pnpm api:typecheck
pnpm api:build
pnpm api:test
pnpm api:dev
```

Salin `.env.example` menjadi `.env` untuk konfigurasi lokal (`PORT=3000`, `HOST=127.0.0.1`, `APP_TIMEZONE=Asia/Jakarta`).

### 3. Menjalankan dan Menguji Aplikasi Flutter (`app/`)

```bash
cd app
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
flutter build web
```

Untuk mengarahkan build emulator Android ke server lokal komputer host:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

### Peta Dokumentasi

| Kebutuhan | Dokumen |
| --- | --- |
| Indeks dokumentasi dan titik masuk modul | [docs/README.md](docs/README.md) |
| Spesifikasi produk lengkap | [PRD seporsee v1.1](docs/product/seporsee-prd-v1.1.md) · [Kebijakan Bahasa &amp; Lokal](docs/product/language-and-locale-policy.md) |
| Keputusan arsitektur &amp; handoff backend | [ADR 0001](docs/decisions/0001-backend-stack.md) · [Backend Handoff](docs/engineering/backend/handoff.md) · [Indeks Backend](docs/engineering/backend/README.md) |
| Kontrak API, auth, media, &amp; deployment | [Architecture](docs/engineering/backend/architecture.md) · [Auth](docs/engineering/backend/auth.md) · [Storage](docs/engineering/backend/storage.md) · [Deployment](docs/engineering/backend/deployment.md) · [API Testing](docs/engineering/backend/api-testing.md) · [Quality](docs/engineering/backend/quality.md) |
| Spesifikasi OpenSpec &amp; daftar task | [Proposal](openspec/changes/plan-android-backend-prototype/proposal.md) · [Design &amp; Screen Map](openspec/changes/plan-android-backend-prototype/design.md) · [Tasks](openspec/changes/plan-android-backend-prototype/tasks.md) |
| Alur Git tim, standar kode, &amp; aturan agen | [AGENTS.md](AGENTS.md) · [Team Git](docs/engineering/team-git.md) · [Implementation Standards](docs/engineering/implementation-standards.md) · [Security Baseline](docs/engineering/security-baseline.md) |

---

## Sumber Data dan Referensi

### A. Riset Empiris Kesehatan dan Literasi Pangan

| Sumber | Ringkasan data yang digunakan | Tautan |
| --- | --- | --- |
| Kemenkes RI / BKPK (2023), *Survei Kesehatan Indonesia (SKI) 2023* | Konsumsi makanan/minuman tinggi gula &ge; 1x/hari (47,5%, usia &ge; 3 tahun); obesitas dewasa naik dari 21,8% (Riskesdas 2018) ke 23,4%, *overweight* 14,3% | [Fact Sheet SKI 2023](https://www.badankebijakan.kemkes.go.id/fact-sheet-survei-kesehatan-indonesia-ski-2023/) · [SKI Dalam Angka](http://www.badankebijakan.kemkes.go.id/repositori/id/eprint/5539) · [Laporan Tematik](http://www.badankebijakan.kemkes.go.id/repositori/id/eprint/5537) |
| Mauludyani, A. V. R., Nasution, Z., Aries, M., Rimbawan, &amp; Egayanti, Y. (2021), *Jurnal Gizi dan Pangan*, 16(1), 47-56 | Survei 400 orang dewasa Indonesia: ~70% membaca label kemasan secara umum, hanya 37,5% memperhatikan tabel ING sebelum membeli; skor pengetahuan 7,7/14 (~55%) | [doi.org/10.25182/jgp.2021.16.1.47-56](https://doi.org/10.25182/jgp.2021.16.1.47-56) |
| Nasution, Z., Rimbawan, Fajriaty, D., Nasir, S. Q., Sutrisna, A., Sari, E. K., &amp; Susanti, E. (2024), *Journal of Consumer Sciences*, 9(3), 451-475 | 92,5% produsen makanan siap santap dalam studi tidak memiliki info kandungan GGL; penyesuaian GGL umumnya dilakukan saat diminta konsumen (2%-11%) | [doi.org/10.29244/jcs.9.3.451-475](https://doi.org/10.29244/jcs.9.3.451-475) |
| Colozza, D. dkk. (2026), *BMJ Public Health*, 4(1), e004319 | Studi eksperimental pada 4.039 responden (16-78 tahun) di Indonesia tentang efektivitas format label gizi ringkas di bagian depan kemasan | [doi.org/10.1136/bmjph-2025-004319](https://doi.org/10.1136/bmjph-2025-004319) |

### B. Pedoman Gizi dan Basis Komposisi Pangan

| Sumber | Kegunaan di seporsee | Tautan |
| --- | --- | --- |
| Kemenkes RI (2020), *Tabel Komposisi Pangan Indonesia (TKPI)* | Acuan utama komposisi zat gizi pangan lokal Indonesia | [repository.kemkes.go.id/book/668](https://repository.kemkes.go.id/book/668) |
| Kemenkes RI, *Isi Piringku* | Referensi edukasi proporsi piring makan gizi seimbang | [ayosehat.kemkes.go.id](https://ayosehat.kemkes.go.id/isi-piringku-kebutuhan-gizi-harian-seimbang) |
| Kemenkes RI, *Permenkes Nomor 41 Tahun 2014 tentang Pedoman Gizi Seimbang* | Acuan prinsip gizi seimbang dan batasan harian GGL (50 g gula, 2.000 mg natrium, 67 g lemak) | [peraturan.bpk.go.id (PDF)](https://peraturan.bpk.go.id/Download/109856/Permenkes%20Nomor%2041%20Tahun%202014.pdf) |
| USDA, *FoodData Central* | Pelengkap data komposisi pangan internasional bila entri lokal belum tersedia | [fdc.nal.usda.gov/data-documentation](https://fdc.nal.usda.gov/data-documentation/) |
| World Health Organization (WHO), *Healthy Diet* | Rujukan edukasi pola makan sehat yang disesuaikan dengan pedoman nasional | [who.int/news-room/fact-sheets/detail/healthy-diet](https://www.who.int/news-room/fact-sheets/detail/healthy-diet) |

### C. Regulasi Pangan dan Pelindungan Data RI

| Regulasi | Cakupan acuan | Tautan |
| --- | --- | --- |
| Undang-Undang Nomor 18 Tahun 2012 tentang Pangan | Kerangka hukum pangan nasional | [peraturan.bpk.go.id/Details/39100](https://peraturan.bpk.go.id/Details/39100/uu-no-18-tahun-2012) |
| Peraturan Pemerintah Nomor 86 Tahun 2019 &amp; PP Nomor 1 Tahun 2026 | Ketentuan keamanan pangan dan perubahannya | [PP 86/2019](https://peraturan.bpk.go.id/Details/129230/pp-no-86-tahun-2019) · [PP 1/2026](https://peraturan.bpk.go.id/Details/348700/pp-no-1-tahun-2026) |
| Peraturan BPOM Nomor 10 Tahun 2026 tentang Informasi Nilai Gizi pada Label Pangan Olahan | Standar pembacaan, satuan, dan penjelasan label pangan kemasan | [peraturan.bpk.go.id/Details/357840](https://peraturan.bpk.go.id/Details/357840/peraturan-bpom-no-10-tahun-2026-informasi-nilai-gizi-pada-label-pangan-olahan) |
| Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi | Dasar tata kelola persetujuan, data profil/alergi, retensi, dan penghapusan akun | [peraturan.bpk.go.id/Details/229798](https://peraturan.bpk.go.id/Details/229798/uu-no-27-tahun-2022) |

### D. Referensi Teknologi

| Komponen | Dokumentasi resmi |
| --- | --- |
| On-device AI &amp; Android | [Google ML Kit Object Detection](https://developers.google.com/ml-kit/vision/object-detection) · [ML Kit Text Recognition v2 Android](https://developers.google.com/ml-kit/vision/text-recognition/v2/android) · [Android Credential Manager](https://developer.android.com/identity/sign-in/credential-manager-siwg-implementation) · [Android App-Specific Storage](https://developer.android.com/training/data-storage/app-specific) |
| LLM &amp; Vision API | [DeepSeek Vision](https://api-docs.deepseek.com/guides/vision/) · [Tool Calls &amp; Search](https://api-docs.deepseek.com/guides/tool_calls/) · [Context Cache](https://api-docs.deepseek.com/guides/kv_cache/) · [ASR](https://api-docs.deepseek.com/guides/asr/) · [Terms of Service](https://cdn.deepseek.com/policies/en-US/deepseek-open-platform-terms-of-service.html) |
| Backend, Storage &amp; Keamanan | [Fastify Documentation](https://fastify.dev/docs/latest/) · [PostgreSQL Documentation](https://www.postgresql.org/docs/current/) · [Cloudflare R2 S3 API](https://developers.cloudflare.com/r2/api/s3/api/) · [Resend Domains](https://resend.com/docs/dashboard/domains/introduction) · [OWASP ASVS](https://cheatsheetseries.owasp.org/IndexASVS) |

---

## Tim dan Kolaborasi

Tim pengembang bekerja menggunakan alur branch terpisah ([team-git.md](docs/engineering/team-git.md)): **Rafi** (`rafi`, maintainer dan reviewer melalui [CODEOWNERS](.github/CODEOWNERS)), **Melia** (`melia`), dan **Hasan** (`hasan`). Perubahan dari tiap kontributor dikirim melalui pull request ke `development` sebelum dipromosikan ke `main`.

Panduan partisipasi tersedia di [panduan kontribusi](.github/CONTRIBUTING.md), [kode etik](.github/CODE_OF_CONDUCT.md), dan [panduan dukungan](.github/SUPPORT.md). Temuan keamanan dilaporkan melalui jalur privat sesuai [kebijakan keamanan](.github/SECURITY.md). Font **Plus Jakarta Sans** yang dibundel di repositori memakai lisensi **SIL Open Font License 1.1** ([app/assets/fonts/OFL.txt](app/assets/fonts/OFL.txt), [assets/ui-design/fonts/OFL.txt](assets/ui-design/fonts/OFL.txt)).
