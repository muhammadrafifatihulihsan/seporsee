# Aset Brand seporsee

Direktori ini menyimpan aset identitas visual **seporsee** (sistem warna **Matcha Emerald**) yang sudah dirapikan dan dihaluskan kontur vektornya.

## Struktur

- `svg/` — File vektor master dengan kurva cubic Bezier (`C`) yang halus untuk skala berapa pun.
- `png/` — Ekspor raster resolusi tinggi berlatar transparan (dan satu preview JPG berlatar putih) yang dirender langsung dari `svg/`.
- `color-palette.txt` — Token warna resmi dan gradien Matcha Emerald.
- `brand-board.png` — Papan panduan arah warna dan penggunaan identitas brand.

## Daftar Aset

| Aset | SVG (`svg/`) | PNG / JPG (`png/`) | Catatan & Penggunaan |
| --- | --- | --- | --- |
| Logo horizontal monokrom | `seporsee-logo.svg` (`1085x250`) | `seporsee-logo.png` (`3255x750`) | Hitam `#050505` untuk dokumen/cetak satu warna. |
| Logo horizontal gradien (latar gelap) | `seporsee-logo-gradient-dark.svg` (`1085x250`) | `seporsee-logo-gradient-dark.png` (`2170x500`) | Monogram gradien Fresh Mint + wordmark Warm Cream `#F8F7F1`. |
| Logo horizontal gradien (latar terang) | `seporsee-logo-gradient-light.svg` (`1085x250`) | `seporsee-logo-gradient-light.png` (`2170x500`) | Monogram gradien Fresh Mint + wordmark Ink Green `#183F35`. |
| Logo preview (latar putih) | — | `seporsee-logo-preview.jpg` (`3255x750`) | Preview cepat berlatar putih `#FFFFFF`. |
| Lockup vertikal (stacked) | `seporsee-stacked.svg` (`480x245`) | `seporsee-stacked.png` (`1440x735`) | Untuk area sempit atau tampilan simetris. |
| Monogram `S` | `seporsee-monogram.svg` (`253x240`) | `seporsee-monogram.png` (`1012x960`) | Ikon berdiri sendiri / watermark / avatar. |
| Wordmark monokrom | `seporsee-wordmark.svg` (`800x155`) | `seporsee-wordmark.png` (`2400x465`) | Teks `seporsee` hitam `#050505`. |
| Wordmark Warm Cream | `seporsee-wordmark-cream.svg` (`800x155`) | `seporsee-wordmark-cream.png` (`2400x465`) | Teks `seporsee` `#F8F7F1` untuk latar gelap. |
| Wordmark Ink Green | `seporsee-wordmark-forest.svg` (`800x155`) | `seporsee-wordmark-forest.png` (`2400x465`) | Teks `seporsee` `#183F35` untuk latar terang. |
| App icon monokrom | `seporsee-app-icon.svg` (`256x256`) | `seporsee-app-icon.png` (`1024x1024`) | Tile `#050505` + monogram `#FFFFFF`. |
| App icon Matcha | `seporsee-app-icon-matcha.svg` (`512x512`) | `seporsee-app-icon-matcha.png` (`1024x1024`) | Tile squircle (`rx=112`) gradien Green Depth + monogram `#F8F7F1`. |
| App icon Fresh Mint | `seporsee-app-icon-freshmint.svg` (`512x512`) | `seporsee-app-icon-freshmint.png` (`1024x1024`) | Tile squircle (`rx=112`) gradien Fresh Mint (`#D4E7A4 → #2F9B76`) + monogram `#FFFFFF`. |
| Icon square Fresh Mint (full-bleed) | `seporsee-icon-freshmint.svg` (`512x512`) | `seporsee-icon-freshmint.png` (`1024x1024`) | Latar penuh persegi gradien Fresh Mint (`#D4E7A4 → #2F9B76`) tanpa padding + monogram `#FFFFFF`. |

## Ringkasan Perapian dari File Sumber

- Kontur seluruh 9 bentuk dasar (monogram `S` dan 8 huruf `seporsee`) dihaluskan ulang dari ratusan segmen kuadratik (`Q`) menjadi kurva cubic Bezier (`C`) yang kontinu sehingga mulus saat diperbesar.
- `seporsee-wordmark-cream.svg` dan `seporsee-wordmark-forest.svg` (beserta PNG-nya) dirapikan `viewBox`-nya menjadi `800x155` agar pas seperti `seporsee-wordmark.svg` tanpa ruang kosong di sisi kiri.
- Seluruh PNG dirender ulang bersih berlatar transparan tanpa artefak tepi, termasuk penambahan `seporsee-app-icon-matcha.png`.
