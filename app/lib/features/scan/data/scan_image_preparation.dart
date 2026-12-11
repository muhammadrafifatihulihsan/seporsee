import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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

/// Membedakan galat pemeriksaan lokal dari hasil yang tidak memuat pangan.
extension ScanPhotoInspection on InspectedScanPhoto {
  /// Bernilai `true` jika setidaknya satu pemeriksaan yang diminta tidak tersedia.
  bool get checkUnavailable =>
      food.skipped || label.skipped || food.errorMessage != null || label.errorMessage != null;
}

const _scanImages = MethodChannel('id.seporsee.app/scan-images');
const int _maxRawScanPhotoBytes = 64 * 1024 * 1024;
const int _maxUploadBytes = 5 * 1024 * 1024;
const int _maxSourcePixels = 200 * 1000 * 1000;
const int _maxAnalysisSide = 1920;
const int _maxUploadSide = 1280;

/// Memeriksa JPEG lokal yang ukurannya dibatasi sebelum menyiapkan unggahan.
Future<InspectedScanPhoto> inspectScanPhoto(
  XFile file,
  OnDeviceScanAnalyzer analyzer, {
  bool labelOnly = false,
}) async {
  if (kIsWeb) {
    return (
      attachment: null,
      food: const FoodGateResult(isFood: false, skipped: true),
      label: const NutritionLabelGateResult(isValidLabel: false, skipped: true),
    );
  }
  final int length;
  try {
    length = await file.length();
  } on FileSystemException {
    throw const FormatException('Berkas foto tidak bisa dibuka.');
  }
  if (length <= 0 || length > _maxRawScanPhotoBytes) {
    throw const FormatException('Ukuran foto tidak didukung.');
  }
  final prepared = await _normalizePhoto(file, maxSide: _maxAnalysisSide);
  final directory = await Directory.systemTemp.createTemp('seporsee-scan-');
  try {
    final normalized = await File('${directory.path}/scan.jpg').writeAsBytes(prepared.bytes);
    final food = labelOnly
        ? const FoodGateResult(isFood: false)
        : await analyzer
              .checkFoodEligibility(imagePath: normalized.path)
              .onError<PlatformException>(
                (_, _) => const FoodGateResult(
                  isFood: false,
                  errorMessage: 'Pemeriksaan makanan belum tersedia.',
                ),
              );
    final label = await analyzer
        .checkNutritionLabelEligibility(imagePath: normalized.path)
        .onError<PlatformException>(
          (_, _) => const NutritionLabelGateResult(
            isValidLabel: false,
            errorMessage: 'Pembacaan tulisan kemasan belum tersedia.',
          ),
        );
    final isProduct = !label.skipped && (label.isValidLabel || label.hasIngredients);
    if (!isProduct && (labelOnly || food.skipped || !food.isFood)) {
      return (attachment: null, food: food, label: label);
    }

    final bytes = prepared.longSide <= _maxUploadSide && prepared.bytes.length <= _maxUploadBytes
        ? prepared.bytes
        : (await _normalizePhoto(XFile(normalized.path), maxSide: _maxUploadSide)).bytes;
    if (bytes.length > _maxUploadBytes) {
      throw const FormatException('Foto hasil kompresi melebihi batas unggahan.');
    }
    return (
      attachment: (
        photo: ScanCapturedPhoto(bytes: bytes, contentType: 'image/jpeg', fileName: 'scan.jpg'),
        kind: isProduct ? ScanPhotoKind.product : ScanPhotoKind.meal,
      ),
      food: food,
      label: label,
    );
  } finally {
    try {
      await directory.delete(recursive: true);
    } on FileSystemException {
      debugPrint('Cache foto pindai belum bisa dibersihkan.');
    }
  }
}

Future<({Uint8List bytes, int longSide})> _normalizePhoto(
  XFile file, {
  required int maxSide,
}) async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    try {
      final result = await _scanImages.invokeMapMethod<String, Object>('normalizeJpeg', {
        'path': file.path,
        'maxSide': maxSide,
      });
      if (result case {'bytes': final Uint8List bytes, 'longSide': final int longSide}
          when bytes.isNotEmpty && longSide > 0 && longSide <= maxSide) {
        return (bytes: bytes, longSide: longSide);
      }
      throw const FormatException('Foto tidak bisa didekode.');
    } on MissingPluginException {
      // Android sebelum API 28 memakai dekoder Flutter.
    } on PlatformException catch (error) {
      debugPrint('Dekoder foto pindai gagal (${error.code}).');
      throw const FormatException('Format atau dimensi foto tidak didukung.');
    }
  }
  try {
    return await _prepareViaNativeCodec(await file.readAsBytes(), maxSide: maxSide);
  } on FileSystemException {
    throw const FormatException('Berkas foto tidak bisa dibuka.');
  }
}

/// Menghasilkan JPEG untuk unggahan dengan sisi terpanjang maksimal 1280 piksel.
Future<Uint8List> prepareScanImage(Uint8List bytes) async =>
    (await _prepareViaNativeCodec(bytes, maxSide: _maxUploadSide)).bytes;

Future<({Uint8List bytes, int longSide})> _prepareViaNativeCodec(
  Uint8List bytes, {
  required int maxSide,
}) async {
  if (bytes.isEmpty) {
    throw const FormatException('Foto kosong.');
  }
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
    codec = await descriptor.instantiateCodec(
      targetWidth: srcWidth >= srcHeight && srcWidth > maxSide ? maxSide : null,
      targetHeight: srcHeight > srcWidth && srcHeight > maxSide ? maxSide : null,
    );
    final frame = await codec.getNextFrame();
    decoded = frame.image;
    final rgba = await decoded.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (rgba == null) {
      throw const FormatException('Foto tidak bisa dibuka.');
    }
    final jpeg = await compute(_encodeRgbaToJpeg, (
      width: decoded.width,
      height: decoded.height,
      rgba: rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes),
      quality: maxSide == _maxUploadSide ? 82 : 92,
    ));
    return (
      bytes: jpeg,
      longSide: decoded.width >= decoded.height ? decoded.width : decoded.height,
    );
  } on Exception {
    throw const FormatException('Format atau dimensi foto tidak didukung.');
  } finally {
    decoded?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

Uint8List _encodeRgbaToJpeg(({int width, int height, Uint8List rgba, int quality}) input) {
  final canvas = image.Image.fromBytes(
    width: input.width,
    height: input.height,
    bytes: input.rgba.buffer,
    bytesOffset: input.rgba.offsetInBytes,
    numChannels: 4,
    order: image.ChannelOrder.rgba,
  );
  return image.encodeJpg(canvas, quality: input.quality);
}
