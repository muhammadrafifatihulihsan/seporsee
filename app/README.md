# Aplikasi Flutter `seporsee`

Aplikasi Flutter **seporsee** menyediakan pemindaian makanan dan label kemasan, Asisten Gizi AI, serta jurnal makan. Android adalah target utama untuk kamera dan Google ML Kit.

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
│   │   ├── home/              # Ringkasan dan tren gizi dari jurnal
│   │   ├── auth/              # Daftar akun (03), OTP email (04), masuk (05), ketentuan & privasi (06), validasi, dan repositori auth
│   │   ├── onboarding/        # Alur onboarding: fokus gizi (07), alergi makanan (08), dan gaya belajar (09)
│   │   ├── scan/              # Kamera, pemeriksaan foto, porsi, dan hasil analisis
│   │   ├── assistant/         # Konsultasi serta perbandingan dua foto
│   │   ├── history/           # Riwayat jurnal dan revisi hasil tersimpan
│   │   └── profile/           # Preferensi akun, alergi, dan kendali data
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
| `API_BASE_URL` | `http://127.0.0.1:8888` | URL dasar backend `api/` (gunakan `http://10.0.2.2:8888` pada emulator Android) |
| `GOOGLE_SERVER_CLIENT_ID` | Kosong | OAuth Web Client ID untuk Google Sign-In native |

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
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8888
```

## Build APK Android

The Android 1.0.1 distribution includes a combined APK and three standalone APKs, one each for ARM 32-bit, ARM 64-bit, and x86-64. Set up the Android SDK and the existing signing key. Keep the keystore and `android/key.properties` local. From `app/`, run:

```powershell
$releaseClientId = node --env-file-if-exists=../.env -p "process.env.GOOGLE_SERVER_CLIENT_ID || ''"
if (-not $releaseClientId -or -not (Test-Path android/key.properties)) { throw 'Release signing or Google client configuration is missing.' }
$releaseArgs = @('build', 'apk', '--release', '--build-name=1.0.1', '--build-number=2003',
  '--target-platform=android-arm,android-arm64,android-x64',
  '--dart-define=APP_ENV=production',
  '--dart-define=API_BASE_URL=https://api.rafitesting.cloud',
  "--dart-define=GOOGLE_SERVER_CLIENT_ID=$releaseClientId")
flutter @releaseArgs --split-per-abi --android-project-arg=force-version-code-ignoring-abi=true
flutter @releaseArgs
```

The build outputs `app-release.apk` and one `app-<abi>-release.apk` per architecture under `build/app/outputs/flutter-apk/`. All four packages use Android version code `2003` so users can switch between compatible packages without a downgrade. Verify their signatures with Android SDK `apksigner` and use the [distribution filenames](../README.md#unduh-apk-android). [Flutter Android deployment](https://docs.flutter.dev/deployment/android)

Store local production APKs and verification notes in `seporsee-build-apk/production-build/` and earlier local APKs in `seporsee-build-apk/development-build/`. Git ignores both directories. For a private build, supply the deployment origin locally through `API_BASE_URL`. The APK embeds its configured origin, so build with `https://api.rafitesting.cloud` for public distribution.
