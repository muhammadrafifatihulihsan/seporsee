# Desain UI/UX Aplikasi Android seporsee (SVG Sliceable)

Direktori ini menyimpan desain layar dan komponen aplikasi Android **seporsee** secara lengkap (`00`–`17`) dalam format **SVG terstruktur** yang siap di-import dan di-slice di **Figma** maupun **FigCraft** (seluruh komponen memakai grup `<g id="...">` terpisah, bentuk vektor murni, dan elemen `<text>` hidup tanpa `<foreignObject>` atau `<filter>` raster).

## Spektrum Warna, Gradien & Sistem Ikon

- **Latar & Permukaan:** Alabaster bersih (`#FAFBF7`), permukaan kartu murni (`#FFFFFF`), aksen hangat *Warm Lime Mist* (`#F4F8E4`), dan *Sage Mint Soft* (`#E5F4EC`).
- **Spektrum Gradien Logo Resmi (`freshMintGradient`):** Transisi kuning-lime hangat (`#D4E7A4`, `0%`) -> sage mint (`#8CCBA7`, `48%`) -> emerald (`#2F9B76`, `100%`) dipakai pada ikon resmi, *spline trend area*, kartu sorotan, dan aksen sekunder.
- **Tombol CTA Primer & Hero Botanis:** Tombol primer memakai *Deep Botanical Forest* (`#1E624B -> #124333`, kontras teks `#FFFFFF` `7.23:1–11.19:1` WCAG AAA), sedangkan kartu hero Beranda memakai *Botanical Depth Gradient* (`#458062 -> #24543D`) dengan cincin cahaya lime ter-clip rapi.
- **Tipografi, Ikon & Safe Area:** Tipografi tetap **Plus Jakarta Sans** (**SIL OFL 1.1**), **24 ikon Flex Duo** dengan *stroke* `1.95px` terukur (`22px–26px` efektif), **Edge-to-Edge Safe Area** (`48dp` atas & `34dp` gestur bawah tanpa status bar palsu), verifikasi kontras **WCAG 2.1 AA**, serta Bahasa Indonesia alami (`id-ID`, `Asia/Jakarta`).

## Struktur Folder

- `svg/` — File master desain vektor murni per halaman (`00`–`17`) siap slice di Figma/FigCraft.
- `preview/` — Render PNG resolusi tinggi memakai `Plus Jakarta Sans` ter-embed (`02-getting-started.png` memadukan overlay tipografi & tombol ke `assets/illustrations/getting-started-hero.png` via komposisi transparan).
- `fonts/` — Bundel font resmi `PlusJakartaSans[wght].ttf` beserta teks lisensi `OFL.txt` (**SIL Open Font License 1.1**).
- [Aset ilustrasi & foto fixture](../illustrations/README.md) — Ilustrasi *Getting Started* (`getting-started-hero.png`) serta foto makanan dan kemasan sintetis.

## Aturan Bottom Navigation

- **Jumlah Tab Ganjil (5 Tab — Beranda, Asisten, Scan, Riwayat, Profil):** Tombol **Scan** berada di tengah dengan siluet dock menonjol ke atas beraksen *Deep Botanical Forest*. Tab non-tengah yang tidak aktif hanya menampilkan ikon; ketika diklik/aktif, pill lime-mint memanjang menampilkan **Ikon + Teks**.
- **Jumlah Tab Genap (4 Tab):** Bentuk dock datar tanpa tonjolan tengah. Hanya tab yang diklik/aktif yang memunculkan **Ikon + Teks** di dalam pill; tab lainnya menampilkan ikon saja.

## Peta Lengkap Alur Layar (00–17)

### Sistem Desain & Komponen
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/00-design-system-and-components.svg` | `1440x1920` | Palet *Warm Lime-Mint* & gradien botanis teraudit WCAG AA, brand header resmi (`seporsee-app-icon-freshmint` & `seporsee-wordmark-forest`), 5 state navbar ganjil + 2 state navbar genap, **24 ikon Flex Duo**, input form `50px`, `mombo_stepper`, kartu pilihan personalisasi, **radial tick gauge**, **dot-matrix makro**, dialog risiko tinggi, toast Urungkan, & peta alur lengkap `01`–`17`. |

### Tahap 1 — Splash, Getting Started, Auth, Ketentuan Hukum & Onboarding Personalisasi
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/01-splash-screen.svg` | `390x844` | **Splash Screen (Utuh):** latar gradasi Light Mint lembut, App Icon & Wordmark resmi `seporsee`, slogan **`Kenali makananmu, pahami gizimu.`**, dan loading bar minimalis dalam Safe Area bawah. |
| `svg/02-getting-started.svg` | `390x844` | **Getting Started (Halaman Pembuka):** kanvas *full-bleed* ilustrasi kuliner & alam bernuansa kuning-lime/mint, headline `Kenali Setiap Sajian & Gizinya`, tombol mengambang `Mulai Sekarang` menuju **Daftar Akun (`03`)**, serta tautan `Sudah punya akun? Masuk` menuju **Login (`04`)**. |
| `svg/03-daftar-akun.svg` | `390x844` | **Daftar Akun (`Register`):** curved botanical header *"Buat akun"*, input bersih `50px`, kotak centang 2 baris (*"Saya telah membaca, memahami, dan mematuhi..."*) dengan tautan klik bergaris ke **Syarat & Ketentuan** dan **Kebijakan Privasi (`05`)**, CTA *Deep Forest* `Buat Akun & Lanjut` menuju **Onboarding (`06`–`08`)**, & Google (`G` 23px). |
| `svg/04-login-masuk.svg` | `390x844` | **Masuk (`Login`):** curved botanical header *"Masuk"*, input `Email` & `Kata sandi`, `Lupa kata sandi?`, CTA `Masuk`, Google (`Masuk dengan Google`), tautan `Daftar` -> `03`, serta tautan klik **Syarat & Ketentuan** dan **Kebijakan Privasi** -> `05` (tanpa mode tamu). |
| `svg/05-syarat-ketentuan-dan-privasi.svg` | `390x844` | **Ketentuan & Privasi (Regulasi RI):** tab `Syarat & Ketentuan \| Kebijakan Privasi`, 4 pasal bernomor (`01`–`04`) mengacu **UU Kesehatan 17/2023 & TKPI Kemenkes RI**, **UU Pangan 18/2012 · PP 86/2019 · PerBPOM 10/2026**, **Ps. 4 & 20 UU PDP 27/2022 · UU ITE 1/2024 · PP 71/2019**, & **Pasal 5–9 UU PDP** (hak akses/koreksi/tarik izin/hapus penuh), serta `Setuju & Lanjutkan`. |
| `svg/06-onboarding-1-fokus.svg` | `390x844` | **Onboarding 1/3 — Fokus Tujuan:** stepper `1—2—3`, *"Apa fokus gizimu saat ini?"* dengan 4 kartu pilihan interaktif (gizi harian, label BPOM, makanan lokal TKPI, kebiasaan catat makan), tombol `Lanjut` & `Lewati`. |
| `svg/07-onboarding-2-alergi.svg` | `390x844` | **Onboarding 2/3 — Alergi & Intoleransi:** pertanyaan *"Apakah Anda punya alergi makanan?"*, chip multi-pilih alergen (`Kacang tanah`, `Krustasea / Udang`, `Susu sapi`, `Telur`, `Ikan`, `Kedelai`, `Gandum / Gluten`, `+ Lain`) & intoleransi (`Laktosa`, `Fruktosa`, `Gluten ringan`), plus pengingat keamanan **UU PDP**. |
| `svg/08-onboarding-3-gaya-belajar.svg` | `390x844` | **Onboarding 3/3 — Gaya Belajar & Jurnal:** pemilihan gaya penjelasan AI (`Ringkas & mudah dipahami` vs `Mendalam berbasis TKPI & BPOM`), toggle jurnal makan harian, & CTA `Mulai Gunakan seporsee` menuju **Beranda (`09`)**. |

### Tahap 2 — Beranda, Asisten AI & Alur Scan Bertahap
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/09-beranda.svg` | `390x844` | **Beranda:** header logo & wordmark resmi `seporsee` (bersih tanpa sapaan maupun avatar profil atas) + tombol Voice, kartu hero *Botanical Depth* (`~735 kkal`, makro, CTA `Scan Makanan` & `Galeri`), dua kartu fitur cepat (`Asisten Gizi AI` & `Label & Barcode`), grafik spline **`Tren energi mingguan`**, kartu sajian terbaru, & navbar 5 tab. |
| `svg/10-asisten.svg` | `390x844` | **Asisten Gizi AI:** chip topik, tabel perbandingan Tempe Goreng vs Rebus per 100 g, catatan alergi & edukasi, sumber TKPI Kemenkes RI, serta composer chat + Voice. |
| `svg/11-scan-kamera.svg` | `390x844` | **Scan Kamera:** viewfinder fokus gelap, sudut frame lime-mint, pemilih `Food Scanner \| Label Gizi \| Barcode`, kontrol `Galeri`, `Shutter`, `Manual`, & tab `Scan` tengah aktif. |
| `svg/12-scan-konfirmasi-porsi.svg` | `390x844` | **Konfirmasi & Koreksi Porsi:** stepper `Foto -> Porsi -> Estimasi`, kandidat utama + `Ubah`, daftar komponen makanan + ikon edit, ukuran porsi & cara olah, CTA `Hitung Estimasi Gizi`. |
| `svg/13-scan-hasil-estimasi.svg` | `390x844` | **Hasil Estimasi Gizi:** *radial tick gauge* (`~540 kkal`, rentang `490–595 kkal`), **dot-matrix makro** 3 kolom (`Karbo`, `Lemak`, `Protein`), 2 kartu metrik (*Serat pangan* & *Natrium*), sumber TKPI Kemenkes RI, & tombol aksi. |
| `svg/14-scan-label-dan-barcode.svg` | `390x844` | **Hasil OCR Label & Barcode:** kecocokan katalog EAN-13, banner kuning verifikasi OCR, tabel nilai gizi editable, perbandingan 1 sajian vs 1 kemasan (Permenkes & PerBPOM 10/2026), & aksi konfirmasi. |

### Tahap 3 — Voice Mode, Riwayat Timeline & Profil Privasi
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/15-voice-mode.svg` | `390x844` | **Voice Mode Bergiliran:** status *Mendengarkan...*, tombol mikrofon gradien lime-mint, gelombang audio, transkrip langsung, indikator *"Audio tidak disimpan permanen"*, & kontrol suara. |
| `svg/16-riwayat.svg` | `390x844` | **Riwayat & Food Journal:** filter `Semua \| Scan \| Jurnal`, ringkasan jurnal dengan *target range bar* & grafik 7 hari, serta *vertical timeline* memisahkan tegas badge `Jurnal` dan `Scan`. |
| `svg/17-profil-dan-privasi.svg` | `390x844` | **Profil, Preferensi & Privasi:** personalisasi bertahap (fokus, alergi & intoleransi, preferensi belajar), toggle Food Journal, tautan Ketentuan & kelola data, serta `Hapus Akun & Data`. |
