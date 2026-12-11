import 'dart:ui' as ui;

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

const int _maxRawScanPhotoBytes = 32 * 1024 * 1024;
const int _maxSourcePixels = 200 * 1000 * 1000;
const int _maxUploadSide = 1280;

/// Memeriksa foto asli sebelum mengompresi untuk unggahan.
Future<InspectedScanPhoto> inspectScanPhoto(
  XFile file,
  OnDeviceScanAnalyzer analyzer, {
  bool labelOnly = false,
}) async {
  final length = await file.length();
  if (length <= 0 || length > _maxRawScanPhotoBytes) {
    throw const FormatException('Ukuran foto tidak didukung.');
  }
  final (food, label) = await (
    analyzer.checkFoodEligibility(imagePath: file.path),
    analyzer.checkNutritionLabelEligibility(imagePath: file.path),
  ).wait;
  final isProduct = !label.skipped && (label.isValidLabel || label.hasIngredients);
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
///
/// Menggunakan dekoder gambar native Flutter (`dart:ui`) agar foto kamera
/// modern (JPEG dengan marker DRI/RST perangkat keras, UltraHDR/MPF, HEIC,
/// WebP, PNG, serta resolusi 50 MP+) dapat didekode dan diperkecil secara
/// hemat memori dengan orientasi EXIF otomatis.
Future<Uint8List> prepareScanImage(Uint8List bytes) async {
  if (bytes.isEmpty) {
    throw const FormatException('Foto kosong.');
  }
  try {
    return await _prepareViaNativeCodec(bytes);
  } catch (error) {
    debugPrint('Native image codec fallback triggered: $error');
    return compute(_encodeScanJpegFallback, bytes);
  }
}

Future<Uint8List> _prepareViaNativeCodec(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? decoded;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final srcWidth = descriptor.width;
    final srcHeight = descriptor.height;
    if (srcWidth <= 0 || srcHeight <= 0 || srcWidth * srcHeight > _maxSourcePixels) {
      throw const FormatException('Dimensi foto tidak didukung.');
    }
    final int? targetWidth;
    final int? targetHeight;
    if (srcWidth >= srcHeight && srcWidth > _maxUploadSide) {
      targetWidth = _maxUploadSide;
      targetHeight = null;
    } else if (srcHeight > srcWidth && srcHeight > _maxUploadSide) {
      targetWidth = null;
      targetHeight = _maxUploadSide;
    } else {
      targetWidth = null;
      targetHeight = null;
    }
    codec = await descriptor.instantiateCodec(
      targetWidth: targetWidth,
      targetHeight: targetHeight,
    );
    final frame = await codec.getNextFrame();
    decoded = frame.image;
    final rgba = await decoded.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (rgba == null) {
      throw const FormatException('Foto tidak bisa dibuka.');
    }
    final pixels = Uint8List.fromList(
      rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes),
    );
    return await compute(_encodeRgbaToJpeg, (
      width: decoded.width,
      height: decoded.height,
      rgba: pixels,
    ));
  } finally {
    decoded?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

Uint8List _encodeRgbaToJpeg(({int width, int height, Uint8List rgba}) input) {
  final canvas = image.Image.fromBytes(
    width: input.width,
    height: input.height,
    bytes: input.rgba.buffer,
    bytesOffset: input.rgba.offsetInBytes,
    numChannels: 4,
    order: image.ChannelOrder.rgba,
  );
  return image.encodeJpg(canvas, quality: 82);
}

Uint8List _encodeScanJpegFallback(Uint8List bytes) {
  final decoded = image.decodeImage(bytes);
  if (decoded == null || decoded.width * decoded.height > _maxSourcePixels) {
    throw const FormatException('Foto terlalu besar atau formatnya tidak didukung.');
  }
  final oriented = image.bakeOrientation(decoded)..exif = image.ExifData();
  final longest = oriented.width > oriented.height ? oriented.width : oriented.height;
  final resized = longest <= _maxUploadSide
      ? oriented
      : image.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? _maxUploadSide : null,
          height: oriented.height > oriented.width ? _maxUploadSide : null,
          interpolation: image.Interpolation.average,
        );
  return image.encodeJpg(resized, quality: 82);
}
