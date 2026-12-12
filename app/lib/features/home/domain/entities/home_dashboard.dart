import '../../../history/domain/entities/journal_entry.dart';

/// Agregasi total gizi satu hari kalender `Asia/Jakarta` dari `GET /v1/home`.
///
/// Nilai gizi bertipe `double?` agar aplikasi membedakan antara `null`
/// (belum ada data gizi pada hari tersebut) dengan `0` (nilai nol sungguhan).
final class HomeDayTotals {
  /// Membuat instans [HomeDayTotals].
  const HomeDayTotals({
    required this.date,
    required this.entryCount,
    required this.energyEntryCount,
    required this.proteinEntryCount,
    required this.carbohydrateEntryCount,
    required this.fatEntryCount,
    this.energyKcal,
    this.carbohydrateG,
    this.fatG,
    this.proteinG,
  });

  /// Menguraikan objek `daySchema` dari respons `GET /v1/home`.
  factory HomeDayTotals.fromJson(Map<String, dynamic> json) {
    double? parseDecimal(Object? value) {
      if (value == null) return null;
      final number = double.tryParse(value.toString());
      return number != null && number.isFinite && number >= 0 ? number : null;
    }

    final entryCount = (json['entryCount'] as num?)?.toInt() ?? 0;
    final energyKcal = parseDecimal(json['energyKcal']);
    final reportedEnergyCount = (json['energyEntryCount'] as num?)?.toInt();
    return HomeDayTotals(
      date: json['date'] as String,
      entryCount: entryCount,
      energyEntryCount:
          reportedEnergyCount ?? (energyKcal != null && (energyKcal > 0 || entryCount > 0) ? 1 : 0),
      proteinEntryCount: (json['proteinEntryCount'] as num?)?.toInt() ?? 0,
      carbohydrateEntryCount: (json['carbohydrateEntryCount'] as num?)?.toInt() ?? 0,
      fatEntryCount: (json['fatEntryCount'] as num?)?.toInt() ?? 0,
      energyKcal: energyKcal,
      carbohydrateG: parseDecimal(json['carbohydrateG']),
      fatG: parseDecimal(json['fatG']),
      proteinG: parseDecimal(json['proteinG']),
    );
  }

  /// Tanggal bisnis `YYYY-MM-DD` (zona `Asia/Jakarta`).
  final String date;

  /// Total entri jurnal aktif pada tanggal ini.
  final int entryCount;

  /// Jumlah entri yang memiliki nilai energi.
  ///
  /// Untuk respons lama tanpa jumlah kontributor, 1 menandakan ada nilai yang dapat diplot.
  final int energyEntryCount;

  /// Jumlah entri yang memiliki nilai protein.
  final int proteinEntryCount;

  /// Jumlah entri yang memiliki nilai karbohidrat.
  final int carbohydrateEntryCount;

  /// Jumlah entri yang memiliki nilai lemak.
  final int fatEntryCount;

  /// Total energi dalam kkal, atau `null` bila belum ada data.
  final double? energyKcal;

  /// Total karbohidrat dalam gram, atau `null` bila belum ada data.
  final double? carbohydrateG;

  /// Total lemak dalam gram, atau `null` bila belum ada data.
  final double? fatG;

  /// Total protein dalam gram, atau `null` bila belum ada data.
  final double? proteinG;
}

/// Data lengkap layar Beranda (`10-beranda`) dari `GET /v1/home`.
final class HomeDashboardData {
  /// Membuat instans [HomeDashboardData].
  const HomeDashboardData({
    required this.date,
    required this.summary,
    required this.trend,
    required this.latestEntries,
    this.guidanceTotals,
  });

  /// Menguraikan respons `GET /v1/home`.
  factory HomeDashboardData.fromJson(Map<String, dynamic> json) {
    final summaryRaw = json['summary'] as Map<String, dynamic>?;
    final trendRaw = json['trend'] as List<dynamic>? ?? const <dynamic>[];
    final latestRaw = json['latestEntries'] as List<dynamic>? ?? const <dynamic>[];
    final guidance = json['guidanceTotals'] as Map<String, dynamic>?;
    return HomeDashboardData(
      date: json['date'] as String,
      summary: summaryRaw == null ? null : HomeDayTotals.fromJson(summaryRaw),
      trend: trendRaw
          .map((item) => HomeDayTotals.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      latestEntries: latestRaw
          .map((item) => JournalEntry.fromApiJson(item as Map<String, dynamic>))
          .toList(growable: false),
      guidanceTotals: guidance?.map((key, value) => MapEntry(key, value.toString())),
    );
  }

  /// Tanggal hari ini di zona `Asia/Jakarta` (`YYYY-MM-DD`).
  final String date;

  /// Ringkasan harian, atau `null` ketika `showHomeSummary == false`.
  final HomeDayTotals? summary;

  /// Tren energi 7 hari terakhir (`[]` ketika `showHomeSummary == false`).
  final List<HomeDayTotals> trend;

  /// Maksimal 5 catatan jurnal terbaru milik pengguna.
  final List<JournalEntry> latestEntries;

  /// Today’s complete nutrient totals for session guidance, when the daily summary is enabled.
  final Map<String, String>? guidanceTotals;
}
