/// Pilihan fokus gizi pengguna sesuai alur onboarding dan preferensi profil.
enum NutritionFocus {
  /// Memahami energi, protein, karbohidrat, dan serat harian.
  dailyNutrition(
    title: 'Kenali kandungan gizi harian',
    shortLabel: 'Gizi harian',
    subtitle: 'Pahami energi, protein, karbo & serat harian.',
  ),

  /// Membandingkan makanan olahan dan membaca label gizi kemasan.
  compareLabels(
    title: 'Bandingkan olahan & label kemasan',
    shortLabel: 'Label kemasan',
    subtitle: 'Cek gula, garam & lemak pada kemasan.',
  ),

  /// Mengenal kandungan gizi makanan lokal Indonesia.
  localFood(
    title: 'Pelajari makanan lokal Indonesia',
    shortLabel: 'Makanan lokal',
    subtitle: 'Kenali gizi aneka hidangan khas Nusantara.',
  ),

  /// Mencatat kebiasaan makan harian secara ringan.
  dailyJournal(
    title: 'Catat kebiasaan makan harian',
    shortLabel: 'Jurnal harian',
    subtitle: 'Jurnal ringan tanpa tekanan diet ketat.',
  );

  const NutritionFocus({
    required this.title,
    required this.shortLabel,
    required this.subtitle,
  });

  /// Judul lengkap pilihan fokus pada pemilih preferensi.
  final String title;

  /// Label ringkas yang ditampilkan pada kartu ringkasan profil.
  final String shortLabel;

  /// Deskripsi singkat manfaat fokus bagi pengguna.
  final String subtitle;
}

/// Gaya penjelasan Asisten Gizi AI yang dipilih pengguna.
enum ExplanationStyle {
  /// Penjelasan singkat dengan bahasa sehari-hari.
  concise(
    title: 'Ringkas & mudah dipahami',
    shortLabel: 'Ringkas & mudah',
    subtitle: 'Poin praktis sehari-hari dalam bahasa santai.',
  ),

  /// Penjelasan lebih terperinci beserta rincian zat gizi.
  detailed(
    title: 'Detail & lengkap',
    shortLabel: 'Detail & lengkap',
    subtitle: 'Rincian zat gizi dan penjelasan lebih lengkap.',
  );

  const ExplanationStyle({
    required this.title,
    required this.shortLabel,
    required this.subtitle,
  });

  /// Judul lengkap gaya penjelasan.
  final String title;

  /// Label ringkas pada kartu Preferensi saya.
  final String shortLabel;

  /// Keterangan gaya penyampaian informasi gizi.
  final String subtitle;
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

  /// Jalur aset lokal gambar avatar contoh pada aplikasi.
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
    );
  }
}
