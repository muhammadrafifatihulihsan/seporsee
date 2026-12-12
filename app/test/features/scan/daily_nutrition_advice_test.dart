import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/features/home/domain/entities/home_dashboard.dart';
import 'package:seporsee/features/scan/domain/entities/daily_nutrition_advice.dart';

HomeDashboardData _day(Map<String, String> totals, {String date = '2026-12-12'}) =>
    HomeDashboardData(
      date: date,
      summary: HomeDayTotals(
        date: date,
        entryCount: 2,
        energyEntryCount: 2,
        proteinEntryCount: 2,
        carbohydrateEntryCount: 2,
        fatEntryCount: 2,
      ),
      trend: const [],
      latestEntries: const [],
      guidanceTotals: totals,
    );

void main() {
  final now = DateTime.utc(2026, 12, 11, 17, 15);

  test('saran memakai hari Jakarta dan menjumlahkan porsi yang dipilih satu kali', () {
    final advice = dailyNutritionAdvice(
      _day({'fibreG': '4', 'proteinG': '40'}),
      {'fibreG': '2', 'proteinG': '12'},
      now,
    );
    expect(advice, contains('serat tercatat sekitar 6 g'));
    expect(advice, contains('sayur atau buah'));
  });

  test('data kosong dan catatan hari lalu tidak dianggap nol', () {
    final missing = dailyNutritionAdvice(_day({'proteinG': '40'}), {'fibreG': '0'}, now);
    final stale = dailyNutritionAdvice(_day({'fibreG': '4'}, date: '2026-12-11'), {
      'fibreG': '0',
    }, now);
    expect(missing, isNot(contains('tercatat')));
    expect(stale, isNot(contains('tercatat')));
  });
}
