// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'seporsee';

  @override
  String get appTagline => 'Kenali makananmu, pahami gizimu.';

  @override
  String get setupBannerTitle => 'Pondasi Aplikasi Siap';

  @override
  String get setupBannerBody =>
      'Struktur proyek Android, Web, dan penanda API sudah tersusun rapi berbasis fitur.';

  @override
  String get disclaimerNonMedical => 'Informasi gizi bersifat edukatif, bukan diagnosis medis.';

  @override
  String get featureModulesHeading => 'Daftar Modul Fitur Terdaftar';

  @override
  String get apiMarkerLabel => 'Penanda Backend API';

  @override
  String get splashLoadingStatus => 'Memuat aplikasi seporsee';

  @override
  String get splashNetworkErrorTitle => 'Gagal memuat data awal';

  @override
  String get splashNetworkErrorBody => 'Periksa koneksi internet Anda, lalu coba lagi.';

  @override
  String get splashRetryAction => 'Coba lagi';

  @override
  String get splashSessionExpiredNotice => 'Sesi Anda telah berakhir. Silakan masuk kembali.';

  @override
  String get gettingStartedHeadline => 'Kenali Setiap\nSajian & Gizinya';

  @override
  String get gettingStartedSubtitle =>
      'Pindai hidangan atau label kemasan, pahami kandungan gizinya lewat asisten AI.';

  @override
  String get gettingStartedCta => 'Mulai Sekarang';

  @override
  String get backButtonTooltip => 'Kembali';

  @override
  String get authTabRegister => 'Buat Akun';

  @override
  String get authTabLogin => 'Masuk';

  @override
  String get registerTitle => 'Buat akun';

  @override
  String get registerSubtitle => 'Simpan hasil pindai & atur preferensi gizimu.';

  @override
  String get registerNicknameLabel => 'Nama panggilan';

  @override
  String get registerNicknameHint => 'Masukkan nama panggilan';

  @override
  String get registerEmailLabel => 'Email';

  @override
  String get registerEmailHint => 'nama@email.com';

  @override
  String get registerPasswordLabel => 'Kata sandi';

  @override
  String get registerPasswordHint => 'Masukkan minimal 15 karakter';

  @override
  String get registerPasswordHelper =>
      'Minimal 15 karakter. Frasa sandi dengan spasi diperbolehkan.';

  @override
  String get registerShowPassword => 'Tampilkan kata sandi';

  @override
  String get registerHidePassword => 'Sembunyikan kata sandi';

  @override
  String get registerConsentPrefix => 'Saya telah membaca dan menyetujui ';

  @override
  String get registerTermsLink => 'Syarat & Ketentuan';

  @override
  String get registerConsentMiddle => ' serta ';

  @override
  String get registerPrivacyLink => 'Kebijakan Privasi';

  @override
  String get registerPrimaryCta => 'Buat Akun & Lanjut';

  @override
  String get registerDividerOr => 'atau';

  @override
  String get registerGoogleCta => 'Daftar dengan Google';

  @override
  String get registerNicknameRequired => 'Nama panggilan wajib diisi.';

  @override
  String get registerNicknameTooShort => 'Nama panggilan minimal 2 karakter.';

  @override
  String get registerNicknameTooLong => 'Nama panggilan maksimal 60 karakter.';

  @override
  String get registerEmailRequired => 'Email wajib diisi.';

  @override
  String get registerEmailInvalid => 'Format alamat email belum valid.';

  @override
  String get registerPasswordRequired => 'Kata sandi wajib diisi.';

  @override
  String get registerPasswordTooShort => 'Kata sandi minimal 15 karakter.';

  @override
  String get registerPasswordTooLong => 'Kata sandi maksimal 128 karakter.';

  @override
  String get registerConsentRequired =>
      'Setujui Syarat & Ketentuan serta Kebijakan Privasi terlebih dahulu.';

  @override
  String get registerSubmittingStatus => 'Memproses pendaftaran akun...';

  @override
  String get otpTitle => 'Verifikasi email';

  @override
  String get otpSubtitle => 'Masukkan kode 6 digit untuk mengaktifkan akunmu.';

  @override
  String get otpChangeEmailAction => 'Ubah';

  @override
  String get otpCodeLabel => 'Kode verifikasi (6 digit)';

  @override
  String get otpCodeSemanticLabel => 'Masukkan 6 digit kode verifikasi email';

  @override
  String get otpResendPrompt => 'Belum menerima kode? ';

  @override
  String otpResendCountdown(String timer) {
    return 'Kirim ulang ($timer)';
  }

  @override
  String get otpResendAction => 'Kirim ulang';

  @override
  String otpResentFeedback(String email) {
    return 'Kode verifikasi baru telah dikirim ke $email.';
  }

  @override
  String get otpNoteTitle => 'Cek kotak masuk atau folder spam';

  @override
  String get otpNoteBody =>
      'Daftar atau masuk lewat Google otomatis terverifikasi tanpa perlu kode OTP.';

  @override
  String get otpPrimaryCta => 'Verifikasi & Lanjut';

  @override
  String get otpGoogleAlternativeCta => 'Gunakan akun Google saja';

  @override
  String get otpCodeIncompleteError => 'Masukkan lengkap 6 digit kode verifikasi.';

  @override
  String get otpCodeInvalidError => 'Kode verifikasi harus terdiri dari 6 angka.';

  @override
  String get otpVerifyingStatus => 'Memverifikasi kode email...';

  @override
  String get otpResendingStatus => 'Mengirim ulang kode verifikasi...';

  @override
  String get otpChangeEmailDialogTitle => 'Ubah alamat email';

  @override
  String get otpChangeEmailDialogBody =>
      'Masukkan alamat email baru. Kode verifikasi sebelumnya akan dibatalkan dan kode baru dikirim.';

  @override
  String get otpChangeEmailCancel => 'Batal';

  @override
  String get otpChangeEmailSave => 'Simpan & Kirim Kode';

  @override
  String otpEmailChangedFeedback(String email) {
    return 'Alamat email diperbarui ke $email. Kode verifikasi baru telah dikirim.';
  }

  @override
  String get loginTitle => 'Masuk';

  @override
  String get loginSubtitle => 'Lanjutkan catatan & preferensi gizimu.';

  @override
  String get loginPasswordHint => 'Masukkan kata sandi';

  @override
  String get loginForgotPasswordAction => 'Lupa kata sandi?';

  @override
  String get loginPrimaryCta => 'Masuk';

  @override
  String get loginGoogleCta => 'Masuk dengan Google';

  @override
  String get loginLegalNoticePrefix => 'Dengan masuk, kamu menyetujui';

  @override
  String get loginLegalNoticeSeparator => ' & ';

  @override
  String get loginSubmittingStatus => 'Memproses masuk akun...';

  @override
  String get forgotPasswordDialogTitle => 'Atur ulang kata sandi';

  @override
  String get forgotPasswordDialogBody =>
      'Masukkan alamat email akunmu untuk menerima tautan atau kode pengaturan ulang kata sandi.';

  @override
  String get forgotPasswordCancel => 'Batal';

  @override
  String get forgotPasswordSubmit => 'Kirim Instruksi';

  @override
  String get forgotPasswordNeutralFeedback =>
      'Jika alamat email terdaftar, instruksi pengaturan ulang kata sandi telah dikirim. Periksa kotak masuk atau folder spam.';

  @override
  String get legalPageTitle => 'Ketentuan & Privasi';

  @override
  String get legalEffectiveDate => 'Berlaku sejak 5 Desember 2026';

  @override
  String get legalTermsSectionTitle => 'Syarat & Ketentuan';

  @override
  String get legalTermsClause1Title => 'Edukasi gizi, bukan saran medis';

  @override
  String get legalTermsClause1Body =>
      'Informasi dari pindai dan Asisten AI bersifat edukatif, bukan diagnosis medis maupun saran dokter.';

  @override
  String get legalTermsClause2Title => 'Estimasi foto & periksa ulang label';

  @override
  String get legalTermsClause2Body =>
      'Nilai gizi dari foto adalah perkiraan. Periksa kembali porsi dan hasil baca label kemasan sebelum disimpan.';

  @override
  String get legalTermsClause3Title => 'Batas alergi & penggunaan akun';

  @override
  String get legalTermsClause3Body =>
      'Foto tidak menjamin bebas alergen tersembunyi. Jaga kerahasiaan akun serta gunakan layanan dengan bijak.';

  @override
  String get legalPrivacySectionTitle => 'Kebijakan Privasi';

  @override
  String get legalPrivacyClause1Title => 'Data yang kami kumpulkan';

  @override
  String get legalPrivacyClause1Body =>
      'Nama, email, foto makanan yang dipindai, riwayat makan, serta preferensi & daftar alergi yang kamu pilih sendiri.';

  @override
  String get legalPrivacyClause2Title => 'Cara data dipakai & dilindungi';

  @override
  String get legalPrivacyClause2Body =>
      'Data dipakai untuk menampilkan hasil pindai & saran AI. Audio hanya diproses sementara dan tidak disimpan.';

  @override
  String get legalPrivacyClause3Title => 'Hak akses, ubah & hapus penuh';

  @override
  String get legalPrivacyClause3Body =>
      'Kamu berhak melihat, mengubah, atau menghapus foto, riwayat, alergi, dan seluruh akun kapan saja di Profil.';

  @override
  String get legalFooterNote => 'Penggunaan layanan tunduk pada hukum Indonesia.';

  @override
  String onboardingStepCounter(int current, int total) {
    return 'Langkah $current dari $total';
  }

  @override
  String get onboardingSkipAction => 'Lewati';

  @override
  String get onboardingNextAction => 'Lanjut';

  @override
  String get onboardingStepFocus => 'Fokus';

  @override
  String get onboardingStepAllergy => 'Alergi';

  @override
  String get onboardingStepStyle => 'Gaya';

  @override
  String get onboardingFocusTitle => 'Apa fokus gizimu\nsaat ini?';

  @override
  String get onboardingFocusSubtitle =>
      'Pilih satu atau lebih agar beranda & jawaban Asisten AI langsung relevan.';

  @override
  String get onboardingFocusDailyTitle => 'Kenali kandungan gizi harian';

  @override
  String get onboardingFocusDailySubtitle => 'Pahami energi, protein, karbo & serat harian.';

  @override
  String get onboardingFocusLabelTitle => 'Bandingkan olahan & label kemasan';

  @override
  String get onboardingFocusLabelSubtitle => 'Cek gula, garam & lemak pada kemasan.';

  @override
  String get onboardingFocusLocalTitle => 'Pelajari makanan lokal Indonesia';

  @override
  String get onboardingFocusLocalSubtitle => 'Kenali gizi aneka hidangan khas Nusantara.';

  @override
  String get onboardingFocusJournalTitle => 'Catat kebiasaan makan harian';

  @override
  String get onboardingFocusJournalSubtitle => 'Jurnal ringan tanpa tekanan diet ketat.';

  @override
  String get onboardingAllergyTitle => 'Apakah kamu punya\nalergi makanan?';

  @override
  String get onboardingAllergySubtitle =>
      'Asisten AI akan memberi tanda jika ada bahan pemicu saat memberi saran makanan.';

  @override
  String get onboardingAllergyChipsHeading => 'Pilih bahan yang perlu dihindari';

  @override
  String get onboardingAllergyNone => 'Tidak ada';

  @override
  String get onboardingAllergyOther => '+ Lainnya';

  @override
  String get onboardingAllergyCustomLabel => 'Tambah alergi lainnya';

  @override
  String get onboardingAllergyCustomHint => 'Ketik bahan alergi...';

  @override
  String get onboardingAllergyCustomAdd => '+ Tambah';

  @override
  String get onboardingAllergyCustomEmptyError => 'Masukkan nama bahan alergi terlebih dahulu.';

  @override
  String get onboardingAllergyCustomTooLongError => 'Nama bahan alergi maksimal 40 karakter.';

  @override
  String get onboardingAllergyCustomDuplicateError => 'Bahan alergi tersebut sudah ada di daftar.';

  @override
  String onboardingAllergyRemoveTooltip(String allergen) {
    return 'Hapus $allergen';
  }

  @override
  String get onboardingAllergySafetyTitle => 'Tetap cek bahan secara langsung';

  @override
  String get onboardingAllergySafetyBody =>
      'Foto tidak selalu mendeteksi bumbu atau bahan tersembunyi di dalam makanan.';
}
