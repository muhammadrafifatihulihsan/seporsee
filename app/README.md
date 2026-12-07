# Aplikasi Flutter `seporsee`

Pondasi awal aplikasi klien resmi **seporsee** untuk target **Android** dan **Web** dengan arsitektur *Feature-First Clean Architecture*.

Untuk integrasi prototipe Android, lihat [kontrak backend](../docs/engineering/backend/README.md), [login Google dan email OTP](../docs/engineering/backend/auth.md), serta [sinkronisasi dan retensi foto](../docs/engineering/backend/storage.md).

## Target platform

- **Android:** `id.seporsee.app` (`android/app/build.gradle.kts`, Kotlin entrypoint `MainActivity.kt`)
- **Web:** Konfigurasi SPA (`web/index.html` berbahasa `id`, `web/manifest.json`, dan *path URL strategy*)

## Struktur direktori

```text
app/
├── assets/
│   ├── brand/                 # Ikon aplikasi Fresh Mint dan wordmark Ink Green resmi
│   ├── fonts/                 # Fon Plus Jakarta Sans beserta lisensi OFL
│   └── illustrations/         # Aset ilustrasi layar pembuka (getting-started-hero.png)
├── lib/
│   ├── app/                   # Konfigurasi aplikasi akar, bootstrap, dan GoRouter
│   ├── core/                  # Utilitas lintas fitur (konfigurasi, galat, tema, jaringan)
│   │   ├── config/            # Pembacaan --dart-define (AppEnv)
│   │   ├── constants/         # Konstanta produk dan zona waktu Asia/Jakarta
│   │   ├── error/             # AppException dan pembungkus tipe aman Result<T>
│   │   ├── network/           # Konstanta jalur endpoint selaras backend api/
│   │   ├── theme/             # Palet Warm Lime–Mint, gradien, tipografi, dan ThemeData Material 3
│   │   ├── utils/             # Deskriptor modul fitur terdaftar
│   │   └── widgets/           # Komponen UI lintas fitur (identitas merek dan ikon Flex Duo)
│   ├── features/              # Modul fitur terisolasi per batas domain
│   │   ├── splash/            # Layar pembuka resmi (01-splash-screen) dan alur inisialisasi
│   │   ├── getting_started/   # Layar pembuka editorial (02-getting-started) dan CTA mulai
│   │   ├── home/              # Irisan vertikal awal penampil status fondasi
│   │   ├── auth/              # Daftar akun (03), OTP email (04), masuk (05), ketentuan & privasi (06), validasi, dan repositori auth
│   │   ├── onboarding/        # Alur onboarding: fokus gizi (07), alergi makanan (08), dan gaya belajar (09)
│   │   ├── scan/              # Struktur awal data/domain/presentation
│   │   ├── assistant/         # Struktur awal data/domain/presentation
│   │   ├── history/           # Struktur awal data/domain/presentation
│   │   └── profile/           # Struktur awal data/domain/presentation
│   ├── l10n/                  # Berkas ARB bahasa Indonesia dan hasil generator l10n
│   └── main.dart              # Titik masuk tipis memanggil bootstrap()
└── test/                      # Unit test dan widget test
```

## Ketergantungan utama

- `flutter_riverpod` (`^3.5.0`) untuk manajemen state dan injeksi dependensi deklaratif.
- `go_router` (`^18.1.5`) untuk navigasi deklaratif Android dan Web.
- `flutter_localizations` + `intl` (`^0.20.3`) untuk lokalisasi `id-ID`.
- `flutter_web_plugins` untuk dukungan URL bersih pada target Web.

## Konfigurasi lingkungan (`--dart-define`)

| Kunci | Bawaan | Keterangan |
| --- | --- | --- |
| `APP_ENV` | `development` | Nama lingkungan eksekusi aplikasi |
| `API_BASE_URL` | `http://127.0.0.1:3000` | URL dasar penanda backend `api/` (gunakan `http://10.0.2.2:3000` pada emulator Android) |

## Perintah pengembangan & verifikasi

Jalankan seluruh perintah berikut dari direktori `app/`:

```powershell
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
flutter build web
```

Untuk menjalankan pada emulator/perangkat Android dengan override alamat API lokal:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```
