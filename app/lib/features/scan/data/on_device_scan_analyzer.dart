import 'package:flutter/foundation.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Hasil penyaringan awal ML Kit Object Detection untuk foto makanan.
final class FoodGateResult {
  /// Membuat [FoodGateResult].
  const FoodGateResult({
    required this.isFood,
    this.detectedLabels = const <String>[],
    this.skipped = false,
    this.errorMessage,
  });

  /// Bernilai `true` bila detektor lokal mengklasifikasikan foto sebagai makanan atau minuman.
  final bool isFood;

  /// Label mentah yang terdeteksi ML Kit di perangkat.
  final List<String> detectedLabels;

  /// Bernilai `true` pada platform tanpa ML Kit (Web / lingkungan uji).
  final bool skipped;

  /// Pesan galat lokal bila mesin ML Kit gagal membaca berkas gambar.
  final String? errorMessage;
}

/// Hasil penyaringan keamanan OCR on-device untuk foto label Informasi Nilai Gizi.
final class NutritionLabelGateResult {
  /// Membuat [NutritionLabelGateResult].
  const NutritionLabelGateResult({
    required this.isValidLabel,
    this.parsedLabel,
    this.hasIngredients = false,
    this.matchedKeywords = const <String>[],
    this.skipped = false,
    this.errorMessage,
  });

  /// Bernilai `true` bila foto memuat kata kunci/penanda Informasi Nilai Gizi yang memadai.
  final bool isValidLabel;

  /// Data angka gizi hasil pra-isi OCR bila terurai cukup lengkap.
  final ParsedNutritionLabel? parsedLabel;

  /// Teks komposisi yang memuat penanda bahan pangan.
  final bool hasIngredients;

  /// Daftar kata kunci nilai gizi yang ditemukan oleh OCR lokal.
  final List<String> matchedKeywords;

  /// Bernilai `true` pada platform tanpa ML Kit (Web / lingkungan uji).
  final bool skipped;

  /// Pesan galat lokal bila OCR gagal memproses gambar.
  final String? errorMessage;
}

/// Hasil ekstraksi angka Informasi Nilai Gizi dari OCR Latin lokal.
final class ParsedNutritionLabel {
  /// Membuat [ParsedNutritionLabel].
  const ParsedNutritionLabel({
    required this.rawText,
    required this.markerCount,
    this.matchedKeywords = const <String>[],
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

  /// Jumlah penanda nilai gizi numerik yang berhasil dikenali (minimal 2 untuk pra-isi).
  final int markerCount;

  /// Kata kunci tabel nilai gizi yang dikenali pada teks OCR.
  final List<String> matchedKeywords;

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

  /// Apakah teks memuat cukup bukti numerik tabel Informasi Nilai Gizi.
  bool get hasReliableEvidence => markerCount >= 2;

  /// Apakah teks memuat minimal 2 kata kunci atau penanda resmi label nilai gizi.
  bool get passesKeywordSecurityGate => hasReliableEvidence || matchedKeywords.length >= 2;
}

/// Kontrak analisis gambar lokal (ML Kit food gate & OCR Latin label gizi).
abstract interface class OnDeviceScanAnalyzer {
  /// Memeriksa apakah gambar di [imagePath] terindikasi makanan/minuman.
  Future<FoodGateResult> checkFoodEligibility({required String imagePath});

  /// Memeriksa apakah gambar di [imagePath] benar-benar memuat tabel Informasi Nilai Gizi via OCR lokal.
  Future<NutritionLabelGateResult> checkNutritionLabelEligibility({required String imagePath});

  /// Menjalankan OCR Latin lokal pada [imagePath] dan mengekstrak angka label gizi.
  Future<ParsedNutritionLabel?> recognizeNutritionLabel({required String imagePath});
}

/// Kata kunci kategori pangan/minuman ketat untuk ML Kit Image Labeling.
/// Sengaja mengecualikan objek non-pangan umum (mis. meja/botol kosong/piring kosong)
/// agar foto non-makanan diblokir sebelum dikirim ke server/LLM.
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
  'coffee',
  'tea',
  'milk',
  'juice',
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
  'pasta',
  'pizza',
  'burger',
  'sandwich',
  'sushi',
  'curry',
  'stew',
  'ice cream',
  'yogurt',
  'cheese',
  'sauce',
  'fried',
  'roast',
  'grill',
  'bean',
  'nut',
  'berry',
  'citrus',
  'apple',
  'banana',
  'potato',
  'tomato',
  'corn',
  'tofu',
  'tempeh',
};

const List<({String label, String pattern})> _nutritionKeywordSpecs =
    <({String label, String pattern})>[
      (label: 'informasi nilai gizi', pattern: r'informasi\s+nilai\s+gizi'),
      (label: 'nilai gizi', pattern: r'nilai\s+gizi'),
      (label: 'nutrition facts', pattern: r'nutrition\s+facts'),
      (label: 'takaran saji', pattern: r'takaran\s+saji'),
      (label: 'serving size', pattern: r'serving\s+size'),
      (label: 'sajian per kemasan', pattern: r'sajian\s+per\s+kemasan|servings?\s+per'),
      (label: 'energi', pattern: r'\b(?:energi(?:\s+total)?|energy|kalori|calories|kkal|kcal)\b'),
      (label: 'lemak', pattern: r'\b(?:lemak(?:\s+total|\s+jenuh)?|total\s+fat|saturated\s+fat)\b'),
      (label: 'protein', pattern: r'\bprotein\b'),
      (label: 'karbohidrat', pattern: r'\b(?:karbohidrat(?:\s+total)?|carbohydrates?)\b'),
      (label: 'gula', pattern: r'\b(?:gula(?:\s+total)?|sugars?)\b'),
      (label: 'serat', pattern: r'\b(?:serat(?:\s+pangan)?|dietary\s+fiber|fibre|fiber)\b'),
      (label: 'natrium/garam', pattern: r'\b(?:natrium|sodium|garam|salt)\b'),
      (label: '% AKG', pattern: r'(?:%\s*akg|\bakg\b|%\s*dv|daily\s+value)'),
    ];

/// Memeriksa apakah daftar [labels] dari ML Kit memuat kategori pangan/minuman.
bool matchesFoodLabels(Iterable<String> labels) {
  for (final raw in labels) {
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) continue;
    for (final keyword in _foodKeywords) {
      if (RegExp(r'\b' + keyword + r'\b').hasMatch(normalized)) {
        return true;
      }
    }
  }
  return false;
}

/// Membutuhkan judul komposisi dan lebih dari satu penanda bahan pangan.
bool hasPackagedFoodIngredients(String text) {
  final ingredients = RegExp(
    r'\b(?:komposisi|daftar bahan|ingredients)\s*:?\s*(.{12,450})',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(text)?.group(1);
  if (ingredients == null) return false;
  return RegExp(
        r'\b(?:gula|garam|tepung|minyak|susu|kedelai|gandum|kakao|air|beras|jagung|kopi|teh|sugar|salt|flour|milk|soy|water|oil|rice)\b',
        caseSensitive: false,
      ).allMatches(ingredients).map((match) => match[0]!.toLowerCase()).toSet().length >=
      2;
}

/// Mengekstrak daftar kata kunci tabel Informasi Nilai Gizi dari teks OCR mentah.
List<String> extractNutritionLabelKeywords(String rawText) {
  final cleaned = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (cleaned.isEmpty) return const <String>[];
  final matched = <String>[];
  for (final spec in _nutritionKeywordSpecs) {
    if (RegExp(spec.pattern, caseSensitive: false).hasMatch(cleaned)) {
      matched.add(spec.label);
    }
  }
  return matched;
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

  final matchedKeywords = extractNutritionLabelKeywords(cleaned);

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
    matchedKeywords: matchedKeywords,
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

/// Implementasi ML Kit di Android dan iOS. Platform tanpa detektor tidak meloloskan foto.
final class MlKitOnDeviceScanAnalyzer implements OnDeviceScanAnalyzer {
  /// Membuat [MlKitOnDeviceScanAnalyzer].
  const MlKitOnDeviceScanAnalyzer();

  bool get _isSupportedMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<FoodGateResult> checkFoodEligibility({required String imagePath}) async {
    if (!_isSupportedMobile) {
      return const FoodGateResult(isFood: false, skipped: true);
    }
    if (imagePath.trim().isEmpty) {
      return const FoodGateResult(
        isFood: false,
        errorMessage: 'Berkas foto tidak valid. Silakan potret ulang makanan Anda.',
      );
    }
    final detector = ObjectDetector(
      options: ObjectDetectorOptions(
        mode: DetectionMode.single,
        classifyObjects: true,
        multipleObjects: true,
      ),
    );
    try {
      final objects = await detector.processImage(InputImage.fromFilePath(imagePath));
      final texts = objects
          .expand((object) => object.labels)
          .where((label) => label.confidence >= 0.50)
          .map((label) => label.text)
          .toList(growable: false);
      // Fail-closed: wajib ada minimal satu label kategori makanan/minuman terdeteksi.
      final eligible = texts.isNotEmpty && matchesFoodLabels(texts);
      return FoodGateResult(
        isFood: eligible,
        detectedLabels: texts,
      );
    } catch (error) {
      return const FoodGateResult(
        isFood: false,
        errorMessage: 'Gagal memeriksa objek foto secara lokal. Silakan potret ulang dengan jelas.',
      );
    } finally {
      await detector.close();
    }
  }

  @override
  Future<NutritionLabelGateResult> checkNutritionLabelEligibility({
    required String imagePath,
  }) async {
    if (!_isSupportedMobile) {
      return const NutritionLabelGateResult(isValidLabel: false, skipped: true);
    }
    if (imagePath.trim().isEmpty) {
      return const NutritionLabelGateResult(
        isValidLabel: false,
        errorMessage: 'Berkas foto tidak valid. Silakan potret ulang label nilai gizi.',
      );
    }
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(InputImage.fromFilePath(imagePath));
      final blocks = [...recognized.blocks]
        ..sort((a, b) => a.boundingBox.top.compareTo(b.boundingBox.top));
      final text = blocks
          .expand((block) => block.lines)
          .map((line) {
            final words = [...line.elements]
              ..sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
            return words.map((word) => word.text).join(' ');
          })
          .join('\n');
      final parsed = parseNutritionLabelText(text);
      return NutritionLabelGateResult(
        isValidLabel: parsed.passesKeywordSecurityGate,
        parsedLabel: parsed.hasReliableEvidence ? parsed : null,
        hasIngredients: hasPackagedFoodIngredients(text),
        matchedKeywords: parsed.matchedKeywords,
      );
    } catch (error) {
      return const NutritionLabelGateResult(
        isValidLabel: false,
        errorMessage: 'Gagal membaca teks label secara lokal. Silakan potret ulang dengan jelas.',
      );
    } finally {
      await recognizer.close();
    }
  }

  @override
  Future<ParsedNutritionLabel?> recognizeNutritionLabel({required String imagePath}) async {
    final result = await checkNutritionLabelEligibility(imagePath: imagePath);
    return result.parsedLabel;
  }
}
