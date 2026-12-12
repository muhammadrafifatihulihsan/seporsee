import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:integration_test/integration_test.dart';
import 'package:seporsee/features/scan/data/on_device_scan_analyzer.dart';
import 'package:seporsee/features/scan/data/scan_image_preparation.dart';
import 'package:seporsee/features/scan/domain/entities/scan_models.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android menerima hidangan dan label serta menolak objek umum', (tester) async {
    await verifyNativeScanGate();
  });
}

/// Memeriksa aset sintetis tanpa membuat akun, jurnal, atau panggilan server.
Future<void> verifyNativeScanGate() async {
  const analyzer = MlKitOnDeviceScanAnalyzer();
  final directory = await Directory.systemTemp.createTemp('seporsee-mlkit-');
  try {
    final meal = await rootBundle.load('assets/images/riwayat/nasi_ayam_goreng.png');
    final mealFile = await File('${directory.path}/meal.png')
        .writeAsBytes(meal.buffer.asUint8List());
    final scannedMeal = await inspectScanPhoto(XFile(mealFile.path), analyzer);
    if (scannedMeal.attachment?.kind != ScanPhotoKind.meal) {
      throw StateError(
        'Hidangan ditolak. Sinyal model: ${scannedMeal.food.detectedLabels}; '
        '${scannedMeal.food.errorMessage}',
      );
    }

    final label = await _sampleImage([
      (text: 'INFORMASI NILAI GIZI', left: 32.0, top: 28.0),
      (text: 'Energi Total', left: 32.0, top: 100.0),
      (text: '140 kkal', left: 440.0, top: 100.0),
      (text: 'Natrium', left: 32.0, top: 175.0),
      (text: '110 mg', left: 440.0, top: 175.0),
    ]);
    final labelFile = await File('${directory.path}/label.png').writeAsBytes(label);
    final scannedLabel = await inspectScanPhoto(XFile(labelFile.path), analyzer);
    if (scannedLabel.attachment?.kind != ScanPhotoKind.product ||
        scannedLabel.label.parsedLabel?.energyKcal != 140 ||
        scannedLabel.label.parsedLabel?.sodiumMg != 110) {
      throw StateError('OCR gagal membaca energi dan natrium pada baris yang sesuai.');
    }

    final nonFood = await _sampleImage([
      (text: 'KARTU PERPUSTAKAAN', left: 32.0, top: 28.0),
      (text: 'Contoh teks untuk pengujian', left: 32.0, top: 100.0),
    ]);
    final otherFile = await File('${directory.path}/other.png').writeAsBytes(nonFood);
    final rejected = await inspectScanPhoto(XFile(otherFile.path), analyzer);
    if (rejected.attachment != null) throw StateError('Foto non-pangan lolos.');
  } finally {
    await directory.delete(recursive: true);
  }
}

Future<Uint8List> _sampleImage(
  List<({String text, double left, double top})> lines,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
  for (final line in lines) {
    final paragraph =
        (ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 42))
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF000000)))
              ..addText(line.text))
            .build();
    paragraph.layout(const ui.ParagraphConstraints(width: 690));
    canvas.drawParagraph(paragraph, ui.Offset(line.left, line.top));
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(760, 285);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}
