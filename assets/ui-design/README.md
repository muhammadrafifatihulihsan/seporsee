# Desain UI/UX Aplikasi Android seporsee (SVG Sliceable)

Direktori ini menyimpan desain layar dan komponen aplikasi Android **seporsee** secara lengkap dari **Splash Screen**, **Onboarding**, **Login / Daftar**, **Syarat & Ketentuan (ToS)**, hingga **Profil & Privasi** dalam format **SVG terstruktur** yang siap di-import dan di-slice di **Figma** maupun **FigCraft** (seluruh komponen memakai grup `<g id="...">` terpisah, bentuk vektor murni, dan elemen `<text>` hidup yang tetap bisa diedit tanpa `<foreignObject>` atau `<filter>` raster).

Tema visual mengikuti gaya **clean airy minimalist (shadcn + Health Dashboard + Vertical Stepper + Flex Duo Icons)** berpadu palet resmi **Matcha Emerald seporsee** (`assets/brand/color-palette.txt`), dengan aset ikon & logo resmi dari [Aset brand](../brand/README.md) (`seporsee-app-icon-freshmint.svg`, `seporsee-wordmark-forest.svg`), tipografi resmi **Plus Jakarta Sans** (lisensi **SIL Open Font License 1.1**), arsitektur **Edge-to-Edge Safe Area** (`48dp` atas & `34dp` gesture bawah tanpa status bar palsu), verifikasi kontras **WCAG 2.1 AA** (`>= 4.5:1` teks normal dan `>= 3.0:1` elemen grafis), target sentuh mobile minimal `44px`, serta bahasa antarmuka Bahasa Indonesia (`id-ID`, `Asia/Jakarta`).

## Struktur Folder

- `svg/` — File master desain vektor per halaman dan sistem komponen (siap import Figma/FigCraft).
- `preview/` — Render PNG resolusi tinggi (`Plus Jakarta Sans` ter-embed) untuk tinjauan cepat.
- `fonts/` — Bundel font resmi `PlusJakartaSans[wght].ttf` beserta teks lisensi `OFL.txt` (**SIL Open Font License 1.1**).
- [Aset ilustrasi & foto fixture](../illustrations/README.md) — Foto makanan dan kemasan sintetis pendukung skenario scan/OCR.

## Tipografi & Safe Area

- **Tipografi tetap:** `Plus Jakarta Sans` (karya Tokotype Indonesia, lisensi terbuka **SIL OFL 1.1** — bebas pakai secara komersial maupun distribusi Play Store tanpa font generik/slop).
- **Safe Area Android:** Seluruh desain menggunakan kanvas `390x844` bebas status bar tiruan (tanpa jam, baterai, atau ikon sinyal palsu), menyisakan **48dp area aman atas** dan **30dp–34dp area aman gesture bawah** di setiap layar (`<g id="SafeArea/System-Insets">`).

## Aturan Bottom Navigation

- **Jumlah Tab Ganjil (5 Tab — Beranda, Asisten, Scan, Riwayat, Profil):** Tombol **Scan** berada di tengah dengan siluet dock menonjol ke atas. Tab non-tengah yang tidak aktif hanya menampilkan ikon; ketika diklik/aktif, pill memanjang menampilkan **Ikon + Teks**.
- **Jumlah Tab Genap (4 Tab):** Bentuk dock datar tanpa tonjolan tengah. Hanya tab yang diklik/aktif yang memunculkan **Ikon + Teks** di dalam pill; tab lainnya menampilkan ikon saja.

## Peta Lengkap Alur Layar (00–15)

### Sistem Desain & Komponen
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/00-design-system-and-components.svg` | `1440x1860` | Token warna teraudit WCAG AA, brand header resmi (`seporsee-app-icon-freshmint` & `seporsee-wordmark-forest`), 5 state navbar ganjil + 2 state navbar genap, **24 ikon Flex Duo seragam**, form input berlabel, **radial tick gauge**, **dot-matrix makro**, slider target, dialog risiko tinggi, toast Urungkan, & peta lengkap layar. |

### Tahap 1 — Splash, Onboarding, Auth, & Syarat Ketentuan (ToS)
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/01-splash-screen.svg` | `390x844` | **Splash Screen**: latar gradasi Fresh Mint lembut, App Icon & Wordmark resmi `seporsee`, slogan **Kenali makananmu, pahami gizimu.**, dan loading bar minimalis di dalam Safe Area bawah tanpa teks tambahan. |
| `svg/02-onboarding-scan.svg` | `390x844` | **Onboarding 1 dari 3**: indikator progres pill, tombol `Lewati`, ilustrasi piring nutrisi bersih, pengenalan pemindaian & koreksi porsi fleksibel. |
| `svg/03-onboarding-asisten-privasi.svg` | `390x844` | **Onboarding 3 dari 3**: *vertical stepper* bersih berisi 3 janji utama (estimasi transparan non-diagnosis, Asisten AI & Voice Mode berbasis TKPI, serta kontrol privasi & hapus data). |
| `svg/04-login-masuk.svg` | `390x844` | **Login / Masuk**: logo resmi `seporsee`, form email & kata sandi berlabel jelas, tombol `Masuk`, **Lanjutkan dengan Google**, `Mode Tamu`, serta tautan daftar & ToS. |
| `svg/05-daftar-akun.svg` | `390x844` | **Daftar Akun Baru**: registrasi ringkas (nama panggilan, email, kata sandi + checklist validasi inline), kotak centang persetujuan **Syarat & Ketentuan + Privasi**, & opsi Google. |
| `svg/06-syarat-ketentuan-dan-privasi.svg` | `390x844` | **Syarat & Ketentuan (ToS) + Kebijakan Privasi**: tab `Syarat & Ketentuan | Kebijakan Privasi`, poin edukasi non-medis, sifat estimasi TKPI/OCR, perlindungan data alergi & audio suara, serta footer `Setuju & Lanjutkan`. |

### Tahap 2 — Beranda, Asisten, & Alur Scan Bertahap
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/07-beranda.svg` | `390x844` | Menu **Beranda** (PRD §6): top fade Fresh Mint, ikon aplikasi resmi, hero `Kenali makananmu`, ask bar Asisten + Voice, chip cepat Flex Duo (`Bandingkan`, `Susun menu`, `Cek label`), ringkasan harian *radial tick + dot matrix*, & pemindaian terbaru. |
| `svg/08-asisten.svg` | `390x844` | Menu **Asisten AI** (PRD §7): chip topik, tabel perbandingan Tempe Goreng vs Rebus per 100 g, catatan alergi kedelai & non-ahli gizi, sumber terverifikasi TKPI Kemenkes RI, serta composer chat + Voice. |
| `svg/09-scan-kamera.svg` | `390x844` | Menu **Scan Kamera** (PRD §9.1–9.3): viewfinder gelap fokus, panduan sudut Lime, kandidat awal, pemilih `Food Scanner | Label Gizi | Barcode`, kontrol `Galeri`, `Shutter`, `Manual`, & navbar `Scan` tengah aktif. |
| `svg/10-scan-konfirmasi-porsi.svg` | `390x844` | **Konfirmasi & Koreksi Porsi** (PRD §9.4–9.5): stepper 3 tahap (`Foto -> Koreksi Porsi -> Estimasi`), kandidat utama + `Ubah`, daftar komponen per baris, ukuran porsi (`Kecil | Sedang | Besar | Gram`), metode olah, & CTA `Hitung Estimasi Gizi`. |
| `svg/11-scan-hasil-estimasi.svg` | `390x844` | **Hasil Estimasi Gizi** (PRD §9.6–9.7): *radial tick gauge* (`~540 kkal`, rentang `490–595 kkal`), **dot-matrix makro** 3 kolom (`Karbo`, `Lemak`, `Protein`), 2 kartu metrik vertikal (*Serat pangan* & *Natrium*), dasar perhitungan TKPI Kemenkes RI, & CTA aksi. |
| `svg/12-scan-label-dan-barcode.svg` | `390x844` | **Hasil OCR Label & Barcode** (PRD §9.8–9.9): kecocokan katalog EAN-13, banner kuning verifikasi OCR, tabel nilai gizi editable per baris, perbandingan 1 sajian vs 1 kemasan (Permenkes/BPOM), & aksi konfirmasi. |

### Tahap 3 — Voice Mode, Riwayat Timeline, & Profil Privasi
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/13-voice-mode.svg` | `390x844` | **Voice Mode Bergiliran** (PRD §8): status *Mendengarkan...*, gelombang audio, transkrip langsung ucapan pengguna, indikator *"audio tidak disimpan permanen"*, kontrol `Bisukan`, `Hentikan`, & `Chat teks`. |
| `svg/14-riwayat.svg` | `390x844` | Menu **Riwayat & Food Journal Opsional** (PRD §10): filter `Semua | Scan | Jurnal`, ringkasan jurnal dengan *target range bar* & kapsul 7 hari, serta *vertical timeline* memisahkan tegas badge `Catatan jurnal` dan `Hasil scan`. |
| `svg/15-profil-dan-privasi.svg` | `390x844` | Menu **Profil & Privasi** (PRD §11): personalisasi bertahap opsional, alergi & intoleransi sensitif, preferensi diet & belajar, toggle Food Journal, tautan *Syarat & Ketentuan / Kebijakan Privasi*, kelola data, & `Hapus Akun & Seluruh Data`. |
