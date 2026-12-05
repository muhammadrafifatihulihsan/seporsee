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
}
