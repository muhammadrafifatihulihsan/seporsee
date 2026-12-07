import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('id')];

  /// Nama produk resmi seporsee sesuai pedoman penulisan.
  ///
  /// In id, this message translates to:
  /// **'seporsee'**
  String get appName;

  /// Slogan singkat aplikasi pada fase persiapan awal.
  ///
  /// In id, this message translates to:
  /// **'Kenali makananmu, pahami gizimu.'**
  String get appTagline;

  /// Judul ringkas status kesiapan proyek awal.
  ///
  /// In id, this message translates to:
  /// **'Pondasi Aplikasi Siap'**
  String get setupBannerTitle;

  /// Deskripsi singkat kesiapan struktur proyek.
  ///
  /// In id, this message translates to:
  /// **'Struktur proyek Android, Web, dan penanda API sudah tersusun rapi berbasis fitur.'**
  String get setupBannerBody;

  /// Penafian edukasi gizi non-medis sesuai PRD.
  ///
  /// In id, this message translates to:
  /// **'Informasi gizi bersifat edukatif, bukan diagnosis medis.'**
  String get disclaimerNonMedical;

  /// Judul bagian daftar batas modul fitur di halaman beranda awal.
  ///
  /// In id, this message translates to:
  /// **'Daftar Modul Fitur Terdaftar'**
  String get featureModulesHeading;

  /// Label untuk menunjukkan alamat endpoint penanda API.
  ///
  /// In id, this message translates to:
  /// **'Penanda Backend API'**
  String get apiMarkerLabel;

  /// Label aksesibilitas untuk indikator pemuatan pada layar splash.
  ///
  /// In id, this message translates to:
  /// **'Memuat aplikasi seporsee'**
  String get splashLoadingStatus;

  /// Judul galat saat pemeriksaan awal atau koneksi pada layar splash gagal.
  ///
  /// In id, this message translates to:
  /// **'Gagal memuat data awal'**
  String get splashNetworkErrorTitle;

  /// Pesan panduan pemulihan ketika pemuatan awal pada layar splash mengalami gangguan jaringan.
  ///
  /// In id, this message translates to:
  /// **'Periksa koneksi internet Anda, lalu coba lagi.'**
  String get splashNetworkErrorBody;

  /// Label tombol untuk mengulang inisialisasi awal pada layar splash.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get splashRetryAction;

  /// Pesan informasi saat kredensial sesi yang tersimpan sudah kedaluwarsa.
  ///
  /// In id, this message translates to:
  /// **'Sesi Anda telah berakhir. Silakan masuk kembali.'**
  String get splashSessionExpiredNotice;

  /// Judul utama dua baris pada layar pembuka 02-getting-started.
  ///
  /// In id, this message translates to:
  /// **'Kenali Setiap\nSajian & Gizinya'**
  String get gettingStartedHeadline;

  /// Subjudul pengantar pada layar pembuka 02-getting-started.
  ///
  /// In id, this message translates to:
  /// **'Pindai hidangan atau label kemasan, pahami kandungan gizinya lewat asisten AI.'**
  String get gettingStartedSubtitle;

  /// Label tombol aksi utama pada layar pembuka 02-getting-started.
  ///
  /// In id, this message translates to:
  /// **'Mulai Sekarang'**
  String get gettingStartedCta;

  /// Tooltip dan nama aksesibel untuk tombol kembali di bagian atas layar.
  ///
  /// In id, this message translates to:
  /// **'Kembali'**
  String get backButtonTooltip;

  /// Label tab pendaftaran akun pada pengalih mode autentikasi.
  ///
  /// In id, this message translates to:
  /// **'Buat Akun'**
  String get authTabRegister;

  /// Label tab masuk akun pada pengalih mode autentikasi.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get authTabLogin;

  /// Judul utama pada layar daftar akun 03-daftar-akun.
  ///
  /// In id, this message translates to:
  /// **'Buat akun'**
  String get registerTitle;

  /// Subjudul pengantar di bawah judul Buat akun.
  ///
  /// In id, this message translates to:
  /// **'Simpan hasil pindai & atur preferensi gizimu.'**
  String get registerSubtitle;

  /// Label kolom input nama panggilan.
  ///
  /// In id, this message translates to:
  /// **'Nama panggilan'**
  String get registerNicknameLabel;

  /// Placeholder jujur untuk kolom nama panggilan.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nama panggilan'**
  String get registerNicknameHint;

  /// Label kolom input alamat email.
  ///
  /// In id, this message translates to:
  /// **'Email'**
  String get registerEmailLabel;

  /// Placeholder jujur untuk kolom alamat email.
  ///
  /// In id, this message translates to:
  /// **'nama@email.com'**
  String get registerEmailHint;

  /// Label kolom input kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi'**
  String get registerPasswordLabel;

  /// Placeholder jujur untuk kolom kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Masukkan minimal 15 karakter'**
  String get registerPasswordHint;

  /// Petunjuk kebijakan kata sandi minimal 15 karakter selaras backend.
  ///
  /// In id, this message translates to:
  /// **'Minimal 15 karakter. Frasa sandi dengan spasi diperbolehkan.'**
  String get registerPasswordHelper;

  /// Label aksesibel tombol untuk memperlihatkan isi kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan kata sandi'**
  String get registerShowPassword;

  /// Label aksesibel tombol untuk menyembunyikan isi kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan kata sandi'**
  String get registerHidePassword;

  /// Awal kalimat kotak centang persetujuan dokumen hukum.
  ///
  /// In id, this message translates to:
  /// **'Saya telah membaca dan menyetujui '**
  String get registerConsentPrefix;

  /// Teks tautan untuk membuka Syarat & Ketentuan.
  ///
  /// In id, this message translates to:
  /// **'Syarat & Ketentuan'**
  String get registerTermsLink;

  /// Kata penghubung di antara tautan Syarat & Ketentuan dan Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **' serta '**
  String get registerConsentMiddle;

  /// Teks tautan untuk membuka Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Kebijakan Privasi'**
  String get registerPrivacyLink;

  /// Label tombol aksi utama untuk mendaftar dengan email.
  ///
  /// In id, this message translates to:
  /// **'Buat Akun & Lanjut'**
  String get registerPrimaryCta;

  /// Pemisah teks antara pendaftaran email dan tombol Google.
  ///
  /// In id, this message translates to:
  /// **'atau'**
  String get registerDividerOr;

  /// Label tombol pendaftaran menggunakan akun Google.
  ///
  /// In id, this message translates to:
  /// **'Daftar dengan Google'**
  String get registerGoogleCta;

  /// Pesan validasi saat nama panggilan kosong.
  ///
  /// In id, this message translates to:
  /// **'Nama panggilan wajib diisi.'**
  String get registerNicknameRequired;

  /// Pesan validasi saat nama panggilan kurang dari 2 karakter.
  ///
  /// In id, this message translates to:
  /// **'Nama panggilan minimal 2 karakter.'**
  String get registerNicknameTooShort;

  /// Pesan validasi saat nama panggilan melebihi 60 karakter.
  ///
  /// In id, this message translates to:
  /// **'Nama panggilan maksimal 60 karakter.'**
  String get registerNicknameTooLong;

  /// Pesan validasi saat email kosong.
  ///
  /// In id, this message translates to:
  /// **'Email wajib diisi.'**
  String get registerEmailRequired;

  /// Pesan validasi saat format email tidak sesuai.
  ///
  /// In id, this message translates to:
  /// **'Format alamat email belum valid.'**
  String get registerEmailInvalid;

  /// Pesan validasi saat kata sandi kosong.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi wajib diisi.'**
  String get registerPasswordRequired;

  /// Pesan validasi saat kata sandi kurang dari 15 karakter.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi minimal 15 karakter.'**
  String get registerPasswordTooShort;

  /// Pesan validasi saat kata sandi melebihi 128 karakter.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi maksimal 128 karakter.'**
  String get registerPasswordTooLong;

  /// Pesan validasi saat pengguna belum mencentang persetujuan hukum.
  ///
  /// In id, this message translates to:
  /// **'Setujui Syarat & Ketentuan serta Kebijakan Privasi terlebih dahulu.'**
  String get registerConsentRequired;

  /// Label status pemrosesan saat pendaftaran sedang dikirim.
  ///
  /// In id, this message translates to:
  /// **'Memproses pendaftaran akun...'**
  String get registerSubmittingStatus;

  /// Judul utama pada layar verifikasi OTP email 04-verifikasi-otp-email.
  ///
  /// In id, this message translates to:
  /// **'Verifikasi email'**
  String get otpTitle;

  /// Subjudul pengantar pada layar verifikasi OTP email.
  ///
  /// In id, this message translates to:
  /// **'Masukkan kode 6 digit untuk mengaktifkan akunmu.'**
  String get otpSubtitle;

  /// Label tombol untuk mengubah alamat email tujuan OTP.
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get otpChangeEmailAction;

  /// Label di atas enam kotak masukan kode OTP.
  ///
  /// In id, this message translates to:
  /// **'Kode verifikasi (6 digit)'**
  String get otpCodeLabel;

  /// Label aksesibilitas untuk kolom masukan OTP 6 digit.
  ///
  /// In id, this message translates to:
  /// **'Masukkan 6 digit kode verifikasi email'**
  String get otpCodeSemanticLabel;

  /// Teks pengantar sebelum tombol atau hitung mundur kirim ulang OTP.
  ///
  /// In id, this message translates to:
  /// **'Belum menerima kode? '**
  String get otpResendPrompt;

  /// Teks hitung mundur sebelum kirim ulang OTP dapat ditekan.
  ///
  /// In id, this message translates to:
  /// **'Kirim ulang ({timer})'**
  String otpResendCountdown(String timer);

  /// Label tombol untuk mengirim ulang kode OTP email.
  ///
  /// In id, this message translates to:
  /// **'Kirim ulang'**
  String get otpResendAction;

  /// Pesan konfirmasi setelah kode OTP baru dikirim ulang.
  ///
  /// In id, this message translates to:
  /// **'Kode verifikasi baru telah dikirim ke {email}.'**
  String otpResentFeedback(String email);

  /// Judul banner catatan petunjuk pada layar verifikasi OTP email.
  ///
  /// In id, this message translates to:
  /// **'Cek kotak masuk atau folder spam'**
  String get otpNoteTitle;

  /// Isi banner catatan perbedaan verifikasi email OTP dan Google.
  ///
  /// In id, this message translates to:
  /// **'Daftar atau masuk lewat Google otomatis terverifikasi tanpa perlu kode OTP.'**
  String get otpNoteBody;

  /// Label tombol aksi utama untuk memverifikasi kode OTP email.
  ///
  /// In id, this message translates to:
  /// **'Verifikasi & Lanjut'**
  String get otpPrimaryCta;

  /// Label tombol alternatif untuk melanjutkan pendaftaran lewat Google.
  ///
  /// In id, this message translates to:
  /// **'Gunakan akun Google saja'**
  String get otpGoogleAlternativeCta;

  /// Pesan validasi saat kode OTP kosong atau kurang dari 6 digit.
  ///
  /// In id, this message translates to:
  /// **'Masukkan lengkap 6 digit kode verifikasi.'**
  String get otpCodeIncompleteError;

  /// Pesan validasi saat masukan OTP mengandung karakter selain angka.
  ///
  /// In id, this message translates to:
  /// **'Kode verifikasi harus terdiri dari 6 angka.'**
  String get otpCodeInvalidError;

  /// Label status aksesibilitas saat verifikasi kode OTP sedang berlangsung.
  ///
  /// In id, this message translates to:
  /// **'Memverifikasi kode email...'**
  String get otpVerifyingStatus;

  /// Label status saat pengiriman ulang kode OTP sedang berlangsung.
  ///
  /// In id, this message translates to:
  /// **'Mengirim ulang kode verifikasi...'**
  String get otpResendingStatus;

  /// Judul dialog untuk mengubah alamat email tujuan OTP.
  ///
  /// In id, this message translates to:
  /// **'Ubah alamat email'**
  String get otpChangeEmailDialogTitle;

  /// Penjelasan pada dialog ubah alamat email tujuan OTP.
  ///
  /// In id, this message translates to:
  /// **'Masukkan alamat email baru. Kode verifikasi sebelumnya akan dibatalkan dan kode baru dikirim.'**
  String get otpChangeEmailDialogBody;

  /// Label tombol batal pada dialog ubah alamat email.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get otpChangeEmailCancel;

  /// Label tombol simpan dan kirim kode baru pada dialog ubah alamat email.
  ///
  /// In id, this message translates to:
  /// **'Simpan & Kirim Kode'**
  String get otpChangeEmailSave;

  /// Pesan konfirmasi setelah alamat email tujuan OTP diubah.
  ///
  /// In id, this message translates to:
  /// **'Alamat email diperbarui ke {email}. Kode verifikasi baru telah dikirim.'**
  String otpEmailChangedFeedback(String email);

  /// Judul utama pada layar masuk akun 05-login-masuk.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get loginTitle;

  /// Subjudul pengantar pada layar masuk akun.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan catatan & preferensi gizimu.'**
  String get loginSubtitle;

  /// Placeholder jujur untuk kolom kata sandi pada layar masuk.
  ///
  /// In id, this message translates to:
  /// **'Masukkan kata sandi'**
  String get loginPasswordHint;

  /// Label tautan untuk memulihkan kata sandi yang terlupa.
  ///
  /// In id, this message translates to:
  /// **'Lupa kata sandi?'**
  String get loginForgotPasswordAction;

  /// Label tombol aksi utama untuk masuk menggunakan email dan kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get loginPrimaryCta;

  /// Label tombol untuk masuk menggunakan akun Google bawaan perangkat.
  ///
  /// In id, this message translates to:
  /// **'Masuk dengan Google'**
  String get loginGoogleCta;

  /// Baris pembuka catatan persetujuan hukum di bagian bawah layar masuk.
  ///
  /// In id, this message translates to:
  /// **'Dengan masuk, kamu menyetujui'**
  String get loginLegalNoticePrefix;

  /// Penghubung antara tautan Syarat & Ketentuan dan Kebijakan Privasi pada layar masuk.
  ///
  /// In id, this message translates to:
  /// **' & '**
  String get loginLegalNoticeSeparator;

  /// Label status aksesibilitas saat proses masuk akun sedang berjalan.
  ///
  /// In id, this message translates to:
  /// **'Memproses masuk akun...'**
  String get loginSubmittingStatus;

  /// Judul dialog permintaan pengaturan ulang kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Atur ulang kata sandi'**
  String get forgotPasswordDialogTitle;

  /// Petunjuk singkat pada dialog permintaan pengaturan ulang kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Masukkan alamat email akunmu untuk menerima tautan atau kode pengaturan ulang kata sandi.'**
  String get forgotPasswordDialogBody;

  /// Label tombol batal pada dialog lupa kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get forgotPasswordCancel;

  /// Label tombol kirim permintaan pengaturan ulang kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Kirim Instruksi'**
  String get forgotPasswordSubmit;

  /// Pesan netral setelah permintaan pengaturan ulang kata sandi tanpa membocorkan status kepemilikan email.
  ///
  /// In id, this message translates to:
  /// **'Jika alamat email terdaftar, instruksi pengaturan ulang kata sandi telah dikirim. Periksa kotak masuk atau folder spam.'**
  String get forgotPasswordNeutralFeedback;

  /// Judul utama pada halaman dokumen hukum 06-syarat-ketentuan-dan-privasi.
  ///
  /// In id, this message translates to:
  /// **'Ketentuan & Privasi'**
  String get legalPageTitle;

  /// Keterangan tanggal berlaku dokumen Syarat & Ketentuan dan Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Berlaku sejak 5 Desember 2026'**
  String get legalEffectiveDate;

  /// Judul bagian pertama untuk Syarat & Ketentuan.
  ///
  /// In id, this message translates to:
  /// **'Syarat & Ketentuan'**
  String get legalTermsSectionTitle;

  /// Judul klausul 01 pada bagian Syarat & Ketentuan.
  ///
  /// In id, this message translates to:
  /// **'Edukasi gizi, bukan saran medis'**
  String get legalTermsClause1Title;

  /// Isi klausul 01 pada bagian Syarat & Ketentuan.
  ///
  /// In id, this message translates to:
  /// **'Informasi dari pindai dan Asisten AI bersifat edukatif, bukan diagnosis medis maupun saran dokter.'**
  String get legalTermsClause1Body;

  /// Judul klausul 02 pada bagian Syarat & Ketentuan.
  ///
  /// In id, this message translates to:
  /// **'Estimasi foto & periksa ulang label'**
  String get legalTermsClause2Title;

  /// Isi klausul 02 pada bagian Syarat & Ketentuan.
  ///
  /// In id, this message translates to:
  /// **'Nilai gizi dari foto adalah perkiraan. Periksa kembali porsi dan hasil baca label kemasan sebelum disimpan.'**
  String get legalTermsClause2Body;

  /// Judul klausul 03 pada bagian Syarat & Ketentuan.
  ///
  /// In id, this message translates to:
  /// **'Batas alergi & penggunaan akun'**
  String get legalTermsClause3Title;

  /// Isi klausul 03 pada bagian Syarat & Ketentuan.
  ///
  /// In id, this message translates to:
  /// **'Foto tidak menjamin bebas alergen tersembunyi. Jaga kerahasiaan akun serta gunakan layanan dengan bijak.'**
  String get legalTermsClause3Body;

  /// Judul bagian kedua untuk Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Kebijakan Privasi'**
  String get legalPrivacySectionTitle;

  /// Judul klausul 01 pada bagian Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Data yang kami kumpulkan'**
  String get legalPrivacyClause1Title;

  /// Isi klausul 01 pada bagian Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Nama, email, foto makanan yang dipindai, riwayat makan, serta preferensi & daftar alergi yang kamu pilih sendiri.'**
  String get legalPrivacyClause1Body;

  /// Judul klausul 02 pada bagian Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Cara data dipakai & dilindungi'**
  String get legalPrivacyClause2Title;

  /// Isi klausul 02 pada bagian Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Data dipakai untuk menampilkan hasil pindai & saran AI. Audio hanya diproses sementara dan tidak disimpan.'**
  String get legalPrivacyClause2Body;

  /// Judul klausul 03 pada bagian Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Hak akses, ubah & hapus penuh'**
  String get legalPrivacyClause3Title;

  /// Isi klausul 03 pada bagian Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Kamu berhak melihat, mengubah, atau menghapus foto, riwayat, alergi, dan seluruh akun kapan saja di Profil.'**
  String get legalPrivacyClause3Body;

  /// Catatan hukum penutup pada halaman Ketentuan & Privasi.
  ///
  /// In id, this message translates to:
  /// **'Penggunaan layanan tunduk pada hukum Indonesia.'**
  String get legalFooterNote;

  /// Penanda langkah saat ini pada header onboarding.
  ///
  /// In id, this message translates to:
  /// **'Langkah {current} dari {total}'**
  String onboardingStepCounter(int current, int total);

  /// Tombol lewati pada header halaman onboarding.
  ///
  /// In id, this message translates to:
  /// **'Lewati'**
  String get onboardingSkipAction;

  /// Tombol utama Lanjut pada onboarding fokus dan alergi.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get onboardingNextAction;

  /// Label langkah 1 pada stepper onboarding.
  ///
  /// In id, this message translates to:
  /// **'Fokus'**
  String get onboardingStepFocus;

  /// Label langkah 2 pada stepper onboarding.
  ///
  /// In id, this message translates to:
  /// **'Alergi'**
  String get onboardingStepAllergy;

  /// Label langkah 3 pada stepper onboarding.
  ///
  /// In id, this message translates to:
  /// **'Gaya'**
  String get onboardingStepStyle;

  /// Judul pertanyaan utama pada halaman onboarding 07-onboarding-1-fokus.
  ///
  /// In id, this message translates to:
  /// **'Apa fokus gizimu\nsaat ini?'**
  String get onboardingFocusTitle;

  /// Subjudul pengantar pada halaman onboarding fokus.
  ///
  /// In id, this message translates to:
  /// **'Pilih satu atau lebih agar beranda & jawaban Asisten AI langsung relevan.'**
  String get onboardingFocusSubtitle;

  /// Judul pilihan fokus gizi harian.
  ///
  /// In id, this message translates to:
  /// **'Kenali kandungan gizi harian'**
  String get onboardingFocusDailyTitle;

  /// Subjudul pilihan fokus gizi harian.
  ///
  /// In id, this message translates to:
  /// **'Pahami energi, protein, karbo & serat harian.'**
  String get onboardingFocusDailySubtitle;

  /// Judul pilihan fokus label kemasan.
  ///
  /// In id, this message translates to:
  /// **'Bandingkan olahan & label kemasan'**
  String get onboardingFocusLabelTitle;

  /// Subjudul pilihan fokus label kemasan.
  ///
  /// In id, this message translates to:
  /// **'Cek gula, garam & lemak pada kemasan.'**
  String get onboardingFocusLabelSubtitle;

  /// Judul pilihan fokus makanan lokal Nusantara.
  ///
  /// In id, this message translates to:
  /// **'Pelajari makanan lokal Indonesia'**
  String get onboardingFocusLocalTitle;

  /// Subjudul pilihan fokus makanan lokal Nusantara.
  ///
  /// In id, this message translates to:
  /// **'Kenali gizi aneka hidangan khas Nusantara.'**
  String get onboardingFocusLocalSubtitle;

  /// Judul pilihan fokus jurnal makan harian.
  ///
  /// In id, this message translates to:
  /// **'Catat kebiasaan makan harian'**
  String get onboardingFocusJournalTitle;

  /// Subjudul pilihan fokus jurnal makan harian.
  ///
  /// In id, this message translates to:
  /// **'Jurnal ringan tanpa tekanan diet ketat.'**
  String get onboardingFocusJournalSubtitle;

  /// Judul pertanyaan utama pada halaman onboarding 08-onboarding-2-alergi.
  ///
  /// In id, this message translates to:
  /// **'Apakah kamu punya\nalergi makanan?'**
  String get onboardingAllergyTitle;

  /// Subjudul pengantar pada halaman onboarding alergi makanan.
  ///
  /// In id, this message translates to:
  /// **'Asisten AI akan memberi tanda jika ada bahan pemicu saat memberi saran makanan.'**
  String get onboardingAllergySubtitle;

  /// Label di atas kelompok chip pilihan alergi makanan.
  ///
  /// In id, this message translates to:
  /// **'Pilih bahan yang perlu dihindari'**
  String get onboardingAllergyChipsHeading;

  /// Pilihan chip Tidak ada alergi makanan.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada'**
  String get onboardingAllergyNone;

  /// Pilihan chip untuk membuka masukan alergi tulis sendiri.
  ///
  /// In id, this message translates to:
  /// **'+ Lainnya'**
  String get onboardingAllergyOther;

  /// Judul kolom input alergi kustom.
  ///
  /// In id, this message translates to:
  /// **'Tambah alergi lainnya'**
  String get onboardingAllergyCustomLabel;

  /// Placeholder kolom input alergi kustom.
  ///
  /// In id, this message translates to:
  /// **'Ketik bahan alergi...'**
  String get onboardingAllergyCustomHint;

  /// Label tombol untuk menambahkan alergi kustom ke daftar.
  ///
  /// In id, this message translates to:
  /// **'+ Tambah'**
  String get onboardingAllergyCustomAdd;

  /// Pesan validasi saat masukan alergi kustom masih kosong.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nama bahan alergi terlebih dahulu.'**
  String get onboardingAllergyCustomEmptyError;

  /// Pesan validasi saat nama alergi kustom melebihi 40 karakter.
  ///
  /// In id, this message translates to:
  /// **'Nama bahan alergi maksimal 40 karakter.'**
  String get onboardingAllergyCustomTooLongError;

  /// Pesan validasi saat bahan alergi sudah pernah ditambahkan.
  ///
  /// In id, this message translates to:
  /// **'Bahan alergi tersebut sudah ada di daftar.'**
  String get onboardingAllergyCustomDuplicateError;

  /// Tooltip aksesibel tombol hapus pada badge alergi kustom.
  ///
  /// In id, this message translates to:
  /// **'Hapus {allergen}'**
  String onboardingAllergyRemoveTooltip(String allergen);

  /// Judul banner catatan keamanan alergen pada onboarding alergi.
  ///
  /// In id, this message translates to:
  /// **'Tetap cek bahan secara langsung'**
  String get onboardingAllergySafetyTitle;

  /// Isi banner catatan keamanan alergen pada onboarding alergi.
  ///
  /// In id, this message translates to:
  /// **'Foto tidak selalu mendeteksi bumbu atau bahan tersembunyi di dalam makanan.'**
  String get onboardingAllergySafetyBody;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
