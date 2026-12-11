import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;
import 'package:image_picker/image_picker.dart';

import '../domain/entities/scan_models.dart';
import 'on_device_scan_analyzer.dart';

/// Bukti pemeriksaan lokal dan lampiran yang telah dinormalisasi, bila diterima.
typedef InspectedScanPhoto = ({
  ScanComparisonPhoto? attachment,
  FoodGateResult food,
  NutritionLabelGateResult label,
});

/// Memeriksa foto asli sebelum mengompresi untuk unggahan.
Future<InspectedScanPhoto> inspectScanPhoto(
  XFile file,
  OnDeviceScanAnalyzer analyzer, {
  bool labelOnly = false,
}) async {
  final length = await file.length();
  if (length <= 0 || length > 20 * 1024 * 1024) {
    throw const FormatException('Ukuran foto tidak didukung.');
  }
  final (food, label) = await (
    analyzer.checkFoodEligibility(imagePath: file.path),
    analyzer.checkNutritionLabelEligibility(imagePath: file.path),
  ).wait;
  final isProduct =
      !label.skipped && (label.parsedLabel?.hasReliableEvidence == true || label.hasIngredients);
  if (!isProduct && (labelOnly || food.skipped || !food.isFood)) {
    return (attachment: null, food: food, label: label);
  }
  final bytes = await prepareScanImage(await file.readAsBytes());
  return (
    attachment: (
      photo: ScanCapturedPhoto(bytes: bytes, contentType: 'image/jpeg', fileName: 'scan.jpg'),
      kind: isProduct ? ScanPhotoKind.product : ScanPhotoKind.meal,
    ),
    food: food,
    label: label,
  );
}

/// Normalisasi foto setelah ML Kit, sebelum unggah. Enkode ulang membuang EXIF.
Future<Uint8List> prepareScanImage(Uint8List bytes) => compute(_encodeScanJpeg, bytes);

Uint8List _encodeScanJpeg(Uint8List bytes) {
  final decoder = image.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (decoder == null ||
      info == null ||
      info.numFrames != 1 ||
      info.width * info.height > 24000000) {
    throw const FormatException('Foto terlalu besar atau formatnya tidak didukung.');
  }
  final decoded = decoder.decodeFrame(0);
  if (decoded == null) throw const FormatException('Foto tidak bisa dibuka.');
  final oriented = image.bakeOrientation(decoded)..exif = image.ExifData();
  const maxSide = 1280;
  final longest = oriented.width > oriented.height ? oriented.width : oriented.height;
  final resized = longest <= maxSide
      ? oriented
      : image.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? maxSide : null,
          height: oriented.height > oriented.width ? maxSide : null,
          interpolation: image.Interpolation.average,
        );
  return image.encodeJpg(resized, quality: 82);
}
