/// Jenis waktu makan pada catatan jurnal harian seporsee.
enum JournalMealType {
  /// Sarapan pagi.
  breakfast('breakfast', 'Sarapan'),

  /// Makan siang.
  lunch('lunch', 'Makan siang'),

  /// Camilan atau selingan.
  snack('snack', 'Camilan'),

  /// Makan malam.
  dinner('dinner', 'Makan malam');

  const JournalMealType(this.apiValue, this.label);

  /// Nilai enum string API (`breakfast | lunch | dinner | snack`).
  final String apiValue;

  /// Label berbahasa Indonesia untuk ditampilkan pada badge kartu riwayat.
  final String label;

  /// Memetakan nilai string API ke [JournalMealType].
  static JournalMealType fromApiValue(String? value) {
    for (final item in values) {
      if (item.apiValue == value) return item;
    }
    return JournalMealType.lunch;
  }
}

/// Status ketersediaan foto privat pada server (retensi 10 hari).
enum JournalMediaState {
  /// Entri disimpan tanpa foto di server.
  none,

  /// Foto privat masih aktif di server dan dapat diunduh pemilik.
  active,

  /// Foto melewati batas retensi 10 hari (`410 MEDIA_EXPIRED`).
  expired,

  /// Foto telah dihapus secara eksplisit oleh pengguna.
  deleted;

  /// Memetakan nilai string `mediaState` dari API ke [JournalMediaState].
  static JournalMediaState fromApiValue(String? value) {
    return switch (value) {
      'active' => JournalMediaState.active,
      'expired' => JournalMediaState.expired,
      'deleted' => JournalMediaState.deleted,
      _ => JournalMediaState.none,
    };
  }
}

/// Entitas satu catatan makanan pada layar Riwayat Jurnal (Desain 16) dan Beranda (Desain 10).
final class JournalEntry {
  /// Membuat [JournalEntry] dengan data ringkas nutrisi dan metadata waktu.
  const JournalEntry({
    required this.id,
    required this.title,
    required this.mealType,
    required this.timeLabel,
    required this.portionSummary,
    required this.caloriesKcal,
    required this.dateGroupLabel,
    required this.isToday,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.aiNote,
    required this.photoAssetPath,
    this.changeSeq,
    this.saveId,
    this.scanId,
    this.scanRevision,
    this.entryVersion = 1,
    this.consumedAt,
    this.savedAt,
    this.photoExpiresAt,
    this.removedAt,
    this.restoreUntil,
    this.mediaId,
    this.mediaState = JournalMediaState.none,
    this.scanKind = 'meal',
    this.sourceAttribution,
    this.consumedNutrients = const <String, String>{},
    this.productCategory,
    this.productDescription,
  });

  /// Menguraikan objek entri jurnal dari respons backend (`entrySchema`).
  factory JournalEntry.fromApiJson(
    Map<String, dynamic> json, {
    DateTime? nowUtc,
  }) {
    final consumedRaw = (json['consumed'] as Map<String, dynamic>? ?? const <String, dynamic>{})
        .map((key, value) => MapEntry<String, String>(key, value.toString()));
    final consumedAt = DateTime.parse(json['consumedAt'] as String);
    final savedAt = DateTime.parse(json['savedAt'] as String);
    final photoExpiresAt = DateTime.parse(json['photoExpiresAt'] as String);
    final removedRaw = json['removedAt'] as String?;
    final restoreRaw = json['restoreUntil'] as String?;

    final jakartaConsumed = consumedAt.toUtc().add(const Duration(hours: 7));
    final jakartaNow = (nowUtc ?? DateTime.now().toUtc()).add(const Duration(hours: 7));
    final isToday = _sameCalendarDay(jakartaConsumed, jakartaNow);
    final isYesterday = _sameCalendarDay(
      jakartaConsumed,
      jakartaNow.subtract(const Duration(days: 1)),
    );

    final hour = jakartaConsumed.hour.toString().padLeft(2, '0');
    final minute = jakartaConsumed.minute.toString().padLeft(2, '0');
    final dateFormatted = _formatIndonesianDate(jakartaConsumed);
    final dateGroupLabel = isToday
        ? 'Hari ini, $dateFormatted'
        : isYesterday
        ? 'Kemarin, $dateFormatted'
        : dateFormatted;

    final kcal = _roundNutrient(consumedRaw['energyKcal']);
    final protein = _roundNutrient(consumedRaw['proteinG']);
    final carbs = _roundNutrient(consumedRaw['carbohydrateG']);
    final fat = _roundNutrient(consumedRaw['fatG']);
    final scanKind = json['scanKind'] as String? ?? 'meal';
    final rawServings = json['consumedServings'] as String? ?? '';
    final portionText = scanKind == 'label' && rawServings.isNotEmpty
        ? '$rawServings sajian'
        : rawServings;
    final energyText = consumedRaw['energyKcal'] == null ? 'Energi belum tersedia' : '~$kcal kkal';
    final portionSummary = [if (portionText.isNotEmpty) portionText, energyText].join(' · ');
    final attribution = json['sourceAttribution'] as String? ?? 'Data gizi terkurasi seporsee';

    return JournalEntry(
      id: json['entryId'] as String,
      title: json['productName'] as String,
      mealType: JournalMealType.fromApiValue(json['mealType'] as String?),
      timeLabel: '$hour:$minute WIB',
      portionSummary: portionSummary,
      caloriesKcal: kcal,
      dateGroupLabel: dateGroupLabel,
      isToday: isToday,
      proteinGrams: protein,
      carbsGrams: carbs,
      fatGrams: fat,
      aiNote: 'Sumber: $attribution. Nilai nutrisi dihitung dari revisi pemindaian terkonfirmasi.',
      photoAssetPath: scanKind == 'label'
          ? 'assets/images/riwayat/biskuit_gandum_oat.png'
          : 'assets/images/riwayat/nasi_ayam_goreng.png',
      changeSeq: json['changeSeq']?.toString(),
      saveId: json['saveId'] as String?,
      scanId: json['scanId'] as String?,
      scanRevision: (json['scanRevision'] as num?)?.toInt(),
      entryVersion: (json['entryVersion'] as num?)?.toInt() ?? 1,
      consumedAt: consumedAt,
      savedAt: savedAt,
      photoExpiresAt: photoExpiresAt,
      removedAt: removedRaw == null ? null : DateTime.tryParse(removedRaw),
      restoreUntil: restoreRaw == null ? null : DateTime.tryParse(restoreRaw),
      mediaId: json['mediaId'] as String?,
      mediaState: JournalMediaState.fromApiValue(json['mediaState'] as String?),
      scanKind: scanKind,
      sourceAttribution: attribution,
      productCategory: json['productCategory'] as String?,
      productDescription: json['productDescription'] as String?,
      consumedNutrients: Map<String, String>.unmodifiable(consumedRaw),
    );
  }

  /// Pengenal unik catatan jurnal (`entryId`).
  final String id;

  /// Nama makanan atau sajian utama (`productName`).
  final String title;

  /// Kategori waktu makan (`mealType`).
  final JournalMealType mealType;

  /// Jam pencatatan berformat `HH:mm WIB`.
  final String timeLabel;

  /// Ringkasan porsi, cara olah, dan perkiraan kalori.
  final String portionSummary;

  /// Perkiraan energi dalam kkal.
  final int caloriesKcal;

  /// Label kelompok tanggal (mis. `Hari ini, 5 Desember 2026`).
  final String dateGroupLabel;

  /// Menandakan apakah catatan ini termasuk kelompok hari ini (`Asia/Jakarta`).
  final bool isToday;

  /// Perkiraan protein dalam gram.
  final int proteinGrams;

  /// Perkiraan karbohidrat dalam gram.
  final int carbsGrams;

  /// Perkiraan lemak dalam gram.
  final int fatGrams;

  /// Ringkasan catatan analisis atau atribusi sumber.
  final String aiNote;

  /// Path aset foto lokal cadangan bila media server tidak tersedia/kedaluwarsa.
  final String photoAssetPath;

  /// Nomor urut perubahan lintas perangkat (`changeSeq`).
  final String? changeSeq;

  /// UUID idempotensi penyimpanan jurnal (`saveId`).
  final String? saveId;

  /// ID pemindaian asal (`scanId`).
  final String? scanId;

  /// Nomor revisi pemindaian yang tersimpan (`scanRevision`).
  final int? scanRevision;

  /// Versi entri untuk optimistic locking (`expectedVersion`).
  final int entryVersion;

  /// Waktu konsumsi (UTC).
  final DateTime? consumedAt;

  /// Waktu penyimpanan ke jurnal (UTC).
  final DateTime? savedAt;

  /// Batas retensi foto di server (10 hari sejak [savedAt]).
  final DateTime? photoExpiresAt;

  /// Waktu penghapusan sementara jika sedang di-remove.
  final DateTime? removedAt;

  /// Batas waktu jendela pemulihan **Urungkan** (5 menit).
  final DateTime? restoreUntil;

  /// ID objek foto privat pada server bila ada.
  final String? mediaId;

  /// Status media privat di server (`none`, `active`, `expired`, `deleted`).
  final JournalMediaState mediaState;

  /// Jenis pemindaian asal (`meal` atau `label`).
  final String scanKind;

  /// Atribusi sumber data gizi dari server.
  final String? sourceAttribution;

  /// Nilai desimal asli seluruh zat gizi terkonfirmasi (`energyKcal`, `fibreG`, `sugarG`, `sodiumMg`, dll.).
  final Map<String, String> consumedNutrients;

  /// Category selected for a saved packaged product.
  final String? productCategory;

  /// Optional description attached to a saved packaged product.
  final String? productDescription;

  /// Apakah foto server masih aktif dan dapat diunduh.
  bool get hasActiveServerMedia => mediaId != null && mediaState == JournalMediaState.active;

  static bool _sameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static int _roundNutrient(String? raw) {
    if (raw == null || raw.isEmpty) return 0;
    return (double.tryParse(raw) ?? 0).round();
  }

  static String _formatIndonesianDate(DateTime dt) {
    const months = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

/// Satu halaman daftar jurnal hasil cursor pagination (`GET /v1/journal-entries`).
final class JournalPage {
  /// Membuat [JournalPage].
  const JournalPage({
    required this.entries,
    this.nextCursor,
  });

  /// Daftar entri pada halaman ini.
  final List<JournalEntry> entries;

  /// Kursor `before` untuk memuat halaman berikutnya, atau `null` bila habis.
  final String? nextCursor;
}

/// Hasil sinkronisasi delta lintas perangkat (`GET /v1/journal-entries/sync`).
final class JournalSyncBatch {
  /// Membuat [JournalSyncBatch].
  const JournalSyncBatch({
    required this.cursor,
    required this.hasMore,
    required this.entries,
    required this.deletedEntryIds,
    required this.deletedMediaEntryIds,
  });

  /// Nilai `change_seq` terakhir pada batch ini.
  final int cursor;

  /// Menandakan apakah masih ada perubahan lanjutan di server.
  final bool hasMore;

  /// Entri yang dibuat atau diperbarui setelah kursor sebelumnya.
  final List<JournalEntry> entries;

  /// ID entri yang dihapus permanen (tombstones).
  final List<String> deletedEntryIds;

  /// ID entri yang fotonya dihapus secara eksplisit.
  final List<String> deletedMediaEntryIds;
}
