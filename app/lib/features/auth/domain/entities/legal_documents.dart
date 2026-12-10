/// Satu dokumen hukum (Syarat & Ketentuan atau Kebijakan Privasi) dari backend.
final class LegalDocumentVersion {
  /// Membuat instans [LegalDocumentVersion].
  const LegalDocumentVersion({
    required this.version,
    required this.effectiveDate,
    required this.title,
    required this.body,
  });

  /// Menguraikan objek JSON dokumen hukum dari `GET /v1/legal/current`.
  factory LegalDocumentVersion.fromJson(Map<String, dynamic> json) {
    return LegalDocumentVersion(
      version: json['version'] as String,
      effectiveDate: json['effectiveDate'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
    );
  }

  /// Pengenal versi aktif dokumen (dikirim kembali saat pendaftaran).
  final String version;

  /// Tanggal berlaku efektif (`YYYY-MM-DD`, zona `Asia/Jakarta`).
  final String effectiveDate;

  /// Judul dokumen yang ditampilkan kepada pengguna.
  final String title;

  /// Isi dokumen lengkap dalam teks Bahasa Indonesia.
  final String body;
}

/// Pasangan versi aktif Syarat & Ketentuan serta Kebijakan Privasi dari backend.
final class LegalDocumentsBundle {
  /// Membuat instans [LegalDocumentsBundle].
  const LegalDocumentsBundle({
    required this.terms,
    required this.privacy,
  });

  /// Menguraikan respons `GET /v1/legal/current`.
  factory LegalDocumentsBundle.fromJson(Map<String, dynamic> json) {
    return LegalDocumentsBundle(
      terms: LegalDocumentVersion.fromJson(json['terms'] as Map<String, dynamic>),
      privacy: LegalDocumentVersion.fromJson(json['privacy'] as Map<String, dynamic>),
    );
  }

  /// Versi aktif Syarat & Ketentuan.
  final LegalDocumentVersion terms;

  /// Versi aktif Kebijakan Privasi.
  final LegalDocumentVersion privacy;
}
