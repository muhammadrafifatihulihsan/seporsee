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
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(buildTestApp());

    final viewfinder = tester.getSize(find.byKey(const Key('scan_camera_viewfinder')));
    expect(viewfinder.aspectRatio, closeTo(3 / 4, 0.01));
    expect(find.text('Foto makanan atau label gizi'), findsOneWidget);
    expect(find.text('Pratinjau kamera'), findsOneWidget);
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
    expect(find.text('Masuk untuk memindai foto.'), findsOneWidget);
  });
}
