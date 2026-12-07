import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_nutrition_label_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const ScanNutritionLabelScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 15 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Label gizi kemasan'), findsOneWidget);
    expect(find.text('Terdeteksi otomatis'), findsOneWidget);
    expect(find.text('Biskuit Gandum Oat (120 g)'), findsOneWidget);
    expect(find.text('Informasi nilai gizi'), findsOneWidget);
    expect(find.text('140 kkal'), findsOneWidget);
    expect(find.text('6 g'), findsOneWidget);
    expect(find.text('5 g'), findsOneWidget);
    expect(find.text('110 mg'), findsOneWidget);
    expect(find.text('3 g / 2,5 g'), findsOneWidget);
    expect(
      find.text('Sekitar ~560 kkal, 24 g gula, dan 440 mg natrium.'),
      findsOneWidget,
    );

    // Ketuk baris Gula untuk koreksi angka.
    await tester.ensureVisible(find.text('Gula'));
    await tester.tap(find.text('Gula'));
    await tester.pumpAndSettle();

    expect(find.text('Koreksi Gula'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '8');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('8 g'), findsOneWidget);
    expect(
      find.text('Sekitar ~560 kkal, 32 g gula, dan 440 mg natrium.'),
      findsOneWidget,
    );

    // Ketuk tombol Edit semua.
    await tester.ensureVisible(find.text('Edit semua'));
    await tester.tap(find.text('Edit semua'));
    await tester.pumpAndSettle();
    expect(find.text('Edit semua nilai gizi'), findsOneWidget);
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    // Ketuk tombol CTA utama.
    await tester.ensureVisible(find.text('Konfirmasi dan Tanya AI'));
    await tester.tap(find.text('Konfirmasi dan Tanya AI'));
    await tester.pumpAndSettle();
    expect(
      find.text('Label gizi dikonfirmasi. Mengirim ke Asisten AI...'),
      findsOneWidget,
    );

    // Tutup snackbar sebelumnya agar tidak menutupi tombol di bawahnya.
    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // Ketuk tombol Tambahkan ke Jurnal.
    await tester.ensureVisible(find.text('Tambahkan ke Jurnal'));
    await tester.tap(find.text('Tambahkan ke Jurnal'));
    await tester.pumpAndSettle();
    expect(
      find.text('Biskuit Gandum Oat ditambahkan ke Jurnal'),
      findsOneWidget,
    );
  });
}
