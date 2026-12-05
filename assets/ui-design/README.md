# Desain UI/UX Aplikasi Android seporsee (SVG Sliceable)

Direktori ini menyimpan desain layar dan komponen aplikasi Android **seporsee** secara lengkap (`00`–`16`) dalam format **SVG terstruktur** yang siap di-import dan di-slice di **Figma** maupun **FigCraft** (seluruh komponen memakai grup `<g id="...">` terpisah, bentuk vektor murni, dan elemen `<text>` hidup tanpa `<foreignObject>` atau `<filter>` raster).

## Spektrum Warna, Gradien & Sistem Ikon

- **Latar & Permukaan:** Alabaster bersih (`#FAFBF7`), permukaan kartu murni (`#FFFFFF`), aksen hangat *Warm Lime Mist* (`#F4F8E4`), dan *Sage Mint Soft* (`#E5F4EC`).
- **Spektrum Gradien Logo Resmi (`freshMintGradient`):** Transisi kuning-lime hangat (`#D4E7A4`, `0%`) -> sage mint (`#8CCBA7`, `48%`) -> emerald (`#2F9B76`, `100%`) dipakai pada ikon resmi, *spline trend area*, kartu sorotan, dan aksen sekunder.
- **Tombol CTA Primer & Hero Botanis:** Tombol primer memakai *Deep Botanical Forest* (`#1E624B -> #124333`, kontras teks `#FFFFFF` `7.23:1–11.19:1` WCAG AAA), sedangkan kartu hero Beranda memakai *Botanical Depth Gradient* (`#458062 -> #24543D`) dengan cincin cahaya lime ter-clip rapi.
- **Tipografi, Ikon & Safe Area:** Tipografi tetap **Plus Jakarta Sans** (**SIL OFL 1.1**), **24 ikon Flex Duo** dengan *stroke* `1.95px` terukur (`22px–26px` efektif), **Edge-to-Edge Safe Area** (`48dp` atas & `34dp` gestur bawah tanpa status bar palsu), verifikasi kontras **WCAG 2.1 AA**, serta Bahasa Indonesia alami (`id-ID`, `Asia/Jakarta`).

## Struktur Folder

- `svg/` — File master desain vektor murni per halaman (`00`–`16`) siap slice di Figma/FigCraft.
- `preview/` — Render PNG resolusi tinggi memakai `Plus Jakarta Sans` ter-embed (`02-getting-started.png` memadukan overlay tipografi & tombol ke `assets/illustrations/getting-started-hero.png` via komposisi transparan).
- `fonts/` — Bundel font resmi `PlusJakartaSans[wght].ttf` beserta teks lisensi `OFL.txt` (**SIL Open Font License 1.1**).
- [Aset ilustrasi & foto fixture](../illustrations/README.md) — Ilustrasi *Getting Started* (`getting-started-hero.png`) serta foto makanan dan kemasan sintetis.

## Aturan Bottom Navigation

- **Jumlah Tab Ganjil (5 Tab — Beranda, Asisten, Scan, Riwayat, Profil):** Tombol **Scan** berada di tengah dengan siluet dock menonjol ke atas beraksen *Deep Botanical Forest*. Tab non-tengah yang tidak aktif hanya menampilkan ikon; ketika diklik/aktif, pill lime-mint memanjang menampilkan **Ikon + Teks**.
- **Jumlah Tab Genap (4 Tab):** Bentuk dock datar tanpa tonjolan tengah. Hanya tab yang diklik/aktif yang memunculkan **Ikon + Teks** di dalam pill; tab lainnya menampilkan ikon saja.

## Peta Lengkap Alur Layar (00–16)

### Sistem Desain & Komponen
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/00-design-system-and-components.svg` | `1440x1920` | Palet *Warm Lime-Mint* & gradien botanis teraudit WCAG AA, brand header resmi (`seporsee-app-icon-freshmint` & `seporsee-wordmark-forest`), 5 state navbar ganjil + 2 state navbar genap, **24 ikon Flex Duo**, input form `50px`, `mombo_stepper`, kartu pilihan personalisasi, **radial tick gauge**, **dot-matrix makro**, dialog risiko tinggi, toast Urungkan, & peta alur lengkap `01`–`16`. |

### Tahap 1 — Splash, Getting Started, Auth, Ketentuan Hukum & Onboarding Personalisasi
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/01-splash-screen.svg` | `390x844` | **Splash Screen (Utuh):** latar gradasi Light Mint lembut, App Icon & Wordmark resmi `seporsee`, slogan **`Kenali makananmu, pahami gizimu.`**, dan loading bar minimalis dalam Safe Area bawah. |
| `svg/02-getting-started.svg` | `390x844` | **Getting Started (Halaman Pembuka):** kanvas *full-bleed* ilustrasi kuliner & alam bernuansa kuning-lime/mint, logo & wordmark vektor murni `seporsee`, headline `Kenali Setiap Sajian & Gizinya`, serta tombol mengambang tunggal `Mulai Sekarang` menuju alur **Buat Akun / Masuk (`03`–`04`)**. |
| `svg/03-daftar-akun.svg` | `390x844` | **Daftar Akun (`Register`):** header *lockup* `seporsee` + tombol kembali, switcher segmen `Buat Akun \| Masuk`, input `50px` berikon Flex Duo (`Nama panggilan`, `Email`, `Kata sandi`), kotak centang dengan tautan **Syarat & Ketentuan** & **Kebijakan Privasi (`05`)**, CTA `Buat Akun & Lanjut` -> **Onboarding (`06`–`08`)**, & Google. |
| `svg/04-login-masuk.svg` | `390x844` | **Masuk (`Login`):** header *lockup* `seporsee` seragam, switcher segmen `Buat Akun \| Masuk`, input berikon `Email` & `Kata sandi`, `Lupa kata sandi?`, CTA `Masuk`, `Masuk dengan Google`, serta tautan **Syarat & Ketentuan** & **Kebijakan Privasi** -> `05`. |
| `svg/05-syarat-ketentuan-dan-privasi.svg` | `390x844` | **Ketentuan & Privasi:** header `< Kembali` bersih tanpa badge regulasi, menampilkan **isi lengkap Syarat & Ketentuan** (edukasi non-medis, estimasi foto/OCR, batas alergi & akun) dan **Kebijakan Privasi** (data dikumpulkan, perlindungan & suara sementara, hak akses/ubah/hapus penuh di Profil) sekaligus dalam satu halaman tanpa footer redundan. |
| `svg/06-onboarding-1-fokus.svg` | `390x844` | **Onboarding 1/3 — Fokus Tujuan:** stepper `1—2—3`, *"Apa fokus gizimu saat ini?"* dengan 4 kartu pilihan berbahasa sehari-hari yang mudah dipahami (tanpa jargon teknis) & tombol `Lanjut`. |
| `svg/07-onboarding-2-alergi.svg` | `390x844` | **Onboarding 2/3 — Alergi Makanan:** pertanyaan *"Apakah kamu punya alergi makanan?"*, chip multi-pilih alergen sehari-hari + **`+ Lainnya`** aktif yang memunculkan input & badge tulis-sendiri (`Wijen`, `Seledri`), catatan keamanan foto sederhana, & tombol `Lanjut`. |
| `svg/08-onboarding-3-gaya-belajar.svg` | `390x844` | **Onboarding 3/3 — Gaya Belajar & Jurnal:** pilihan gaya penjelasan AI (`Ringkas & mudah dipahami` vs `Detail & lengkap`), toggle jurnal makan harian, & CTA `Mulai Gunakan seporsee` menuju **Beranda (`09`)**. |

### Tahap 2 — Beranda, Asisten AI & Alur Scan Otomatis
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/09-beranda.svg` | `390x844` | **Beranda:** header logo & wordmark resmi `seporsee` (bersih tanpa tombol Voice Mode maupun avatar profil atas), kartu hero *Botanical Depth* (`~735 kkal`, makro, CTA `Scan Makanan` & `Galeri`), dua kartu fitur cepat (`Asisten Gizi AI` & `Label Gizi Kemasan`), grafik spline **`Tren energi mingguan`**, kartu sajian terbaru, & navbar 5 tab. |
| `svg/10-asisten.svg` | `390x844` | **Asisten Gizi AI:** chip topik, tabel perbandingan Tempe Goreng vs Rebus per 100 g, catatan alergi & edukasi, sumber TKPI Kemenkes RI, serta composer chat teks & gambar. |
| `svg/11-scan-kamera.svg` | `390x844` | **Scan Kamera & Galeri:** langsung mengarah ke kamera dan galeri dengan indikator **Deteksi otomatis aktif** (membedakan objek makanan untuk diteruskan ke AI vs teks label gizi via OCR Flutter + regex), tanpa tab mode maupun input manual. |
| `svg/12-scan-konfirmasi-porsi.svg` | `390x844` | **Detail Makanan & Porsi (1 Halaman Sebelum AI):** foto terdeteksi, pilihan **Ukuran porsi** & **Cara pengolahan**, form **Deskripsi tambahan** opsional berfitur **ikon mikrofon dikte suara** (untuk memudahkan pengguna jika malas mengetik) sebelum dikirim ke LLM lewat `Analisis dengan AI`. |
| `svg/13-scan-hasil-estimasi.svg` | `390x844` | **Hasil Analisis AI:** *radial tick gauge* (`~540 kkal`, rentang `490–595 kkal`), **dot-matrix makro** 3 kolom (`Karbo`, `Lemak`, `Protein`), 2 kartu metrik (*Serat pangan* & *Natrium*), sumber TKPI Kemenkes RI, `Tanya AI tentang makanan ini`, & tombol **`+ Tambahkan ke Jurnal`**. |
| `svg/14-scan-label-gizi.svg` | `390x844` | **Hasil Label Gizi (OCR):** terdeteksi otomatis lewat OCR Flutter + regex kata kunci nilai gizi, banner kuning verifikasi OCR, tabel nilai gizi editable, ringkasan 1 kemasan penuh, `Konfirmasi dan Tanya AI`, & **`+ Tambahkan ke Jurnal`**. |

### Tahap 3 — Riwayat Jurnal & Profil Sederhana
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/15-riwayat.svg` | `390x844` | **Riwayat Jurnal:** menampilkan langsung daftar *vertical timeline* makanan yang telah ditambahkan ke jurnal (tanpa filter tab maupun kartu ringkasan harian), lengkap dengan badge waktu makan & tombol `Tanya AI` / `Detail`. |
| `svg/16-profil.svg` | `390x844` | **Profil Saya:** kartu identitas bersih (Avatar, Nama, Email, Edit), **Alergi makanan** tanpa intoleransi maupun teks teknis, **Preferensi saya**, menu daftar ringkas (*Syarat & Ketentuan dan Privasi*, *Kelola foto & data tersimpan*, *Keluar dari akun*), serta `Hapus Akun & Data`. |
