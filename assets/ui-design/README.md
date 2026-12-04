# Desain UI/UX Aplikasi Android seporsee (SVG Sliceable)

Direktori ini menyimpan desain layar dan komponen aplikasi Android **seporsee** secara lengkap dari **Splash Screen**, **Onboarding 1–3**, **Login / Daftar**, **Syarat & Ketentuan (ToS)**, hingga **Profil & Privasi** dalam format **SVG terstruktur** yang siap di-import dan di-slice di **Figma** maupun **FigCraft** (seluruh komponen memakai grup `<g id="...">` terpisah, bentuk vektor murni, dan elemen `<text>` hidup tanpa `<foreignObject>` atau `<filter>` raster).

Seluruh antarmuka difokuskan pada palet **Light Mint** (`#F5FAF7` latar, `#FFFFFF` kartu bersih, `#E3F5EB` Light Mint tint, `#8BE0B5` Light Mint CTA primer dengan teks kontras tinggi `#0E2920` `9.90:1`, `#2F9B76` Fresh Mint grafik, dan `#156348` teks aksen), menggunakan ikon resmi dari [Aset brand](../brand/README.md) (`seporsee-app-icon-freshmint.svg`, `seporsee-wordmark-forest.svg`), tipografi tetap **Plus Jakarta Sans** (**SIL OFL 1.1**), arsitektur **Edge-to-Edge Safe Area** (`48dp` atas & `34dp` gesture bawah bebas status bar palsu), verifikasi kontras **WCAG 2.1 AA**, serta Bahasa Indonesia alami (`id-ID`, `Asia/Jakarta`).

## Struktur Folder

- `svg/` — File master desain vektor murni per halaman (`00`–`16`) siap slice di Figma/FigCraft.
- `preview/` — Render PNG resolusi tinggi memakai `Plus Jakarta Sans` ter-embed (untuk layar Onboarding `02`–`04`, preview memadukan ilustrasi Light Mint dari `assets/illustrations/` secara full-bleed tanpa bingkai kotak di atas curved white sheet).
- `fonts/` — Bundel font resmi `PlusJakartaSans[wght].ttf` beserta teks lisensi `OFL.txt` (**SIL Open Font License 1.1**).
- [Aset ilustrasi & foto fixture](../illustrations/README.md) — Ilustrasi Light Mint hasil generasi AI (`onboarding-1-scan.png`, `onboarding-2-asisten.png`, `onboarding-3-privasi.png`) dan foto makanan/kemasan sintetis.

## Prinsip Tata Letak Minimalis & Progressive Disclosure

- **Full-Bleed Mint + Curved White Sheet (`02`–`06`):** Meniadakan kotak pembungkus redundan pada ilustrasi Onboarding dan form Login/Daftar; ilustrasi menyatu di kanvas Light Mint atas dan konten utama hadir di curved white sheet (`rx=32`) dengan ruang napas luas.
- **Stepper 3 Langkah & Pemilihan Tujuan (`02`–`04`):** Navigasi progres `1—2—3` (*Pindai — Asisten — Mulai*) memandu alur bertahap, lalu **Onboarding 3** memakai pola *progressive disclosure* (*"Mulai dari tujuanmu" / "Apa fokusmu saat ini?"*) agar profil detail cukup diisi saat diperlukan.
- **Audit Badge, Ikon & Microcopy (`07`–`16`):** Menghapus ikon dekoratif pada pill/badge kecil, mengganti kotak ikon legal menjadi nomor ringkas `01 / 02 / 03`, serta menyederhanakan salinan UI agar langsung ke inti informasi.
- **Splash Screen (`01`):** Dipertahankan utuh sesuai persetujuan sebelumnya.

## Aturan Bottom Navigation

- **Jumlah Tab Ganjil (5 Tab — Beranda, Asisten, Scan, Riwayat, Profil):** Tombol **Scan** berada di tengah dengan siluet dock menonjol ke atas beraksen Light Mint. Tab non-tengah yang tidak aktif hanya menampilkan ikon; ketika diklik/aktif, pill Light Mint memanjang menampilkan **Ikon + Teks**.
- **Jumlah Tab Genap (4 Tab):** Bentuk dock datar tanpa tonjolan tengah. Hanya tab yang diklik/aktif yang memunculkan **Ikon + Teks** di dalam pill; tab lainnya menampilkan ikon saja.

## Peta Lengkap Alur Layar (00–16)

### Sistem Desain & Komponen
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/00-design-system-and-components.svg` | `1440x1860` | Token warna fokus **Light Mint** teraudit WCAG AA, brand header resmi (`seporsee-app-icon-freshmint` & `seporsee-wordmark-forest`), 5 state navbar ganjil + 2 state navbar genap, **24 ikon Flex Duo Light Mint**, input form bersih `50px` + stepper `1—2—3`, **radial tick gauge**, **dot-matrix makro**, slider target, dialog risiko tinggi, toast Urungkan, & panduan penulisan ringkas. |

### Tahap 1 — Splash, 3 Onboarding Light Mint Minimalis, Auth, & ToS
| File | Ukuran | Ilustrasi / Cakupan |
| --- | --- | --- |
| `svg/01-splash-screen.svg` | `390x844` | **Splash Screen (Utuh):** latar gradasi Light Mint lembut, App Icon & Wordmark resmi `seporsee`, slogan **`Kenali makananmu, pahami gizimu.`**, dan loading bar minimalis dalam Safe Area bawah. |
| `svg/02-onboarding-1-scan.svg` | `390x844` | **Onboarding 1 (Scan Makanan):** header brand + `Lewati`, ilustrasi full-bleed `onboarding-1-scan.png` tanpa kotak, curved white sheet dengan stepper `1—2—3`, judul `Satu foto untuk tahu gizinya`, deskripsi 2 baris, tombol Light Mint `Lanjut`. |
| `svg/03-onboarding-2-asisten.svg` | `390x844` | **Onboarding 2 (Asisten & Suara):** navigasi `Kembali` + `Lewati`, ilustrasi full-bleed `onboarding-2-asisten.png` tanpa kotak, stepper langkah `2`, judul `Tanya gizi tanpa ribet`, tombol `Lanjut`. |
| `svg/04-onboarding-3-privasi.svg` | `390x844` | **Onboarding 3 (Tujuan & Privasi):** header mint ringkas *"Mulai dari tujuanmu"* + ilustrasi `onboarding-3-privasi.png`, stepper langkah `3`, pilihan fokus *"Apa fokusmu saat ini?"* (*progressive disclosure*), catatan non-medis & privasi ringkas, tombol `Mulai Sekarang`. |
| `svg/05-login-masuk.svg` | `390x844` | **Login / Masuk:** curved mint header *"Masuk"* + logo resmi, form langsung di white sheet tanpa kotak pembungkus bertumpuk, input bersih `50px` (`Email`, `Kata sandi`), `Lupa sandi?`, CTA `Masuk`, Google, `Mode Tamu`, serta tautan klik **Syarat & Ketentuan** dan **Kebijakan Privasi**. |
| `svg/06-daftar-akun.svg` | `390x844` | **Daftar Akun Baru:** curved mint header *"Buat akun"* + stepper/kembali, input bersih `50px` (`Nama panggilan`, `Email`, `Kata sandi` dengan helper min. 8 karakter), checklist persetujuan eksplisit **UU PDP** (*"Saya telah membaca, memahami, dan mematuhi..."*) dengan tautan klik bergaris ke **Syarat & Ketentuan** & **Kebijakan Privasi**, CTA `Buat Akun`, & Google. |
| `svg/07-syarat-ketentuan-dan-privasi.svg` | `390x844` | **Ketentuan & Privasi (Regulasi RI):** curved Light Mint header + curved white sheet, tab `Syarat & Ketentuan \| Kebijakan Privasi`, 4 poin bernomor (`01`–`04`) mengacu **UU Kesehatan 17/2023 & TKPI Kemenkes RI**, **UU Pangan 18/2012 · PP 86/2019 · PerBPOM 10/2026**, **Ps. 4 & 20 UU PDP 27/2022 · UU ITE 1/2024 · PP 71/2019**, & **Pasal 5–9 UU PDP** (hak akses/koreksi/tarik izin/hapus akun), serta consent dock `Setuju & Lanjutkan` + `Kembali`. |

### Tahap 2 — Beranda, Asisten, & Alur Scan Bertahap
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/08-beranda.svg` | `390x844` | Menu **Beranda** (PRD §6): top fade Light Mint, ikon aplikasi resmi, hero `Kenali makananmu`, ask bar Asisten + Voice, chip cepat Flex Duo, ringkasan harian *radial tick + dot matrix*, & pemindaian terbaru. |
| `svg/09-asisten.svg` | `390x844` | Menu **Asisten AI** (PRD §7): chip topik, tabel perbandingan Tempe Goreng vs Rebus per 100 g, catatan alergi & non-ahli gizi, sumber TKPI Kemenkes RI, serta composer chat + Voice. |
| `svg/10-scan-kamera.svg` | `390x844` | Menu **Scan Kamera** (PRD §9.1–9.3): viewfinder fokus gelap, sudut frame Light Mint, pemilih `Food Scanner | Label Gizi | Barcode`, kontrol `Galeri`, `Shutter`, `Manual`, & navbar `Scan` tengah aktif. |
| `svg/11-scan-konfirmasi-porsi.svg` | `390x844` | **Konfirmasi & Koreksi Porsi** (PRD §9.4–9.5): stepper 3 tahap (`Foto -> Koreksi Porsi -> Estimasi`), kandidat utama + `Ubah`, daftar komponen per baris, ukuran porsi & metode olah Light Mint, & CTA `Hitung Estimasi Gizi`. |
| `svg/12-scan-hasil-estimasi.svg` | `390x844` | **Hasil Estimasi Gizi** (PRD §9.6–9.7): *radial tick gauge* (`~540 kkal`, rentang `490–595 kkal`), **dot-matrix makro** 3 kolom (`Karbo`, `Lemak`, `Protein`), 2 kartu metrik vertikal (*Serat pangan* & *Natrium*), dasar perhitungan TKPI Kemenkes RI, & CTA aksi. |
| `svg/13-scan-label-dan-barcode.svg` | `390x844` | **Hasil OCR Label & Barcode** (PRD §9.8–9.9): kecocokan katalog EAN-13, banner kuning verifikasi OCR, tabel nilai gizi editable per baris, perbandingan 1 sajian vs 1 kemasan (Permenkes/BPOM), & aksi konfirmasi. |

### Tahap 3 — Voice Mode, Riwayat Timeline, & Profil Privasi
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/14-voice-mode.svg` | `390x844` | **Voice Mode Bergiliran** (PRD §8): status *Mendengarkan...*, tombol mikrofon Light Mint, gelombang audio, transkrip langsung ucapan pengguna, indikator *"audio tidak disimpan permanen"*, & kontrol suara. |
| `svg/15-riwayat.svg` | `390x844` | Menu **Riwayat & Food Journal Opsional** (PRD §10): filter `Semua | Scan | Jurnal`, ringkasan jurnal dengan *target range bar* & kapsul 7 hari, serta *vertical timeline* memisahkan tegas badge `Catatan jurnal` dan `Hasil scan`. |
| `svg/16-profil-dan-privasi.svg` | `390x844` | Menu **Profil & Privasi** (PRD §11): personalisasi bertahap opsional, alergi & intoleransi sensitif, preferensi diet & belajar, toggle Food Journal Light Mint, tautan ToS & kelola data, & `Hapus Akun & Seluruh Data`. |
