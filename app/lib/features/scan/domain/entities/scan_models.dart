import 'dart:typed_data';

/// Ukuran porsi hidangan yang didukung backend `POST /v1/scans` (`kind: "meal"`).
enum ScanPortionSize {
  /// Porsi kecil (~0.7x).
  small('small', 'Kecil'),

  /// Porsi sedang (1.0x).
  medium('medium', 'Sedang'),

  /// Porsi besar (~1.35x).
  large('large', 'Besar'),

  /// Porsi gram kustom (`portionGrams` wajib `1..5000`).
  grams('grams', 'Gram');

  const ScanPortionSize(this.apiValue, this.label);

  /// Nilai string API.
  final String apiValue;

  /// Label tampilan Bahasa Indonesia.
  final String label;

  /// Memetakan string API atau label Indonesia ke [ScanPortionSize].
  static ScanPortionSize fromValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final item in values) {
      if (item.apiValue == normalized || item.label.toLowerCase() == normalized) {
        return item;
      }
    }
    return ScanPortionSize.medium;
  }
}

/// Cara pengolahan utama hidangan sesuai kontrak `cookingMethods` API.
enum ScanCookingMethod {
  /// Digoreng.
  fried('fried', 'Digoreng'),

  /// Direbus.
  boiled('boiled', 'Direbus'),

  /// Dipanggang.
  grilled('grilled', 'Dipanggang'),

  /// Ditumis.
  sauteed('sauteed', 'Ditumis');

  const ScanCookingMethod(this.apiValue, this.label);

  /// Nilai string API.
  final String apiValue;

  /// Label tampilan Bahasa Indonesia.
  final String label;

  /// Memetakan string API atau label Indonesia ke [ScanCookingMethod].
  static ScanCookingMethod fromValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final item in values) {
      if (item.apiValue == normalized || item.label.toLowerCase() == normalized) {
        return item;
      }
    }
    return ScanCookingMethod.fried;
  }
}

/// Foto hasil tangkapan kamera atau galeri yang siap diunggah sebagai biner mentah.
final class ScanCapturedPhoto {
  /// Membuat [ScanCapturedPhoto].
  const ScanCapturedPhoto({
    required this.bytes,
    required this.contentType,
    required this.fileName,
  });

  /// Isi byte gambar (`image/jpeg` atau `image/png`, maks 5 MB).
  final Uint8List bytes;

  /// Tipe MIME terverifikasi (`image/jpeg` atau `image/png`).
  final String contentType;

  /// Nama berkas tampilan.
  final String fileName;
}

/// Jenis foto yang diterima pemeriksaan lokal untuk perbandingan.
enum ScanPhotoKind {
  /// Hidangan siap santap.
  meal,

  /// Produk kemasan dengan komposisi atau informasi nilai gizi yang terbaca.
  product,
}

/// Lampiran yang telah lolos pemeriksaan dan siap dikirim setelah pengguna memilih dua foto.
typedef ScanComparisonPhoto = ({ScanCapturedPhoto photo, ScanPhotoKind kind});

/// Respons unggah media privat (`POST /v1/media/uploads`).
final class UploadedMediaResult {
  /// Membuat [UploadedMediaResult].
  const UploadedMediaResult({
    required this.mediaId,
    required this.purpose,
    required this.contentType,
    required this.byteSize,
    required this.expiresAt,
  });

  /// Menguraikan respons `201` dari `POST /v1/media/uploads`.
  factory UploadedMediaResult.fromJson(Map<String, dynamic> json) {
    return UploadedMediaResult(
      mediaId: json['mediaId'] as String,
      purpose: json['purpose'] as String? ?? 'scan_draft',
      contentType: json['contentType'] as String? ?? 'image/jpeg',
      byteSize: (json['byteSize'] as num?)?.toInt() ?? 0,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }

  /// ID objek media privat di server (UUID).
  final String mediaId;

  /// Tujuan media (`scan_draft` atau `journal_photo`).
  final String purpose;

  /// Tipe MIME gambar.
  final String contentType;

  /// Ukuran berkas dalam byte.
  final int byteSize;

  /// Waktu kedaluwarsa objek media (UTC).
  final DateTime expiresAt;
}

/// Item pangan terkurasi dari `GET /v1/catalog/foods`.
final class CatalogFoodItem {
  /// Membuat [CatalogFoodItem].
  const CatalogFoodItem({
    required this.id,
    required this.foodCode,
    required this.name,
    required this.preparation,
    required this.defaultServingGrams,
    required this.sourceCode,
    required this.sourceVersion,
    required this.sourceTitle,
    this.energyKcal,
    this.carbohydrateG,
    this.proteinG,
    this.fatG,
    this.fiberG,
    this.sugarG,
    this.sodiumMg,
    this.allergens = const <String>[],
  });

  /// Menguraikan objek item katalog dari `GET /v1/catalog/foods`.
  factory CatalogFoodItem.fromJson(Map<String, dynamic> json) {
    return CatalogFoodItem(
      id: json['id'] as String,
      foodCode: json['foodCode'] as String,
      name: json['name'] as String,
      preparation: json['preparation'] as String,
      defaultServingGrams: (json['defaultServingGrams'] as num).toDouble(),
      sourceCode: json['sourceCode'] as String,
      sourceVersion: json['sourceVersion'] as String,
      sourceTitle: json['sourceTitle'] as String,
      energyKcal: (json['energyKcal'] as num?)?.toDouble(),
      carbohydrateG: (json['carbohydrateG'] as num?)?.toDouble(),
      proteinG: (json['proteinG'] as num?)?.toDouble(),
      fatG: (json['fatG'] as num?)?.toDouble(),
      fiberG: (json['fiberG'] as num?)?.toDouble(),
      sugarG: (json['sugarG'] as num?)?.toDouble(),
      sodiumMg: (json['sodiumMg'] as num?)?.toDouble(),
      allergens: (json['allergens'] as List<dynamic>? ?? const <dynamic>[]).cast<String>(),
    );
  }

  /// ID unik item katalog (UUID).
  final String id;

  /// Kode pangan pada sumber katalog.
  final String foodCode;

  /// Nama pangan dalam Bahasa Indonesia.
  final String name;

  /// Cara pengolahan katalog (`raw|boiled|fried|grilled|sauteed|steamed|ready`).
  final String preparation;

  /// Berat sajian standar (gram).
  final double defaultServingGrams;

  /// Kode sumber gizi (mis. `TKPI`).
  final String sourceCode;

  /// Versi sumber gizi.
  final String sourceVersion;

  /// Judul sumber gizi.
  final String sourceTitle;

  /// Energi per basis gram (kkal).
  final double? energyKcal;

  /// Karbohidrat per basis gram (g).
  final double? carbohydrateG;

  /// Protein per basis gram (g).
  final double? proteinG;

  /// Lemak per basis gram (g).
  final double? fatG;

  /// Serat pangan per basis gram (g) — memperhatikan ejaan API katalog `fiberG`.
  final double? fiberG;

  /// Gula per basis gram (g).
  final double? sugarG;

  /// Natrium per basis gram (mg).
  final double? sodiumMg;

  /// Daftar alergen bawaan item.
  final List<String> allergens;
}

/// Komponen hidangan yang dikirim pada `POST /v1/scans/:id/confirmations`.
final class MealComponentInput {
  /// Membuat [MealComponentInput].
  const MealComponentInput({
    required this.preparation,
    required this.grams,
    this.catalogItemId,
    this.customName,
  });

  /// Menguraikan objek komponen dari respons `meal.components`.
  factory MealComponentInput.fromJson(Map<String, dynamic> json) {
    return MealComponentInput(
      catalogItemId: json['catalogItemId'] as String?,
      customName: json['customName'] as String?,
      preparation: json['preparation'] as String? ?? 'ready',
      grams: (json['grams'] as num?)?.toDouble() ?? 100,
    );
  }

  /// ID item katalog pangan bila cocok dengan katalog.
  final String? catalogItemId;

  /// Nama kustom bila bukan dari katalog.
  final String? customName;

  /// Cara pengolahan komponen (`raw|boiled|fried|grilled|sauteed|steamed|ready`).
  final String preparation;

  /// Perkiraan berat komponen (1..5000 gram).
  final double grams;

  /// Mengubah ke peta JSON sesuai `mealComponentSchema`.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'catalogItemId': ?catalogItemId,
    'customName': ?customName,
    'preparation': preparation,
    'grams': grams.clamp(1, 5000),
  };
}

/// Kandidat makanan usulan vision atau pencocok katalog lokal (`candidates[]`).
final class MealCandidate {
  /// Membuat [MealCandidate].
  const MealCandidate({
    required this.name,
    required this.preparation,
    required this.estimatedGrams,
    required this.confidence,
    required this.origin,
    this.catalogItemId,
  });

  /// Menguraikan kandidat dari respons `POST /v1/scans`.
  factory MealCandidate.fromJson(Map<String, dynamic> json) {
    return MealCandidate(
      catalogItemId: json['catalogItemId'] as String?,
      name: json['name'] as String,
      preparation: json['preparation'] as String? ?? 'ready',
      estimatedGrams: (json['estimatedGrams'] as num?)?.toDouble() ?? 100,
      confidence: json['confidence'] as String? ?? 'medium',
      origin: json['origin'] as String? ?? 'local-catalog-matcher',
    );
  }

  /// ID item katalog bila terhubung.
  final String? catalogItemId;

  /// Nama kandidat makanan.
  final String name;

  /// Cara pengolahan kandidat.
  final String preparation;

  /// Estimasi berat awal (gram).
  final double estimatedGrams;

  /// Tingkat keyakinan (`high | medium | low`).
  final String confidence;

  /// Sumber kandidat (`deepseek-vision` atau `local-catalog-matcher`).
  final String origin;

  /// Mengonversi kandidat menjadi [MealComponentInput] untuk konfirmasi.
  MealComponentInput toComponentInput() {
    return MealComponentInput(
      catalogItemId: catalogItemId,
      customName: catalogItemId == null ? name : null,
      preparation: preparation,
      grams: estimatedGrams,
    );
  }
}

/// Hasil kalkulasi gizi deterministik untuk pemindaian hidangan terkonfirmasi.
final class MealScanResult {
  /// Membuat [MealScanResult].
  const MealScanResult({
    required this.source,
    required this.completeness,
    required this.totalGrams,
    required this.portionSummary,
    required this.consumed,
    required this.variationLabel,
    this.calculationVersion = 1,
    this.energyRangeMin,
    this.energyRangeMax,
    this.fiberLevel,
    this.sodiumLevel,
    this.missingNutrients = const <String>[],
    this.allergens = const <String>[],
    this.calculationNotes = const <String>[],
    this.sourceTitles = const <String>[],
  });

  /// Menguraikan objek `result` pada `mealScanSchema`.
  factory MealScanResult.fromJson(Map<String, dynamic> json) {
    final consumedRaw = (json['consumed'] as Map<String, dynamic>? ?? const <String, dynamic>{})
        .map((key, value) => MapEntry<String, String>(key, value.toString()));
    final range = json['energyRangeKcal'] as Map<String, dynamic>?;
    final sourcesRaw = json['sources'] as List<dynamic>? ?? const <dynamic>[];
    return MealScanResult(
      source: json['source'] as String? ?? 'Katalog Gizi seporsee',
      completeness: json['completeness'] as String? ?? 'partial',
      totalGrams: (json['totalGrams'] as num?)?.toDouble() ?? 0,
      portionSummary: json['portionSummary'] as String? ?? '',
      consumed: Map<String, String>.unmodifiable(consumedRaw),
      variationLabel: json['variationLabel'] as String? ?? '',
      calculationVersion: (json['calculationVersion'] as num?)?.toInt() ?? 1,
      energyRangeMin: range?['min']?.toString(),
      energyRangeMax: range?['max']?.toString(),
      fiberLevel: json['fiberLevel'] as String?,
      sodiumLevel: json['sodiumLevel'] as String?,
      missingNutrients: (json['missingNutrients'] as List<dynamic>? ?? const <dynamic>[])
          .cast<String>(),
      allergens: (json['allergens'] as List<dynamic>? ?? const <dynamic>[]).cast<String>(),
      calculationNotes: (json['calculationNotes'] as List<dynamic>? ?? const <dynamic>[])
          .cast<String>(),
      sourceTitles: sourcesRaw
          .map((item) => (item as Map<String, dynamic>)['title'] as String? ?? '')
          .where((title) => title.isNotEmpty)
          .toList(growable: false),
    );
  }

  /// Ringkasan sumber perhitungan.
  final String source;

  /// Kelengkapan data (`complete` atau `partial`).
  final String completeness;

  /// Versi metode yang menghasilkan asumsi dan nilai hasil ini.
  final int calculationVersion;

  /// Total berat hidangan (gram).
  final double totalGrams;

  /// Ringkasan porsi siap tampil.
  final String portionSummary;

  /// Nilai gizi desimal (perhatikan key `fibreG` untuk serat).
  final Map<String, String> consumed;

  /// Label variasi olahan / estimasi.
  final String variationLabel;

  /// Batas bawah rentang energi (kkal), bila tersedia.
  final String? energyRangeMin;

  /// Batas atas rentang energi (kkal), bila tersedia.
  final String? energyRangeMax;

  /// Kategori serat (`low | adequate | high | null`).
  final String? fiberLevel;

  /// Kategori natrium (`low | moderate | high | null`).
  final String? sodiumLevel;

  /// Daftar zat gizi yang datanya tidak tersedia di sumber.
  final List<String> missingNutrients;

  /// Daftar alergen terdeteksi dari komponen hidangan.
  final List<String> allergens;

  /// Catatan perhitungan yang ditampilkan pada layar hasil.
  final List<String> calculationNotes;

  /// Daftar judul sumber referensi gizi.
  final List<String> sourceTitles;
}

/// Snapshot lengkap pemindaian hidangan (`mealScanSchema`).
final class MealScanSnapshot {
  /// Membuat [MealScanSnapshot].
  const MealScanSnapshot({
    required this.scanId,
    required this.revision,
    required this.status,
    required this.title,
    required this.portionSize,
    required this.portionSummary,
    required this.cookingMethod,
    required this.components,
    required this.candidates,
    this.mediaId,
    this.portionGrams,
    this.description,
    this.result,
  });

  /// Menguraikan respons `mealScanSchema` dari `POST /v1/scans`, `GET /v1/scans/:id`, atau `confirmations`.
  factory MealScanSnapshot.fromJson(Map<String, dynamic> json) {
    final meal = json['meal'] as Map<String, dynamic>;
    final componentsRaw = meal['components'] as List<dynamic>? ?? const <dynamic>[];
    final candidatesRaw = json['candidates'] as List<dynamic>? ?? const <dynamic>[];
    final resultRaw = json['result'] as Map<String, dynamic>?;
    return MealScanSnapshot(
      scanId: json['scanId'] as String,
      revision: (json['revision'] as num).toInt(),
      status: json['status'] as String,
      mediaId: json['mediaId'] as String?,
      title: meal['title'] as String? ?? 'Hidangan',
      portionSize: ScanPortionSize.fromValue(meal['portionSize'] as String?),
      portionGrams: (meal['portionGrams'] as num?)?.toDouble(),
      portionSummary: meal['portionSummary'] as String? ?? '',
      cookingMethod: ScanCookingMethod.fromValue(meal['cookingMethod'] as String?),
      description: meal['description'] as String?,
      components: componentsRaw
          .map((item) => MealComponentInput.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      candidates: candidatesRaw
          .map((item) => MealCandidate.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      result: resultRaw == null ? null : MealScanResult.fromJson(resultRaw),
    );
  }

  /// ID pemindaian (UUID).
  final String scanId;

  /// Nomor revisi aktif (`expectedRevision`).
  final int revision;

  /// Status pemindaian (`needs_confirmation` atau `confirmed`).
  final String status;

  /// ID media draf di server bila ada.
  final String? mediaId;

  /// Judul hidangan.
  final String title;

  /// Ukuran porsi aktif.
  final ScanPortionSize portionSize;

  /// Berat porsi gram kustom (jika `portionSize == grams`).
  final double? portionGrams;

  /// Ringkasan porsi siap tampil.
  final String portionSummary;

  /// Cara pengolahan aktif.
  final ScanCookingMethod cookingMethod;

  /// Deskripsi tambahan opsional.
  final String? description;

  /// Daftar komponen hidangan terkonfirmasi.
  final List<MealComponentInput> components;

  /// Kandidat makanan dari vision / katalog.
  final List<MealCandidate> candidates;

  /// Hasil kalkulasi gizi deterministik setelah konfirmasi.
  final MealScanResult? result;
}

/// Payload label gizi kemasan sesuai `labelSchema` backend.
final class LabelScanInput {
  /// Membuat [LabelScanInput].
  const LabelScanInput({
    required this.productName,
    required this.basis,
    required this.servingAmount,
    required this.servingUnit,
    required this.consumedServings,
    required this.nutrients,
    this.packageServings,
    this.category,
    this.description,
  });

  /// Nama produk kemasan.
  final String productName;

  /// User-reviewed category of the packaged product.
  final String? category;

  /// Optional context about the product or the amount consumed.
  final String? description;

  /// Basis nilai gizi pada label (`serving | 100g | 100ml`).
  final String basis;

  /// Ukuran 1 sajian sebagai string desimal valid.
  final String servingAmount;

  /// Satuan ukuran sajian (`g` atau `ml`).
  final String servingUnit;

  /// Jumlah sajian per kemasan (opsional, string desimal valid).
  final String? packageServings;

  /// Jumlah sajian yang dikonsumsi pengguna (string desimal valid).
  final String consumedServings;

  /// Peta zat gizi desimal (`energyKcal`, `proteinG`, `carbohydrateG`, `fatG`, `saturatedFatG`, `sugarG`, `fibreG`, `sodiumMg`, `saltG`).
  final Map<String, String> nutrients;

  /// Memformat angka [value] menjadi string desimal valid regex API (maks `9999.999`).
  static String formatDecimal(double value) {
    final clamped = value.clamp(0, 9999.999);
    if (clamped == clamped.truncateToDouble()) {
      return clamped.toInt().toString();
    }
    return clamped
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Mengubah ke peta JSON sesuai `labelSchema`.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'productName': productName.trim(),
    'category': ?category,
    'description': ?description,
    'basis': basis,
    'servingSize': <String, String>{
      'amount': servingAmount,
      'unit': servingUnit,
    },
    if (packageServings != null && packageServings!.isNotEmpty) 'packageServings': packageServings,
    'consumedServings': consumedServings,
    'nutrients': nutrients,
  };
}

/// Unconfirmed vision reading of a package label. Missing data remains nullable.
final class LabelPhotoAnalysis {
  /// Parses the partial extraction returned by the server.
  LabelPhotoAnalysis.fromJson(Map<String, dynamic> json)
    : productName = json['productName'] as String?,
      category = json['category'] as String?,
      basis = json['basis'] as String?,
      servingAmount = json['servingAmount'] as String?,
      servingUnit = json['servingUnit'] as String?,
      packageServings = json['packageServings'] as String?,
      ingredients = json['ingredients'] as String?,
      nutrients = Map<String, String>.unmodifiable(json['nutrients'] as Map<String, dynamic>);

  /// Printed product name when visible.
  final String? productName;

  /// Product category inferred from visible packaging, if clear.
  final String? category;

  /// Column basis from the label, either `serving`, `100g`, or `100ml`.
  final String? basis;

  /// Positive decimal amount in one serving.
  final String? servingAmount;

  /// Unit of [servingAmount], either `g` or `ml`.
  final String? servingUnit;

  /// Printed number of servings per package.
  final String? packageServings;

  /// Legible text from the ingredients section of the package.
  final String? ingredients;

  /// Printed nutrient amounts. Omitted keys are unknown and explicit zero is preserved.
  final Map<String, String> nutrients;
}

/// Hasil kalkulasi label gizi kemasan (`labelScanSchema.result`).
final class LabelScanResult {
  /// Membuat [LabelScanResult].
  const LabelScanResult({
    required this.source,
    required this.perServing,
    required this.consumed,
    this.perPackage,
  });

  /// Menguraikan objek `result` pada `labelScanSchema`.
  factory LabelScanResult.fromJson(Map<String, dynamic> json) {
    Map<String, String> parseMap(Object? raw) {
      if (raw is! Map<String, dynamic>) return const <String, String>{};
      return Map<String, String>.unmodifiable(
        raw.map((key, value) => MapEntry<String, String>(key, value.toString())),
      );
    }

    return LabelScanResult(
      source: json['source'] as String? ?? 'Label kemasan',
      perServing: parseMap(json['perServing']),
      perPackage: json['perPackage'] == null ? null : parseMap(json['perPackage']),
      consumed: parseMap(json['consumed']),
    );
  }

  /// Sumber data label.
  final String source;

  /// Nilai gizi per 1 sajian.
  final Map<String, String> perServing;

  /// Nilai gizi per 1 kemasan penuh (atau `null` bila `packageServings` kosong).
  final Map<String, String>? perPackage;

  /// Nilai gizi sesuai `consumedServings`.
  final Map<String, String> consumed;
}

/// Snapshot pemindaian label gizi kemasan (`labelScanSchema`).
final class LabelScanSnapshot {
  /// Membuat [LabelScanSnapshot].
  const LabelScanSnapshot({
    required this.scanId,
    required this.revision,
    required this.status,
    required this.productName,
    this.result,
  });

  /// Menguraikan respons `labelScanSchema`.
  factory LabelScanSnapshot.fromJson(Map<String, dynamic> json) {
    final label = json['label'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final resultRaw = json['result'] as Map<String, dynamic>?;
    return LabelScanSnapshot(
      scanId: json['scanId'] as String,
      revision: (json['revision'] as num).toInt(),
      status: json['status'] as String,
      productName: label['productName'] as String? ?? 'Produk Kemasan',
      result: resultRaw == null ? null : LabelScanResult.fromJson(resultRaw),
    );
  }

  /// ID pemindaian label (UUID).
  final String scanId;

  /// Nomor revisi aktif.
  final int revision;

  /// Status pemindaian (`draft` atau `confirmed`).
  final String status;

  /// Nama produk kemasan.
  final String productName;

  /// Hasil perhitungan deterministik setelah konfirmasi.
  final LabelScanResult? result;
}
