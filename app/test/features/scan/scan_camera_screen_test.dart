import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_camera_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const ScanCameraScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 12 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Foto makanan atau label gizi'), findsOneWidget);
    expect(find.text('Objek terdeteksi'), findsOneWidget);
    expect(find.text('Deteksi otomatis aktif'), findsOneWidget);
    expect(
      find.text('Kenali hidangan atau baca label gizi kemasan'),
      findsOneWidget,
    );
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Jepret'), findsOneWidget);

    // Ketuk tombol lampu kilat.
    await tester.tap(find.byTooltip('Lampu kilat'));
    await tester.pumpAndSettle();
    expect(find.text('Lampu kilat aktif'), findsOneWidget);

    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // Ketuk tombol Galeri.
    await tester.tap(find.byKey(const Key('scan_camera_gallery_button')));
    await tester.pumpAndSettle();
    expect(find.text('Membuka galeri foto'), findsOneWidget);
  });
}
