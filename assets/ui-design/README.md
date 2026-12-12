# Desain UI/UX Aplikasi Android seporsee (SVG Sliceable)

Direktori ini menyimpan desain layar dan komponen aplikasi Android **seporsee** secara lengkap (`00`–`17`) dalam format **SVG terstruktur** yang siap di-import dan di-slice di **Figma** maupun **FigCraft** (seluruh komponen memakai grup `<g id="...">` terpisah, bentuk vektor murni, dan elemen `<text>` hidup tanpa `<foreignObject>` atau `<filter>` raster).

Lihat [tangkapan layar aplikasi](../../README.md#antarmuka-aplikasi) untuk tampilan Beranda, hasil estimasi hidangan, dan label kemasan pada build Flutter.

## Spektrum Warna, Gradien & Sistem Ikon

- **Latar & Permukaan:** Alabaster bersih (`#FAFBF7`), permukaan kartu murni (`#FFFFFF`), aksen hangat *Warm Lime Mist* (`#F4F8E4`), dan *Sage Mint Soft* (`#E5F4EC`) secara konsisten termasuk layar kamera scan.
- **Spektrum Gradien Logo Resmi (`freshMintGradient`):** Transisi kuning-lime hangat (`#D4E7A4`, `0%`) -> sage mint (`#8CCBA7`, `48%`) -> emerald (`#2F9B76`, `100%`) dipakai pada ikon resmi, *spline trend area*, kartu sorotan, dan aksen sekunder.
- **Tombol CTA Primer & Hero Botanis:** Tombol primer memakai *Deep Botanical Forest* (`#1E624B -> #124333`, kontras teks `#FFFFFF` `7.23:1–11.19:1` WCAG AAA), sedangkan kartu hero Beranda memakai *Botanical Depth Gradient* (`#458062 -> #24543D`) dengan cincin cahaya lime ter-clip rapi.
- **Tipografi, Ikon & Safe Area:** Tipografi tetap **Plus Jakarta Sans** (**SIL OFL 1.1**), **24 ikon Flex Duo** dengan ikon *Assistant* chat-bubble bergaris bersih dan *Scan* reticle monokrom berukuran proporsional, **Edge-to-Edge Safe Area** (`48dp` atas & `34dp` gestur bawah tanpa status bar palsu), verifikasi kontras **WCAG 2.1 AA**, serta Bahasa Indonesia alami (`id-ID`, `Asia/Jakarta`).

## Struktur Folder

- `svg/` — File master desain per halaman (`00`–`17`) siap slice di Figma/FigCraft; seluruh SVG sudah menyematkan `@font-face` `Plus Jakarta Sans` serta aset foto/ilustrasi resmi dari `assets/illustrations/` secara langsung (`02`, `12`, `13`, `16`, `17`) agar identik dengan hasil render `preview/`.
- `preview/` — Render PNG resolusi tinggi langsung dari masing-masing file `svg/` (`00`–`17`).
- `fonts/` — Bundel font resmi `PlusJakartaSans[wght].ttf` beserta teks lisensi `OFL.txt` (**SIL Open Font License 1.1**).
- [Aset ilustrasi & foto fixture](../illustrations/README.md) — Ilustrasi *Getting Started*, kamera scan makanan realistis, PP kucing profil, dan foto kemasan/lauk sintetis.

## Aturan Bottom Navigation

- **Jumlah Tab Ganjil (5 Tab — Beranda, Asisten, Scan, Riwayat, Profil):** Tombol **Scan** berada di tengah dengan tombol *Deep Botanical Forest* bersih dan hairline ring fokus emerald saat aktif (**tanpa badge teks "Scan"**). Tab non-tengah menampilkan ikon berukuran jelas dan memunculkan **Ikon + Teks** di dalam pill saat diklik/aktif.
- **Jumlah Tab Genap (4 Tab):** Bentuk dock datar tanpa tonjolan tengah. Hanya tab yang diklik/aktif yang memunculkan **Ikon + Teks** di dalam pill; tab lainnya menampilkan ikon saja.

## Peta Lengkap Alur Layar (00–17)

### Sistem Desain & Komponen
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/00-design-system-and-components.svg` | `1440x1920` | Palet *Warm Lime-Mint* & gradien botanis teraudit WCAG AA, brand header resmi, 5 state navbar ganjil + 2 state navbar genap, **24 ikon Flex Duo** dengan ikon *Assistant* & *Scan* terbaru, komponen form, OTP, visualisasi gizi, & peta alur `01`–`17`. |

### Tahap 1 — Splash, Getting Started, Auth, OTP Email, Ketentuan & Onboarding
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/01-splash-screen.svg` | `390x844` | **Splash Screen (Utuh):** latar gradasi Light Mint lembut, App Icon & Wordmark resmi `seporsee`, slogan **`Kenali makananmu, pahami gizimu.`**, dan loading bar minimalis dalam Safe Area bawah. |
| `svg/02-getting-started.svg` | `390x844` | **Getting Started (Halaman Pembuka):** kanvas *full-bleed* ilustrasi kuliner & alam bernuansa kuning-lime/mint, logo & wordmark vektor murni `seporsee`, headline `Kenali Setiap Sajian & Gizinya`, serta tombol mengambang tunggal `Mulai Sekarang` menuju alur **Buat Akun / Masuk (`03`–`05`)**. |
| `svg/03-daftar-akun.svg` | `390x844` | **Daftar Akun (`Register`):** input `50px` berikon Flex Duo (`Nama panggilan`, `Email`, `Kata sandi`), persetujuan **Syarat & Ketentuan** & **Kebijakan Privasi (`06`)**, CTA `Buat Akun & Lanjut` menuju **OTP 6 digit (`04`)**, & tombol `Daftar dengan Google` yang langsung terverifikasi tanpa OTP. |
| `svg/04-verifikasi-otp-email.svg` | `390x844` | **Verifikasi OTP Email (6 Digit):** khusus pendaftaran via email & kata sandi; menampilkan email tujuan (`Ubah`), 6 kotak input kode OTP fokus mint, hitung mundur kirim ulang, catatan Google bebas OTP, & CTA `Verifikasi & Lanjut` menuju Onboarding. |
| `svg/05-login-masuk.svg` | `390x844` | **Masuk (`Login`):** switcher `Buat Akun \| Masuk`, input `Email` & `Kata sandi`, `Lupa kata sandi?`, `Masuk`, `Masuk dengan Google` (tanpa OTP), serta tautan ketentuan hukum -> `06`. |
| `svg/06-syarat-ketentuan-dan-privasi.svg` | `390x844` | **Ketentuan & Privasi:** header `< Kembali` bersih, menampilkan **isi lengkap Syarat & Ketentuan** serta **Kebijakan Privasi** sekaligus dalam satu halaman. |
| `svg/07-onboarding-1-fokus.svg` | `390x844` | **Onboarding 1/3 — Fokus Tujuan:** stepper `1—2—3`, empat kartu pilihan berbahasa sederhana & tombol `Lanjut`. |
| `svg/08-onboarding-2-alergi.svg` | `390x844` | **Onboarding 2/3 — Alergi Makanan:** chip multi-pilih alergen sehari-hari + **`+ Lainnya`** dengan input tulis-sendiri, catatan keamanan foto, & `Lanjut`. |
| `svg/09-onboarding-3-gaya-belajar.svg` | `390x844` | **Onboarding 3/3 — Gaya Penjelasan & Jurnal:** pilihan gaya penjelasan AI (`Ringkas & mudah dipahami` vs `Detail & lengkap`), toggle ringkasan Beranda, & CTA `Mulai Gunakan seporsee` -> **Beranda (`10`)**. |

### Tahap 2 — Beranda, Asisten AI & Alur Scan Otomatis
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/10-beranda.svg` | `390x844` | **Beranda:** header logo & wordmark resmi `seporsee`, kartu hero *Botanical Depth* (`~735 kkal`, makro, CTA `Scan Makanan` & `Galeri`), kartu cepat **Asisten Gizi AI** & **Label Gizi Kemasan**, grafik spline **`Tren energi mingguan`**, sajian terbaru, & navbar 5 tab baru. |
| `svg/11-asisten.svg` | `390x844` | **Asisten Gizi AI:** chat room terpadu bersih (tanpa badge topik atas dan tanpa tombol jam/`+` di kanan atas); ikon pemilih mode (**Bandingkan makanan** / **Konsultasi tanya biasa**) tepat di samping kamera pada bar input chat. |
| `svg/12-scan-kamera.svg` | `390x844` | **Scan Kamera & Galeri:** konsisten bertema *Warm Alabaster & Fresh Lime-Mint* dengan bidikan makanan realistis di viewfinder, bounding box fokus + status **Deteksi otomatis aktif** (makanan vs label gizi OCR + regex), tombol `Galeri` & `Jepret`, serta navbar aktif tanpa teks `"Scan"`. |
| `svg/13-scan-konfirmasi-porsi.svg` | `390x844` | **Detail Makanan & Porsi (1 Halaman Sebelum AI):** foto makanan asli terdeteksi, **Ukuran porsi**, **Cara pengolahan**, kotak **Deskripsi tambahan** berfitur mikrofon dikte suara sebelum dikirim ke AI. |
| `svg/14-scan-hasil-estimasi.svg` | `390x844` | **Hasil Analisis AI:** *radial tick gauge* (`~540 kkal`), **dot-matrix makro**, *Serat pangan* & *Natrium*, sumber TKPI Kemenkes RI, `Tanya AI tentang makanan ini`, & tombol **`+ Tambahkan ke Jurnal`**. |
| `svg/15-scan-label-gizi.svg` | `390x844` | **Hasil Label Gizi (OCR):** terdeteksi otomatis via OCR Flutter + regex, banner koreksi OCR, tabel nilai gizi editable, ringkasan 1 kemasan penuh, `Konfirmasi dan Tanya AI`, & **`+ Tambahkan ke Jurnal`**. |

### Tahap 3 — Riwayat Jurnal & Profil
| File | Ukuran | Cakupan |
| --- | --- | --- |
| `svg/16-riwayat.svg` | `390x844` | **Riwayat Jurnal:** daftar *vertical timeline* makanan tersimpan di jurnal lengkap dengan **thumbnail foto asli yang dapat diklik/diperbesar** (ikon zoom di sudut) dan tombol **`Lihat hasil analisis`** + **`Tanya AI`**. |
| `svg/17-profil.svg` | `390x844` | **Profil Saya:** kartu identitas dengan **avatar PP kucing lucu**, nama, email, edit profil, **Alergi makanan**, **Preferensi saya**, menu daftar ringkas (*Syarat & Ketentuan dan Privasi*, *Kelola foto & data tersimpan*, *Keluar dari akun*), serta `Hapus Akun & Data`. |
