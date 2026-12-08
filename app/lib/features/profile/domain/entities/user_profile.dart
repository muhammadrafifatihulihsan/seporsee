/// Pilihan fokus gizi pengguna sesuai alur onboarding dan preferensi profil.
enum NutritionFocus {
  /// Memahami energi, protein, karbohidrat, dan serat harian.
  dailyNutrition(
    apiValue: 'daily-nutrition',
    title: 'Kenali kandungan gizi harian',
    shortLabel: 'Gizi harian',
    subtitle: 'Pahami energi, protein, karbo & serat harian.',
  ),

  /// Membandingkan makanan olahan dan membaca label gizi kemasan.
  compareLabels(
    apiValue: 'compare-labels',
    title: 'Bandingkan olahan & label kemasan',
    shortLabel: 'Label kemasan',
    subtitle: 'Cek gula, garam & lemak pada kemasan.',
  ),

  /// Mengenal kandungan gizi makanan lokal Indonesia.
  localFood(
    apiValue: 'local-foods',
    title: 'Pelajari makanan lokal Indonesia',
    shortLabel: 'Makanan lokal',
    subtitle: 'Kenali gizi aneka hidangan khas Nusantara.',
  ),

  /// Mencatat kebiasaan makan harian secara ringan.
  dailyJournal(
    apiValue: 'daily-journal',
    title: 'Catat kebiasaan makan harian',
    shortLabel: 'Jurnal harian',
    subtitle: 'Jurnal ringan tanpa tekanan diet ketat.',
  );

  const NutritionFocus({
    required this.apiValue,
    required this.title,
    required this.shortLabel,
    required this.subtitle,
  });

  /// Kode nilai API sesuai kontrak `PATCH /v1/me/preferences`.
  final String apiValue;

  /// Judul lengkap pilihan fokus pada pemilih preferensi.
  final String title;

  /// Label ringkas yang ditampilkan pada kartu ringkasan profil.
  final String shortLabel;

  /// Deskripsi singkat manfaat fokus bagi pengguna.
  final String subtitle;

  /// Memetakan kode string API ke [NutritionFocus], atau `null` bila tidak dikenal.
  static NutritionFocus? fromApiValue(String value) {
    for (final item in values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

/// Gaya penjelasan Asisten Gizi AI yang dipilih pengguna.
enum ExplanationStyle {
  /// Pengguna belum memilih gaya penjelasan (melewati tahap 3 onboarding).
  unset(
    apiValue: 'unset',
    title: 'Belum dipilih',
    shortLabel: 'Belum dipilih',
    subtitle: 'Pilih gaya ringkas atau detail kapan saja.',
  ),

  /// Penjelasan singkat dengan bahasa sehari-hari.
  concise(
    apiValue: 'concise',
    title: 'Ringkas & mudah dipahami',
    shortLabel: 'Ringkas & mudah',
    subtitle: 'Poin praktis sehari-hari dalam bahasa santai.',
  ),

  /// Penjelasan lebih terperinci beserta rincian zat gizi.
  detailed(
    apiValue: 'detailed',
    title: 'Detail & lengkap',
    shortLabel: 'Detail & lengkap',
    subtitle: 'Rincian zat gizi dan penjelasan lebih lengkap.',
  );

  const ExplanationStyle({
    required this.apiValue,
    required this.title,
    required this.shortLabel,
    required this.subtitle,
  });

  /// Kode nilai API sesuai kontrak `GET /v1/me` dan `PATCH /v1/me/preferences`.
  final String apiValue;

  /// Judul lengkap gaya penjelasan.
  final String title;

  /// Label ringkas pada kartu Preferensi saya.
  final String shortLabel;

  /// Keterangan gaya penyampaian informasi gizi.
  final String subtitle;

  /// Memetakan kode string API ke [ExplanationStyle].
  static ExplanationStyle fromApiValue(String? value) {
    for (final item in values) {
      if (item.apiValue == value) return item;
    }
    return ExplanationStyle.unset;
  }
}

/// Status pengisian alergi makanan yang membedakan belum diisi dan tidak ada.
enum AllergySelectionStatus {
  /// Pengguna belum menentukan atau melewatkan pemilihan alergi.
  unanswered,

  /// Pengguna secara eksplisit memilih tidak memiliki alergi makanan.
  noneReported,

  /// Pengguna mencatat satu atau lebih bahan alergen.
  hasAllergies,
}

/// Pemeta dua arah antara label alergen Indonesia di UI dan kode alergen API.
abstract final class AllergenApiMapper {
  /// Peta kode API (`knownAllergens`) ke label tampilan Bahasa Indonesia.
  static const Map<String, String> codeToLabel = <String, String>{
    'peanut': 'Kacang tanah',
    'shellfish': 'Udang & kerang',
    'milk': 'Susu sapi',
    'egg': 'Telur',
    'fish': 'Ikan',
    'soy': 'Kedelai',
    'wheat': 'Gandum (Gluten)',
  };

  /// Peta label Bahasa Indonesia (lowercase) ke kode API (`knownAllergens`).
  static final Map<String, String> labelToCode = <String, String>{
    for (final entry in codeToLabel.entries) entry.value.toLowerCase(): entry.key,
  };

  /// Mengubah status & daftar label alergi UI menjadi payload JSON `allergies` API.
  static Map<String, dynamic> toApiPayload({
    required AllergySelectionStatus status,
    required List<String> allergies,
  }) {
    if (status == AllergySelectionStatus.noneReported) {
      return const <String, dynamic>{'status': 'none'};
    }
    if (status == AllergySelectionStatus.unanswered) {
      return const <String, dynamic>{'status': 'unanswered'};
    }

    final known = <String>[];
    final custom = <String>[];
    final seenCustom = <String>{};

    for (final raw in allergies) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final normalized = trimmed.toLowerCase();
      final knownCode = labelToCode[normalized];
      if (knownCode != null) {
        if (!known.contains(knownCode)) known.add(knownCode);
      } else if (seenCustom.add(normalized) && custom.length < 20) {
        custom.add(trimmed.length > 60 ? trimmed.substring(0, 60) : trimmed);
      }
    }

    if (known.isEmpty && custom.isEmpty) {
      return const <String, dynamic>{'status': 'unanswered'};
    }
    return <String, dynamic>{
      'status': 'reported',
      'known': known,
      'custom': custom,
    };
  }

  /// Menguraikan objek JSON `allergies` dari `GET /v1/me` ke status & daftar label UI.
  static ({AllergySelectionStatus status, List<String> allergies}) fromApiJson(
    Map<String, dynamic>? json,
  ) {
    final statusRaw = json?['status'] as String?;
    if (statusRaw == 'none') {
      return (status: AllergySelectionStatus.noneReported, allergies: const <String>[]);
    }
    if (statusRaw != 'reported') {
      return (status: AllergySelectionStatus.unanswered, allergies: const <String>[]);
    }
    final knownRaw = (json?['known'] as List<dynamic>? ?? const <dynamic>[]).cast<String>();
    final customRaw = (json?['custom'] as List<dynamic>? ?? const <dynamic>[]).cast<String>();
    final labels = <String>[
      for (final code in knownRaw) codeToLabel[code] ?? code,
      ...customRaw,
    ];
    return (
      status: labels.isEmpty
          ? AllergySelectionStatus.unanswered
          : AllergySelectionStatus.hasAllergies,
      allergies: List<String>.unmodifiable(labels),
    );
  }
}

/// Ringkasan jumlah data tersimpan milik akun di server (`GET /v1/me/data-summary`).
final class AccountDataSummary {
  /// Membuat instans [AccountDataSummary].
  const AccountDataSummary({
    required this.journalEntryCount,
    required this.activeMediaCount,
    required this.expiredMediaCount,
    required this.conversationCount,
    this.earliestMediaExpiresAt,
  });

  /// Menguraikan respons `GET /v1/me/data-summary`.
  factory AccountDataSummary.fromJson(Map<String, dynamic> json) {
    final rawExpiry = json['earliestMediaExpiresAt'] as String?;
    return AccountDataSummary(
      journalEntryCount: (json['journalEntryCount'] as num?)?.toInt() ?? 0,
      activeMediaCount: (json['activeMediaCount'] as num?)?.toInt() ?? 0,
      expiredMediaCount: (json['expiredMediaCount'] as num?)?.toInt() ?? 0,
      conversationCount: (json['conversationCount'] as num?)?.toInt() ?? 0,
      earliestMediaExpiresAt: rawExpiry == null ? null : DateTime.tryParse(rawExpiry),
    );
  }

  /// Jumlah entri jurnal aktif milik akun.
  final int journalEntryCount;

  /// Jumlah foto privat aktif di server (belum lewat retensi 10 hari).
  final int activeMediaCount;

  /// Jumlah foto yang sudah melewati batas retensi 10 hari.
  final int expiredMediaCount;

  /// Jumlah percakapan Asisten Gizi AI tersimpan.
  final int conversationCount;

  /// Waktu kedaluwarsa terdekat di antara foto server yang masih aktif.
  final DateTime? earliestMediaExpiresAt;
}

/// Struk status penghapusan akun permanen (`POST /v1/me/deletions`, `GET /v1/me/deletions/status`).
final class AccountDeletionReceipt {
  /// Membuat instans [AccountDeletionReceipt].
  const AccountDeletionReceipt({
    required this.receiptToken,
    required this.status,
    required this.requestedAt,
    required this.expiresAt,
    this.completedAt,
  });

  /// Menguraikan respons JSON penghapusan akun dari backend.
  factory AccountDeletionReceipt.fromJson(
    Map<String, dynamic> json, {
    String? fallbackToken,
  }) {
    final rawCompleted = json['completedAt'] as String?;
    return AccountDeletionReceipt(
      receiptToken: (json['receiptToken'] as String?) ?? fallbackToken ?? '',
      status: json['status'] as String? ?? 'pending',
      requestedAt: DateTime.parse(json['requestedAt'] as String),
      completedAt: rawCompleted == null ? null : DateTime.tryParse(rawCompleted),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }

  /// Token struk sekali pakai (dikirim lewat header `x-deletion-receipt`).
  final String receiptToken;

  /// Status pembersihan (`pending` atau `completed`).
  final String status;

  /// Waktu permintaan penghapusan dicatat (UTC).
  final DateTime requestedAt;

  /// Waktu selesainya pembersihan seluruh data & media (UTC), bila selesai.
  final DateTime? completedAt;

  /// Batas waktu berlakunya token struk (UTC).
  final DateTime expiresAt;

  /// Apakah seluruh penghapusan data dan media server telah selesai.
  bool get isCompleted => status == 'completed';
}

/// Status sesi akun pada layar Profil Saya.
enum ProfileSessionStatus {
  /// Pengguna sedang masuk dengan sesi aktif.
  active,

  /// Pengguna telah keluar dari perangkat ini.
  signedOut,

  /// Akun beserta data turunannya telah dikonfirmasi untuk dihapus.
  deleted,
}

/// Entitas domain yang merepresentasikan profil, preferensi, dan kontrol akun pengguna.
final class UserProfile {
  /// Membuat instans [UserProfile] yang bersifat imutabel.
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.email,
    required this.avatarAssetPath,
    required this.allergyStatus,
    required this.allergies,
    required this.focuses,
    required this.explanationStyle,
    required this.showHomeSummary,
    required this.localPhotoCacheCount,
    required this.localPhotoCacheMb,
    required this.serverRetentionDays,
    required this.legalEffectiveDate,
    required this.sessionStatus,
    this.onboardingStep = 4,
    this.hasPassword = true,
    this.googleLinked = false,
    this.dataSummary,
    this.deletionReceipt,
  });

  /// Daftar bahan alergi standar yang tersedia untuk dipilih cepat.
  static const List<String> standardAllergenOptions = <String>[
    'Kacang tanah',
    'Udang & kerang',
    'Susu sapi',
    'Telur',
    'Ikan',
    'Kedelai',
    'Gandum (Gluten)',
  ];

  /// Pengidentifikasi unik akun pengguna.
  final String id;

  /// Nama panggilan atau nama tampilan pengguna.
  final String displayName;

  /// Alamat email akun terdaftar.
  final String email;

  /// Jalur aset lokal gambar avatar default pada aplikasi.
  final String avatarAssetPath;

  /// Status pemilihan alergi (belum diisi, tidak ada, atau memiliki alergi).
  final AllergySelectionStatus allergyStatus;

  /// Daftar nama bahan alergi aktif yang dicatat pengguna.
  final List<String> allergies;

  /// Daftar fokus gizi yang dipilih pengguna (boleh kosong atau lebih dari satu).
  final List<NutritionFocus> focuses;

  /// Gaya penjelasan Asisten AI yang aktif.
  final ExplanationStyle explanationStyle;

  /// Apakah ringkasan kalori dan tren harian ditampilkan di Beranda.
  final bool showHomeSummary;

  /// Jumlah foto pindai tersimpan di cache privat perangkat.
  final int localPhotoCacheCount;

  /// Perkiraan ukuran cache foto lokal dalam megabita.
  final double localPhotoCacheMb;

  /// Masa retensi foto di server dalam hari sejak disimpan ke jurnal.
  final int serverRetentionDays;

  /// Tanggal berlaku dokumen Syarat & Ketentuan serta Kebijakan Privasi.
  final String legalEffectiveDate;

  /// Status sesi aktif akun saat ini.
  final ProfileSessionStatus sessionStatus;

  /// Progres onboarding dari server (`1` fokus, `2` alergi, `3` gaya, `4` selesai).
  final int onboardingStep;

  /// Apakah akun memiliki kata sandi (wajib diisi saat konfirmasi hapus akun).
  final bool hasPassword;

  /// Apakah akun sudah tertaut dengan identitas Google.
  final bool googleLinked;

  /// Ringkasan jumlah data jurnal, foto server aktif, dan percakapan milik akun.
  final AccountDataSummary? dataSummary;

  /// Struk penghapusan akun setelah `POST /v1/me/deletions` dikonfirmasi.
  final AccountDeletionReceipt? deletionReceipt;

  /// Ringkasan fokus utama untuk baris `Fokus utama` di kartu Preferensi saya.
  String get primaryFocusSummary {
    if (focuses.isEmpty) {
      return 'Belum dipilih';
    }
    if (focuses.length == 1) {
      return focuses.first.shortLabel;
    }
    return '${focuses.first.shortLabel} (+${focuses.length - 1})';
  }

  /// Membuat salinan [UserProfile] dengan nilai bidang tertentu yang diperbarui.
  UserProfile copyWith({
    String? id,
    String? displayName,
    String? email,
    String? avatarAssetPath,
    AllergySelectionStatus? allergyStatus,
    List<String>? allergies,
    List<NutritionFocus>? focuses,
    ExplanationStyle? explanationStyle,
    bool? showHomeSummary,
    int? localPhotoCacheCount,
    double? localPhotoCacheMb,
    int? serverRetentionDays,
    String? legalEffectiveDate,
    ProfileSessionStatus? sessionStatus,
    int? onboardingStep,
    bool? hasPassword,
    bool? googleLinked,
    AccountDataSummary? dataSummary,
    AccountDeletionReceipt? deletionReceipt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      avatarAssetPath: avatarAssetPath ?? this.avatarAssetPath,
      allergyStatus: allergyStatus ?? this.allergyStatus,
      allergies: allergies != null ? List<String>.unmodifiable(allergies) : this.allergies,
      focuses: focuses != null ? List<NutritionFocus>.unmodifiable(focuses) : this.focuses,
      explanationStyle: explanationStyle ?? this.explanationStyle,
      showHomeSummary: showHomeSummary ?? this.showHomeSummary,
      localPhotoCacheCount: localPhotoCacheCount ?? this.localPhotoCacheCount,
      localPhotoCacheMb: localPhotoCacheMb ?? this.localPhotoCacheMb,
      serverRetentionDays: serverRetentionDays ?? this.serverRetentionDays,
      legalEffectiveDate: legalEffectiveDate ?? this.legalEffectiveDate,
      sessionStatus: sessionStatus ?? this.sessionStatus,
      onboardingStep: onboardingStep ?? this.onboardingStep,
      hasPassword: hasPassword ?? this.hasPassword,
      googleLinked: googleLinked ?? this.googleLinked,
      dataSummary: dataSummary ?? this.dataSummary,
      deletionReceipt: deletionReceipt ?? this.deletionReceipt,
    );
  }
}
