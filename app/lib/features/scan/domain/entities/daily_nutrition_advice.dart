import 'package:intl/intl.dart';

import '../../../home/domain/entities/home_dashboard.dart';

/// Natural next step based on complete journal totals and the selected unsaved portion.
String dailyNutritionAdvice(
  HomeDashboardData? dashboard,
  Map<String, String> selected,
  DateTime now,
) {
  const generic =
      'Untuk makan berikutnya, kamu bisa melengkapi piring dengan lauk, sayur, atau buah yang kamu suka.';
  final today = DateFormat('yyyy-MM-dd').format(now.toUtc().add(const Duration(hours: 7)));
  final totals = dashboard?.guidanceTotals;
  if (dashboard?.date != today || totals == null || dashboard?.summary == null) return generic;
  final emptyJournal = dashboard!.summary!.entryCount == 0;

  double? total(String key) {
    final portion = double.tryParse(selected[key] ?? '');
    final logged = emptyJournal ? 0.0 : double.tryParse(totals[key] ?? '');
    if (portion == null ||
        logged == null ||
        !portion.isFinite ||
        !logged.isFinite ||
        portion < 0 ||
        logged < 0) {
      return null;
    }
    return logged + portion;
  }

  final context = emptyJournal ? 'Dari porsi ini' : 'Dari catatan hari ini dan porsi ini';
  final format = NumberFormat.decimalPatternDigits(locale: 'id_ID', decimalDigits: 1)
    ..minimumFractionDigits = 0;
  final sodium = total('sodiumMg');
  if (sodium != null && sodium > 1500) {
    return '$context, natrium tercatat sekitar ${format.format(sodium)} mg. '
        'Kalau masih makan lagi, coba pilih lauk dengan lebih sedikit garam atau saus.';
  }

  // General label references, BPOM Regulation 10/2026, Appendix III. No personal target.
  const references = [
    ('fibreG', 30.0, 'serat', 'g', 'Tambahkan sayur atau buah yang kamu suka di makan berikutnya.'),
    ('proteinG', 60.0, 'protein', 'g', 'Coba tambah lauk berprotein yang cocok untukmu.'),
    (
      'carbohydrateG',
      325.0,
      'karbohidrat',
      'g',
      'Kalau masih lapar, lengkapi makan berikutnya dengan nasi, kentang, atau sumber karbohidrat lain.',
    ),
    (
      'fatG',
      63.0,
      'lemak',
      'g',
      'Kamu bisa pilih sumber lemak dari makanan seperti alpukat atau lauk favoritmu.',
    ),
    (
      'energyKcal',
      2150.0,
      'energi',
      'kkal',
      'Kalau masih lapar, jadwalkan makan berikutnya dengan porsi yang nyaman buatmu.',
    ),
  ];
  var lowest = 1.0;
  String? message;
  for (final (key, reference, label, unit, tip) in references) {
    final amount = total(key);
    if (amount == null || amount / reference >= lowest) continue;
    lowest = amount / reference;
    message = '$context, $label tercatat sekitar ${format.format(amount)} $unit. $tip';
  }
  return message ?? generic;
}
