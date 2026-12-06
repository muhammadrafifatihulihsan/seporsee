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
}
