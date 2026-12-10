import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_portion_confirm_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const ScanPortionConfirmScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 13 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Detail makanan'), findsOneWidget);
    expect(find.text('Foto ulang'), findsOneWidget);
    expect(find.text('Foto'), findsOneWidget);
    expect(find.text('Detail'), findsOneWidget);
    expect(find.text('Hasil'), findsOneWidget);
    expect(find.text('Makanan terdeteksi'), findsOneWidget);
    expect(find.text('Foto siap dianalisis AI'), findsOneWidget);
    expect(find.text('Ukuran porsi'), findsOneWidget);
    expect(find.text('Cara pengolahan'), findsOneWidget);
    expect(find.text('Deskripsi tambahan'), findsOneWidget);
    expect(find.text('Analisis dengan AI'), findsOneWidget);

    // Ketuk opsi ukuran porsi dan cara pengolahan.
    await tester.tap(find.text('Besar'));
    await tester.pump();
    await tester.tap(find.text('Dipanggang'));
    await tester.pump();

    // Ketuk tombol Foto ulang.
    await tester.tap(find.text('Foto ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Membuka kamera untuk foto ulang'), findsOneWidget);

    // Ketuk tombol mikrofon.
    await tester.ensureVisible(find.byKey(const Key('scan_portion_mic_button')));
    await tester.tap(find.byKey(const Key('scan_portion_mic_button')));
    await tester.pumpAndSettle();
    expect(find.text('Sedang mendengarkan...'), findsOneWidget);
  });
}
