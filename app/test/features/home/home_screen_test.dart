import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/core/widgets/seporsee_brand_mark.dart';
import 'package:seporsee/features/home/presentation/screens/home_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const HomeScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 10 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.byType(SeporseeHorizontalLockup), findsOneWidget);
    expect(find.bySemanticsLabel('seporsee'), findsOneWidget);
    expect(find.text('Ringkasan gizi hari ini'), findsOneWidget);
    expect(find.text('TKPI Kemenkes'), findsOneWidget);
    expect(find.text('Scan Makanan'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Asisten Gizi AI'), findsOneWidget);
    expect(find.text('Label Gizi Kemasan'), findsOneWidget);
    expect(find.text('Tren energi mingguan'), findsOneWidget);
    expect(find.text('7 hari'), findsOneWidget);
    expect(find.text('1.650 kkal'), findsOneWidget);
    expect(find.text('Nasi Ayam Goreng & Tumis'), findsOneWidget);

    // Ketuk tombol Galeri.
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    expect(find.text('Membuka galeri foto'), findsOneWidget);

    // Ketuk pill 7 hari untuk toggle ke 14 hari.
    await tester.ensureVisible(find.text('7 hari'));
    await tester.tap(find.text('7 hari'));
    await tester.pump();
    expect(find.text('14 hari'), findsOneWidget);
  });
}
