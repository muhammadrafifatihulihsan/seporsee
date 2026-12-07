import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_estimation_result_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const ScanEstimationResultScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 14 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Hasil estimasi'), findsOneWidget);
    expect(find.text('Edit porsi'), findsOneWidget);
    expect(find.text('Nasi Ayam Goreng & Tumis'), findsOneWidget);
    expect(find.text('Porsi sedang (~260 g) · Digoreng'), findsOneWidget);
    expect(find.text('Energi & makro'), findsOneWidget);
    expect(find.text('490–595 kkal'), findsOneWidget);
    expect(find.text('~540'), findsOneWidget);
    expect(find.text('~52 g'), findsOneWidget);
    expect(find.text('~22 g'), findsOneWidget);
    expect(find.text('~28 g'), findsOneWidget);
    expect(find.text('Serat pangan'), findsOneWidget);
    expect(find.text('Natrium'), findsOneWidget);
    expect(find.text('Catatan perhitungan'), findsOneWidget);

    // Ketuk tombol Edit porsi dan ubah ke Porsi besar.
    await tester.tap(find.text('Edit porsi'));
    await tester.pumpAndSettle();

    expect(find.text('Edit porsi & cara olah'), findsOneWidget);
    await tester.tap(find.text('Porsi besar (~360 g)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan porsi'));
    await tester.pumpAndSettle();

    expect(find.text('Porsi besar (~360 g) · Digoreng'), findsOneWidget);
    expect(find.text('~729'), findsOneWidget);

    // Tutup snackbar sebelum menekan tombol CTA.
    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tanya AI tentang makanan ini'));
    await tester.tap(find.text('Tanya AI tentang makanan ini'));
    await tester.pumpAndSettle();
    expect(
      find.text('Membuka Asisten AI untuk Nasi Ayam Goreng & Tumis...'),
      findsOneWidget,
    );

    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tambahkan ke Jurnal'));
    await tester.tap(find.text('Tambahkan ke Jurnal'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nasi Ayam Goreng & Tumis ditambahkan ke Jurnal'),
      findsOneWidget,
    );
  });
}
