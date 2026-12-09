import 'package:flutter/foundation.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Hasil penyaringan awal on-device (ML Kit Image Labeling) untuk foto makanan.
final class FoodGateResult {
  /// Membuat [FoodGateResult].
  const FoodGateResult({
    required this.isFood,
    this.detectedLabels = const <String>[],
    this.skipped = false,
  });

  /// Bernilai `true` bila foto terindikasi makanan/minuman atau pengecekan dilewati.
  final bool isFood;

  /// Label mentah yang terdeteksi ML Kit di perangkat.
  final List<String> detectedLabels;

  /// Bernilai `true` pada platform tanpa ML Kit (Web / lingkungan uji).
  final bool skipped;
}

/// Hasil ekstraksi angka Informasi Nilai Gizi dari OCR Latin lokal.
final class ParsedNutritionLabel {
  /// Membuat [ParsedNutritionLabel].
  const ParsedNutritionLabel({
    required this.rawText,
    required this.markerCount,
    this.servingAmountGrams,
    this.servingsPerPack,
    this.energyKcal,
    this.fatGrams,
    this.saturatedFatGrams,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.sugarGrams,
    this.fiberGrams,
    this.sodiumMg,
    this.saltGrams,
  });

  /// Teks OCR mentah hasil pengenalan Latin.
  final String rawText;

  /// Jumlah penanda nilai gizi yang berhasil dikenali (minimal 2 untuk pra-isi).
  final int markerCount;

  /// Takaran saji dalam gram/ml bila terdeteksi.
  final double? servingAmountGrams;

  /// Jumlah sajian per kemasan bila terdeteksi.
  final double? servingsPerPack;

  /// Energi total (kkal).
  final double? energyKcal;

  /// Lemak total (g).
  final double? fatGrams;

  /// Lemak jenuh (g).
  final double? saturatedFatGrams;

  /// Protein (g).
  final double? proteinGrams;

  /// Karbohidrat total (g).
  final double? carbohydrateGrams;

  /// Gula total (g).
  final double? sugarGrams;

  /// Serat pangan (g).
  final double? fiberGrams;

  /// Natrium / Sodium (mg).
  final double? sodiumMg;

  /// Garam (g).
  final double? saltGrams;

  /// Apakah teks memuat cukup bukti tabel Informasi Nilai Gizi.
  bool get hasReliableEvidence => markerCount >= 2;
}

/// Kontrak analisis gambar lokal (ML Kit food gate & OCR Latin label gizi).
abstract interface class OnDeviceScanAnalyzer {
  /// Memeriksa apakah gambar di [imagePath] terindikasi makanan/minuman.
  Future<FoodGateResult> checkFoodEligibility({required String imagePath});

  /// Menjalankan OCR Latin lokal pada [imagePath] dan mengekstrak angka label gizi.
  Future<ParsedNutritionLabel?> recognizeNutritionLabel({required String imagePath});
}

const Set<String> _foodKeywords = <String>{
  'food',
  'dish',
  'cuisine',
  'meal',
  'snack',
  'drink',
  'beverage',
  'fruit',
  'vegetable',
  'fast food',
  'baked goods',
  'dessert',
  'ingredient',
  'produce',
  'meat',
  'seafood',
  'rice',
  'noodle',
  'bread',
  'soup',
  'salad',
  'tableware',
  'plate',
  'bowl',
  'coffee',
  'tea',
  'milk',
  'juice',
  'bottle',
  'packaged goods',
  'dairy',
  'egg',
  'chicken',
  'fish',
  'cake',
  'pastry',
  'chocolate',
  'cereal',
  'lunch',
  'breakfast',
  'dinner',
};

/// Memeriksa apakah daftar [labels] dari ML Kit memuat kategori pangan/minuman.
bool matchesFoodLabels(Iterable<String> labels) {
  for (final raw in labels) {
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) continue;
    for (final keyword in _foodKeywords) {
      if (normalized == keyword || normalized.contains(keyword)) {
        return true;
      }
    }
  }
  return false;
}

double? _extractDecimal(String source, RegExp pattern) {
  final match = pattern.firstMatch(source);
  final raw = match?.group(1);
  if (raw == null) return null;
  final normalized = raw.replaceAll(',', '.').trim();
  return double.tryParse(normalized);
}

/// Mengurai teks OCR Latin (Bahasa Indonesia & Inggris) menjadi angka label gizi.
ParsedNutritionLabel parseNutritionLabelText(String rawText) {
  final cleaned = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (cleaned.isEmpty) {
    return const ParsedNutritionLabel(rawText: '', markerCount: 0);
  }

  final serving = _extractDecimal(
    cleaned,
    RegExp(
      r'(?:takaran\s*saji|serving\s*size)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:g|gr|gram|ml)',
      caseSensitive: false,
    ),
  );
  final packServings =
      _extractDecimal(
        cleaned,
        RegExp(
          r'(\d+(?:[.,]\d+)?)\s*(?:sajian\s*per\s*kemasan|servings?\s*per\s*(?:pack|container))',
          caseSensitive: false,
        ),
      ) ??
      _extractDecimal(
        cleaned,
        RegExp(
          r'(?:jumlah\s*sajian(?:\s*per\s*kemasan)?|sajian\s*per\s*kemasan|servings?\s*per\s*(?:pack|container))\s*[:=\-]?\s*(\d+(?:[.,]\d+)?)',
          caseSensitive: false,
        ),
      );
  final energy = _extractDecimal(
    cleaned,
    RegExp(
      r'(?:energi\s*total|energi|energy|calories|kalori)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:kkal|kcal)?',
      caseSensitive: false,
    ),
  );
  final saturatedFat = _extractDecimal(
    cleaned,
    RegExp(
      r'(?:lemak\s*jenuh|saturated\s*fat)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:g|gr)',
      caseSensitive: false,
    ),
  );
  final fat = _extractDecimal(
    cleaned,
    RegExp(
      r'(?:lemak\s*total|total\s*fat)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:g|gr)',
      caseSensitive: false,
    ),
  );
  final protein = _extractDecimal(
    cleaned,
    RegExp(r'(?:protein)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:g|gr)', caseSensitive: false),
  );
  final carb = _extractDecimal(
    cleaned,
    RegExp(
      r'(?:karbohidrat\s*total|karbohidrat|total\s*carbohydrate|carbohydrate)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:g|gr)',
      caseSensitive: false,
    ),
  );
  final sugar = _extractDecimal(
    cleaned,
    RegExp(
      r'(?:gula\s*total|gula|total\s*sugars?|sugars?)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:g|gr)',
      caseSensitive: false,
    ),
  );
  final fiber = _extractDecimal(
    cleaned,
    RegExp(
      r'(?:serat\s*pangan|serat|dietary\s*fiber|fiber|fibre)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:g|gr)',
      caseSensitive: false,
    ),
  );
  final sodium = _extractDecimal(
    cleaned,
    RegExp(
      r'(?:garam\s*\(?\s*natrium\s*\)?|natrium|sodium)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*mg',
      caseSensitive: false,
    ),
  );
  final salt = _extractDecimal(
    cleaned,
    RegExp(r'(?:garam|salt)[^\d]{0,16}(\d+(?:[.,]\d+)?)\s*(?:g|gr)\b', caseSensitive: false),
  );

  final found = <double?>[
    serving,
    packServings,
    energy,
    fat,
    saturatedFat,
    protein,
    carb,
    sugar,
    fiber,
    sodium,
    salt,
  ].where((value) => value != null).length;

  return ParsedNutritionLabel(
    rawText: cleaned,
    markerCount: found,
    servingAmountGrams: serving,
    servingsPerPack: packServings,
    energyKcal: energy,
    fatGrams: fat,
    saturatedFatGrams: saturatedFat,
    proteinGrams: protein,
    carbohydrateGrams: carb,
    sugarGrams: sugar,
    fiberGrams: fiber,
    sodiumMg: sodium,
    saltGrams: salt,
  );
}

/// Implementasi ML Kit on-device untuk Android & iOS (otomatis dilewati aman pada Web/test).
final class MlKitOnDeviceScanAnalyzer implements OnDeviceScanAnalyzer {
  /// Membuat [MlKitOnDeviceScanAnalyzer].
  const MlKitOnDeviceScanAnalyzer();

  bool get _isSupportedMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<FoodGateResult> checkFoodEligibility({required String imagePath}) async {
    if (!_isSupportedMobile || imagePath.trim().isEmpty) {
      return const FoodGateResult(isFood: true, skipped: true);
    }
    final labeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.45));
    try {
      final labels = await labeler.processImage(InputImage.fromFilePath(imagePath));
      final texts = labels.map((item) => item.label).toList(growable: false);
      return FoodGateResult(
        isFood: texts.isEmpty || matchesFoodLabels(texts),
        detectedLabels: texts,
      );
    } catch (_) {
      return const FoodGateResult(isFood: true, skipped: true);
    } finally {
      await labeler.close();
    }
  }

  @override
  Future<ParsedNutritionLabel?> recognizeNutritionLabel({required String imagePath}) async {
    if (!_isSupportedMobile || imagePath.trim().isEmpty) return null;
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(InputImage.fromFilePath(imagePath));
      final parsed = parseNutritionLabelText(recognized.text);
      return parsed.hasReliableEvidence ? parsed : null;
    } catch (_) {
      return null;
    } finally {
      await recognizer.close();
    }
  }
}
