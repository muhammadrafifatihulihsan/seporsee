import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/onboarding/presentation/screens/onboarding_style_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const OnboardingStyleScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 09 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Kembali'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Fokus'), findsOneWidget);
    expect(find.text('Alergi'), findsOneWidget);
    expect(find.text('Gaya'), findsOneWidget);
    expect(find.text('Sesuaikan gaya asisten & jurnalmu'), findsOneWidget);
    expect(find.text('Gaya penjelasan Asisten AI'), findsOneWidget);
    expect(find.text('Ringkas & mudah dipahami'), findsOneWidget);
    expect(find.text('Detail & lengkap'), findsOneWidget);
    expect(find.text('Jurnal makan harian'), findsOneWidget);
    expect(find.text('Aktifkan ringkasan di Beranda'), findsOneWidget);
    expect(find.text('Mulai Gunakan seporsee'), findsOneWidget);

    // Ketuk opsi Detail & lengkap.
    await tester.ensureVisible(find.text('Detail & lengkap'));
    await tester.tap(find.text('Detail & lengkap'));
    await tester.pump();

    // Ketuk Switch ringkasan di Beranda.
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.value, isFalse);
  });
}
