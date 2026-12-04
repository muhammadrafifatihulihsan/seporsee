# Desain UI/UX Aplikasi Android seporsee (SVG Sliceable)

Direktori ini menyimpan desain layar dan komponen aplikasi Android **seporsee** dalam format **SVG terstruktur** yang siap di-import dan di-slice di **Figma** maupun **FigCraft** (seluruh komponen memakai grup `<g id="...">` terpisah, bentuk vektor murni, dan elemen `<text>` hidup yang tetap bisa diedit tanpa `<foreignObject>` atau `<filter>` raster).

Tema visual mengikuti gaya **clean airy shadcn + CaloriCam/Health Dashboard** berpadu palet resmi **Matcha Emerald seporsee** (`assets/brand/color-palette.txt`), dengan verifikasi kontras **WCAG 2.1 AA** (`>= 4.5:1` teks normal dan `>= 3.0:1` elemen grafis), target sentuh mobile minimal `44px`, pemakaian aset logo resmi `assets/brand/svg/seporsee-monogram.svg` dan `seporsee-wordmark-forest.svg`, serta bahasa antarmuka Bahasa Indonesia (`id-ID`, `Asia/Jakarta`).

## Struktur Folder

- `svg/` — File master desain vektor per halaman dan sistem komponen (siap import Figma/FigCraft).
- `preview/` — Render PNG resolusi tinggi untuk tinjauan cepat.
- [Aset ilustrasi & foto fixture](../illustrations/README.md) — Foto makanan dan kemasan sintetis pendukung skenario scan/OCR.

## Aturan Bottom Navigation

- **Jumlah Tab Ganjil (5 Tab — Beranda, Asisten, Scan, Riwayat, Profil):** Tombol **Scan** berada di tengah dengan siluet dock menonjol ke atas. Tab non-tengah yang tidak aktif hanya menampilkan ikon; ketika diklik/aktif, pill memanjang menampilkan **Ikon + Teks**.
- **Jumlah Tab Genap (4 Tab):** Bentuk dock datar tanpa tonjolan tengah. Hanya tab yang diklik/aktif yang memunculkan **Ikon + Teks** di dalam pill; tab lainnya menampilkan ikon saja.

## Peta Proses Bertahap

### Tahap 1 — Fondasi Komponen & Layar Inti (Selesai)
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/00-design-system-and-components.svg` | `1440x1720` | Token warna teraudit WCAG AA (`Alabaster Canvas`, `Pure Surface`, `Accent Lime`, `Soft Sage`, `Matcha Emerald`, `Deep Forest`), 5 state navbar ganjil + 2 state navbar genap, 16 ikon vektor `24x24`, tombol `>= 44px`, visualisasi **radial tick gauge** & **dot-matrix makro**, dialog konfirmasi risiko tinggi, toast Urungkan, dan skala tipografi. |
| `svg/01-beranda.svg` | `390x844` | Menu **Beranda** (PRD §6): header sapaan, Primary Scan Card, Ask AI shortcut, Aksi Cepat AI, Pemindaian Terbaru, Wawasan Belajar Gizi, navbar ganjil (`Beranda` aktif). |
| `svg/02-asisten.svg` | `390x844` | Menu **Asisten** (PRD §7): header Asisten Gizi, chip konteks, tabel perbandingan nutrisi, catatan edukasi/alergi, kartu Sumber Informasi TKPI, composer chat + Voice Mode, navbar ganjil (`Asisten` aktif). |
| `svg/03-scan-kamera.svg` | `390x844` | Menu **Scan Kamera** (PRD §9.1–9.3): viewfinder makanan campuran, pemilih mode (`Food Scanner`, `Label Gizi`, `Barcode`), tombol galeri/shutter/manual, navbar ganjil (`Scan` tengah menonjol & aktif). |

### Tahap 2 — Alur Scan Lanjutan & Koreksi (Selesai)
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/04-scan-konfirmasi-porsi.svg` | `390x844` | Konfirmasi kandidat, pemisahan komponen makanan, koreksi porsi & metode pengolahan (PRD §9.4–9.5). |
| `svg/05-scan-hasil-estimasi.svg` | `390x844` | Detail estimasi gizi dengan **radial tick gauge**, **dot-matrix makro** 3 kolom (`Karbo`, `Lemak`, `Protein`), 2 kartu metrik vertikal (*Serat pangan* & *Natrium*), rentang ketidakpastian, sumber TKPI Kemenkes RI, tombol `Tanya AI`, `Simpan riwayat`, & `+ Catat jurnal` (PRD §9.6–9.7). |
| `svg/06-scan-label-dan-barcode.svg` | `390x844` | Konfirmasi OCR label pangan kemasan, edit nilai gizi per baris, perbandingan 1 sajian vs 1 kemasan, & hasil katalog barcode (PRD §9.8–9.9). |

### Tahap 3 — Voice Mode, Riwayat, & Profil (Selesai)
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/07-voice-mode.svg` | `390x844` | Antarmuka Voice Mode bergiliran: indikator *Listening*, gelombang suara, transkrip ucapan, kontrol privasi mikrofon, & tombol `Hentikan` / `Chat Teks` (PRD §8). |
| `svg/08-riwayat.svg` | `390x844` | Aktivitas terfilter (`Semua`, `Scan`, `Jurnal`), kartu opsional Food Journal + ringkasan, serta label tipe aktivitas yang terpisah (PRD §10). |
| `svg/09-profil-dan-onboarding.svg` | `390x844` | Progressive profiling (alergi, intoleransi, preferensi diet & gaya belajar), toggle Food Journal, & akses hapus akun berjenjang sesuai UI Guidelines (PRD §11). |
