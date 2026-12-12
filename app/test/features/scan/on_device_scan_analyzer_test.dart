import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:image_picker/image_picker.dart';
import 'package:seporsee/features/scan/data/on_device_scan_analyzer.dart';
import 'package:seporsee/features/scan/data/scan_image_preparation.dart';
import 'package:seporsee/features/scan/domain/entities/scan_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('OCR menyusun kolom nama dan angka dalam baris yang sama', () {
    final ordered = readLatinOcrRows([
      (text: '110 mg', left: 50, top: 34, bottom: 44),
      (text: 'ENERGI TOTAL', left: 10, top: 19, bottom: 29),
      (text: '140 kkal', left: 50, top: 21, bottom: 31),
      (text: 'NATRIUM', left: 10, top: 35, bottom: 45),
    ]);
    final label = parseNutritionLabelText(ordered);
    expect(label.energyKcal, 140);
    expect(label.sodiumMg, 110);
    expect(parseNutritionLabelText('Energi 2026').energyKcal, isNull);
  });

  test('Image Labeling menerima dua sinyal pangan dan menolak aksesori', () {
    expect(
      hasWholeImageFoodEvidence([
        (label: 'Cuisine', confidence: 0.60),
        (label: 'Meal', confidence: 0.55),
      ]),
      isTrue,
    );
    expect(
      hasWholeImageFoodEvidence([
        (label: 'Meal', confidence: 0.55),
        (label: 'Coffee cup', confidence: 0.90),
        (label: 'Tableware', confidence: 0.90),
      ]),
      isFalse,
    );
  });

  test('OCR meluruskan baris tabel miring sebelum memasangkan karbohidrat', () {
    final ordered = readLatinOcrRows([
      (text: 'Protein', left: 28, top: 178, bottom: 195),
      (text: '0 g', left: 162, top: 189, bottom: 206),
      (text: 'Karbohidrat total', left: 25, top: 197, bottom: 214),
      (text: '5 g', left: 161, top: 207, bottom: 225),
      (text: '2%', left: 198, top: 211, bottom: 228),
    ], slope: 0.06);
    final label = parseNutritionLabelText(ordered);
    expect(label.proteinGrams, 0);
    expect(label.carbohydrateGrams, 5);
    expect(parseNutritionLabelText('Protein\n5 g').proteinGrams, isNull);
  });

  test('foto unggahan dinormalisasi menjadi JPEG dengan rasio asli dan batas 1280 px', () async {
    final original = image.encodePng(image.Image(width: 900, height: 1800));
    final jpeg = await prepareScanImage(original);
    final decoded = image.decodeJpg(jpeg)!;
    expect(decoded.width, 640);
    expect(decoded.height, 1280);
  });

  test('prepareScanImage tetap memproses JPEG kamera dengan marker restart RST0', () async {
    final base = image.encodeJpg(image.Image(width: 64, height: 64));
    var sosIdx = -1;
    for (var i = 2; i < base.length - 4; i++) {
      if (base[i] == 0xFF && base[i + 1] == 0xDA) {
        sosIdx = i;
        break;
      }
    }
    expect(sosIdx, greaterThan(0));
    final sosLen = (base[sosIdx + 2] << 8) | base[sosIdx + 3];
    final entropyStart = sosIdx + 2 + sosLen;
    final withRst = Uint8List.fromList([
      ...base.sublist(0, entropyStart + 2),
      0xFF,
      0xD0,
      0x00,
      0x01,
      ...base.sublist(entropyStart + 2),
    ]);

    final jpeg = await prepareScanImage(withRst);
    final decoded = image.decodeJpg(jpeg)!;
    expect(decoded.width, 64);
    expect(decoded.height, 64);
  });

  test('inspectScanPhoto menerima label nilai gizi valid walau angka parsial', () async {
    final dir = await Directory.systemTemp.createTemp('seporsee-scan-test-');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/label.jpg';
    await File(path).writeAsBytes(image.encodeJpg(image.Image(width: 300, height: 400)));

    final inspected = await inspectScanPhoto(XFile(path), _FakeScanAnalyzer());
    expect(inspected.attachment, isNotNull);
    expect(inspected.attachment?.kind, ScanPhotoKind.product);
  });

  test('pindai otomatis memilih produk saat kedua sinyal cocok', () async {
    final png = image.encodePng(image.Image(width: 100, height: 150));

    final inspected = await inspectScanPhoto(XFile.fromData(png), _FakeScanAnalyzer(isFood: true));

    expect(inspected.food.isFood, isTrue);
    expect(inspected.attachment?.kind, ScanPhotoKind.product);
  });

  test('foto asli dinormalisasi dan OCR tetap dapat meloloskan foto saat detektor gagal', () async {
    final dir = await Directory.systemTemp.createTemp('seporsee-scan-test-');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/original.png';
    await File(path).writeAsBytes(image.encodePng(image.Image(width: 120, height: 150)));
    final analyzer = _FakeScanAnalyzer(failFood: true);

    final inspected = await inspectScanPhoto(XFile(path), analyzer);

    expect(inspected.attachment?.kind, ScanPhotoKind.product);
    expect(analyzer.checkedPath, isNot(path));
    expect(analyzer.checkedJpeg, isTrue);
    expect(await File(analyzer.checkedPath!).exists(), isFalse);
    expect(await File(path).exists(), isTrue);
  });

  test('berkas rusak gagal dibuka sebelum pemeriksaan lokal', () async {
    final dir = await Directory.systemTemp.createTemp('seporsee-scan-test-');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/broken.jpg';
    await File(path).writeAsString('not a photo');
    final analyzer = _FakeScanAnalyzer();

    await expectLater(inspectScanPhoto(XFile(path), analyzer), throwsFormatException);
    expect(analyzer.checkedPath, isNull);
  });

  test('foto Android di atas 32 MiB bisa dinormalisasi langsung dari berkas', () async {
    final dir = await Directory.systemTemp.createTemp('seporsee-scan-test-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/large.jpg');
    final handle = await file.open(mode: FileMode.write);
    await handle.truncate(42 * 1024 * 1024);
    await handle.close();

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('id.seporsee.app/scan-images');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'normalizeJpeg');
      expect(call.arguments, {'path': file.path, 'maxSide': 1920});
      return {
        'bytes': image.encodeJpg(image.Image(width: 120, height: 150)),
        'longSide': 150,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final inspected = await inspectScanPhoto(XFile(file.path), _FakeScanAnalyzer());

    expect(inspected.attachment?.kind, ScanPhotoKind.product);
  });

  test('Image Labeling mengenali kelas makanan ML Kit seperti Pho dan Supper', () {
    expect(hasWholeImageFoodEvidence([(label: 'Pho', confidence: 0.72)]), isTrue);
    expect(hasWholeImageFoodEvidence([(label: 'Supper', confidence: 0.70)]), isTrue);
  });

  test('komposisi pangan memerlukan judul dan dua bahan yang berbeda', () {
    expect(hasPackagedFoodIngredients('Komposisi: tepung gandum, gula, garam.'), isTrue);
    expect(hasPackagedFoodIngredients('Komposisi: warna biru, ukuran sedang.'), isFalse);
    expect(hasPackagedFoodIngredients('Iklan: tinggi protein dan rendah gula.'), isFalse);
    expect(matchesFoodLabels(['nonfood', 'foodware']), isFalse);
  });

  group('matchesFoodLabels (ML Kit food gate)', () {
    test('menerima label makanan, minuman, buah, dan hidangan', () {
      expect(matchesFoodLabels(const <String>['Food', 'Rice']), isTrue);
      expect(matchesFoodLabels(const <String>['Beverage', 'Drink']), isTrue);
      expect(matchesFoodLabels(const <String>['Baked goods']), isTrue);
    });

    test('menolak objek non-makanan seperti kendaraan, furnitur, atau botol kosong', () {
      expect(matchesFoodLabels(const <String>['Laptop', 'Desk', 'Chair']), isFalse);
      expect(matchesFoodLabels(const <String>['Car', 'Road']), isFalse);
      expect(matchesFoodLabels(const <String>['Bottle', 'Tableware']), isFalse);
      expect(matchesFoodLabels(const <String>[]), isFalse);
    });
  });

  group('parseNutritionLabelText (OCR Latin lokal)', () {
    test('mengurai tabel Informasi Nilai Gizi berbahasa Indonesia dengan koma desimal', () {
      const sample = '''
        INFORMASI NILAI GIZI
        Takaran Saji 30 g
        4 Sajian per Kemasan
        Energi Total 140 kkal
        Lemak Total 5 g
        Lemak Jenuh 2,5 g
        Protein 3 g
        Karbohidrat Total 20 g
        Serat Pangan 2,5 g
        Gula 6 g
        Garam (Natrium) 110 mg
      ''';
      final parsed = parseNutritionLabelText(sample);
      expect(parsed.hasReliableEvidence, isTrue);
      expect(parsed.servingAmountGrams, 30);
      expect(parsed.servingsPerPack, 4);
      expect(parsed.energyKcal, 140);
      expect(parsed.fatGrams, 5);
      expect(parsed.saturatedFatGrams, 2.5);
      expect(parsed.proteinGrams, 3);
      expect(parsed.carbohydrateGrams, 20);
      expect(parsed.fiberGrams, 2.5);
      expect(parsed.sugarGrams, 6);
      expect(parsed.sodiumMg, 110);
    });

    test('menolak teks tanpa bukti penanda nilai gizi yang memadai', () {
      final parsed = parseNutritionLabelText('Halo dunia ini bukan tabel kemasan');
      expect(parsed.hasReliableEvidence, isFalse);
      expect(parsed.passesKeywordSecurityGate, isFalse);
      expect(parsed.markerCount, 0);
      expect(parsed.matchedKeywords, isEmpty);
    });

    test('meloloskan saringan kata kunci ketika minimal 2 kata kunci nilai gizi terbaca', () {
      final parsed = parseNutritionLabelText('INFORMASI NILAI GIZI\nTakaran Saji\nEnergi Total');
      expect(parsed.passesKeywordSecurityGate, isTrue);
      expect(parsed.matchedKeywords.length, greaterThanOrEqualTo(2));
    });
  });
}

final class _FakeScanAnalyzer implements OnDeviceScanAnalyzer {
  _FakeScanAnalyzer({this.failFood = false, this.isFood = false});

  final bool failFood;
  final bool isFood;
  String? checkedPath;
  bool? checkedJpeg;

  @override
  Future<FoodGateResult> checkFoodEligibility({required String imagePath}) async {
    if (failFood) throw PlatformException(code: 'object_detection_failed');
    return FoodGateResult(isFood: isFood);
  }

  @override
  Future<NutritionLabelGateResult> checkNutritionLabelEligibility({
    required String imagePath,
  }) async {
    checkedPath = imagePath;
    checkedJpeg =
        image.findDecoderForData(await File(imagePath).readAsBytes()) is image.JpegDecoder;
    return const NutritionLabelGateResult(
      isValidLabel: true,
      matchedKeywords: ['informasi nilai gizi', 'takaran saji', 'energi'],
    );
  }

  @override
  Future<ParsedNutritionLabel?> recognizeNutritionLabel({required String imagePath}) async => null;
}
