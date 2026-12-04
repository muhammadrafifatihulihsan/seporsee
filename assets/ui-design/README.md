# Desain UI/UX Aplikasi Android seporsee (SVG Sliceable)

Direktori ini menyimpan desain layar dan komponen aplikasi Android **seporsee** dalam format **SVG terstruktur** yang siap di-import dan di-slice di **Figma** maupun **FigCraft** (seluruh komponen memakai grup `<g id="...">` terpisah, bentuk vektor murni, dan elemen `<text>` hidup yang tetap bisa diedit tanpa `<foreignObject>` atau `<filter>` raster).

## Struktur Folder

- `svg/` — File master desain vektor per halaman dan sistem komponen (siap import Figma/FigCraft).
- `preview/` — Render PNG resolusi tinggi untuk tinjauan cepat.

## Aturan Bottom Navigation

- **Jumlah Tab Ganjil (5 Tab — Beranda, Asisten, Scan, Riwayat, Profil):** Tombol **Scan** berada di tengah dengan siluet dock menonjol ke atas. Tab non-tengah yang tidak aktif hanya menampilkan ikon; ketika diklik/aktif, pill memanjang menampilkan **Ikon + Teks**.
- **Jumlah Tab Genap (4 Tab):** Bentuk dock datar tanpa tonjolan tengah. Hanya tab yang diklik/aktif yang memunculkan **Ikon + Teks** di dalam pill; tab lainnya menampilkan ikon saja.

## Peta Proses Bertahap

### Tahap 1 — Fondasi Komponen & Layar Inti (Selesai)
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/00-design-system-and-components.svg` | `1440x1720` | Palet Matcha Emerald, 5 state navbar ganjil + 2 state navbar genap, 16 ikon vektor, tombol, kartu estimasi/koreksi, dialog konfirmasi, toast pemulihan, dan skala tipografi. |
| `svg/01-beranda.svg` | `390x844` | Menu **Beranda** (PRD §6): header sapaan, Primary Scan Card, Ask AI shortcut, Aksi Cepat AI, Pemindaian Terbaru, Wawasan Belajar Gizi, navbar ganjil (`Beranda` aktif). |
| `svg/02-asisten.svg` | `390x844` | Menu **Asisten** (PRD §7): header Asisten Gizi, chip konteks, tabel perbandingan nutrisi, catatan edukasi/alergi, kartu Sumber Informasi TKPI, composer chat + Voice Mode, navbar ganjil (`Asisten` aktif). |
| `svg/03-scan-kamera.svg` | `390x844` | Menu **Scan Kamera** (PRD §9.1–9.3): viewfinder makanan campuran, pemilih mode (`Food Scanner`, `Label Gizi`, `Barcode`), tombol galeri/shutter/manual, navbar ganjil (`Scan` tengah menonjol & aktif). |

### Tahap 2 — Alur Scan Lanjutan & Koreksi (Rencana Berikutnya)
- `04-scan-konfirmasi-porsi.svg` — Konfirmasi kandidat, pemisahan komponen makanan, koreksi porsi & metode pengolahan (PRD §9.4–9.5).
- `05-scan-hasil-estimasi.svg` — Detail estimasi gizi, rentang ketidakpastian, sumber data, tombol `Tanya AI`, `Simpan`, & `Tambah ke Jurnal` (PRD §9.6–9.7).
- `06-scan-label-dan-barcode.svg` — Konfirmasi OCR label pangan kemasan dan hasil katalog barcode (PRD §9.8–9.9).

### Tahap 3 — Voice Mode, Riwayat, & Profil (Rencana Lanjutan)
- `07-voice-mode.svg` — Antarmuka Voice Mode bergiliran: indikator *Listening / Processing / Speaking*, gelombang suara, transkrip, dan kontrol privasi mikrofon (PRD §8).
- `08-riwayat.svg` — Aktivitas terfilter (`Semua`, `Scan`, `Jurnal`), Food Journal opsional, dan Ringkasan Nutrisi (PRD §10).
- `09-profil-dan-onboarding.svg` — Progressive profiling (first-time setup, alergi, intoleransi, preferensi diet/belajar) dan dialog konfirmasi hapus akun (PRD §11 & UI Guidelines).
