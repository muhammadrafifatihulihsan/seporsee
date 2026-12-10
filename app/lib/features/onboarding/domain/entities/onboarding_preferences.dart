import '../../../profile/domain/entities/user_profile.dart';

/// Pilihan fokus gizi awal yang dapat dipilih lebih dari satu pada langkah 1 onboarding (`07`).
enum OnboardingFocusOption {
  /// Fokus memahami kandungan energi, protein, karbo, dan serat harian.
  dailyNutrition,

  /// Fokus membandingkan olahan dan label gizi kemasan.
  packagedLabels,

  /// Fokus mempelajari informasi gizi makanan lokal Indonesia.
  localIndonesianFood,

  /// Fokus mencatat kebiasaan makan harian secara ringan.
  dailyMealJournal;

  /// Memetakan [OnboardingFocusOption] ke [NutritionFocus] yang selaras dengan API.
  NutritionFocus toNutritionFocus() {
    return switch (this) {
      OnboardingFocusOption.dailyNutrition => NutritionFocus.dailyNutrition,
      OnboardingFocusOption.packagedLabels => NutritionFocus.compareLabels,
      OnboardingFocusOption.localIndonesianFood => NutritionFocus.localFood,
      OnboardingFocusOption.dailyMealJournal => NutritionFocus.dailyJournal,
    };
  }
}

/// Status pengisian alergi makanan pada langkah 2 onboarding (`08`).
enum OnboardingAllergyStatus {
  /// Pengguna belum memilih Tidak ada maupun daftar alergen.
  unanswered,

  /// Pengguna secara eksplisit menyatakan tidak memiliki alergi makanan.
  noneReported,

  /// Pengguna memilih atau menambahkan satu atau lebih bahan pemicu alergi.
  hasAllergies;

  /// Memetakan [OnboardingAllergyStatus] ke [AllergySelectionStatus] profil.
  AllergySelectionStatus toProfileStatus() {
    return switch (this) {
      OnboardingAllergyStatus.unanswered => AllergySelectionStatus.unanswered,
      OnboardingAllergyStatus.noneReported => AllergySelectionStatus.noneReported,
      OnboardingAllergyStatus.hasAllergies => AllergySelectionStatus.hasAllergies,
    };
  }
}

/// Jenis galat masukan saat menambahkan alergi kustom di langkah 2 onboarding.
enum CustomAllergyInputError {
  /// Masukan kosong atau hanya berisi spasi.
  empty,

  /// Panjang nama bahan alergi melebihi batas `40` karakter.
  tooLong,

  /// Bahan alergi sudah ada di daftar pilihan atau daftar kustom.
  duplicate,
}

/// Daftar pilihan alergen umum bawaan desain `08-onboarding-2-alergi` beserta batas masukan.
abstract final class OnboardingPresetAllergens {
  /// Batas panjang maksimum nama bahan alergi kustom dalam jumlah rune.
  static const int maxCustomAllergenLength = 40;

  /// Pilihan alergen umum yang ditampilkan berurutan setelah chip **Tidak ada**.
  static const List<String> presets = <String>[
    'Kacang tanah',
    'Udang & kerang',
    'Susu sapi',
    'Telur',
    'Ikan',
    'Kedelai',
    'Gandum (Gluten)',
  ];
}

/// Keadaan draf preferensi onboarding selama langkah `07`, `08`, dan `09`.
final class OnboardingDraft {
  /// Membuat [OnboardingDraft] dengan nilai awal kosong yang jujur.
  const OnboardingDraft({
    this.selectedFocuses = const <OnboardingFocusOption>{},
    this.allergyStatus = OnboardingAllergyStatus.unanswered,
    this.selectedPresetAllergies = const <String>[],
    this.customAllergies = const <String>[],
  });

  /// Himpunan fokus gizi yang dipilih pada langkah 1 (`07`).
  final Set<OnboardingFocusOption> selectedFocuses;

  /// Status alergi makanan pada langkah 2 (`08`).
  final OnboardingAllergyStatus allergyStatus;

  /// Daftar alergen bawaan yang sedang dipilih pengguna.
  final List<String> selectedPresetAllergies;

  /// Daftar bahan alergi tambahan yang ditulis sendiri oleh pengguna.
  final List<String> customAllergies;

  /// Gabungan berurutan seluruh alergen bawaan dan alergen kustom aktif.
  List<String> get allAllergies => <String>[
    ...selectedPresetAllergies,
    ...customAllergies,
  ];

  /// Menghasilkan salinan [OnboardingDraft] dengan bidang yang diperbarui.
  OnboardingDraft copyWith({
    Set<OnboardingFocusOption>? selectedFocuses,
    OnboardingAllergyStatus? allergyStatus,
    List<String>? selectedPresetAllergies,
    List<String>? customAllergies,
  }) {
    return OnboardingDraft(
      selectedFocuses: selectedFocuses ?? this.selectedFocuses,
      allergyStatus: allergyStatus ?? this.allergyStatus,
      selectedPresetAllergies: selectedPresetAllergies ?? this.selectedPresetAllergies,
      customAllergies: customAllergies ?? this.customAllergies,
    );
  }
}
