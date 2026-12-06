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
