import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:seporsee/features/scan/data/on_device_scan_analyzer.dart';
import 'package:seporsee/features/scan/data/scan_image_preparation.dart';

void main() {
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
