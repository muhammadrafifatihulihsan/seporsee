/// Mode percakapan Asisten Gizi AI sesuai kontrak backend `/v1/conversations*`.
enum AssistantMode {
  /// Konsultasi tanya-jawab gizi umum, hasil scan, atau catatan jurnal.
  consultation('consultation', 'Konsultasi tanya biasa'),

  /// Perbandingan sejajar dua makanan berdasarkan katalog gizi terkurasi.
  comparison('comparison', 'Bandingkan makanan');

  const AssistantMode(this.apiValue, this.label);

  /// Nilai string API (`consultation | comparison`).
  final String apiValue;

  /// Label tombol mode Bahasa Indonesia pada layar Asisten.
  final String label;

  /// Memetakan string API ke [AssistantMode].
  static AssistantMode fromApiValue(String? value) {
    return value == 'comparison' ? AssistantMode.comparison : AssistantMode.consultation;
  }
}

/// Satu sitasi sumber terverifikasi (katalog pangan atau dokumen PDF RAG terbit).
final class AssistantCitation {
  /// Membuat [AssistantCitation].
  const AssistantCitation({
    required this.citationKey,
    required this.kind,
    required this.title,
    required this.publisher,
    required this.version,
    required this.excerpt,
    this.pageNumber,
    this.url,
  });

  /// Menguraikan objek sitasi dari respons pesan asisten.
  factory AssistantCitation.fromJson(Map<String, dynamic> json) {
    return AssistantCitation(
      citationKey: json['citationKey'] as String? ?? '',
      kind: json['kind'] as String? ?? 'catalog',
      title: json['title'] as String? ?? 'Sumber Gizi',
      publisher: json['publisher'] as String? ?? '',
      version: json['version'] as String? ?? '',
      pageNumber: (json['pageNumber'] as num?)?.toInt(),
      excerpt: json['excerpt'] as String? ?? '',
      url: json['url'] as String?,
    );
  }

  /// Kunci unik sitasi.
  final String citationKey;

  /// Jenis sumber (`catalog`, `knowledge`, atau `web`).
  final String kind;

  /// Judul sumber resmi.
  final String title;

  /// Nama penerbit sumber.
  final String publisher;

  /// Label versi sumber.
  final String version;

  /// Nomor halaman dokumen PDF (khusus `knowledge`).
  final int? pageNumber;

  /// Kutipan singkat bukti sumber.
  final String excerpt;

  /// URL publik yang dikembalikan layanan pencarian.
  final String? url;
}

/// Satu baris zat gizi pada tabel perbandingan sejajar.
final class ComparisonTableRow {
  /// Membuat [ComparisonTableRow].
  const ComparisonTableRow({
    required this.nutrient,
    required this.leftValue,
    required this.rightValue,
  });

  /// Menguraikan baris perbandingan dari API (`comparisonTable.rows[]`).
  factory ComparisonTableRow.fromJson(Map<String, dynamic> json) {
    return ComparisonTableRow(
      nutrient: json['nutrient'] as String? ?? '',
      leftValue: json['leftValue']?.toString() ?? '-',
      rightValue: json['rightValue']?.toString() ?? '-',
    );
  }

  /// Nama zat gizi beserta satuannya (mis. `Energi (kkal)`).
  final String nutrient;

  /// Nilai makanan sisi kiri.
  final String leftValue;

  /// Nilai makanan sisi kanan.
  final String rightValue;
}

/// Tabel perbandingan sejajar dua makanan dari backend.
final class ComparisonTable {
  /// Membuat [ComparisonTable].
  const ComparisonTable({
    required this.basisLabel,
    required this.leftLabel,
    required this.rightLabel,
    required this.rows,
  });

  /// Menguraikan objek `comparisonTable` dari respons asisten.
  factory ComparisonTable.fromJson(Map<String, dynamic> json) {
    final rowsRaw = json['rows'] as List<dynamic>? ?? const <dynamic>[];
    return ComparisonTable(
      basisLabel: json['basisLabel'] as String? ?? 'per 100 g',
      leftLabel: json['leftLabel'] as String? ?? 'Pilihan 1',
      rightLabel: json['rightLabel'] as String? ?? 'Pilihan 2',
      rows: rowsRaw
          .map((item) => ComparisonTableRow.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  /// Basis perbandingan sejajar (mis. `per 100 g`).
  final String basisLabel;

  /// Label kolom kiri.
  final String leftLabel;

  /// Label kolom kanan.
  final String rightLabel;

  /// Daftar baris zat gizi (Energi, Protein, Lemak, Karbohidrat).
  final List<ComparisonTableRow> rows;
}

/// Usulan preferensi jangka panjang dari obrolan yang memerlukan konfirmasi pengguna.
final class AssistantPreferenceProposal {
  /// Membuat [AssistantPreferenceProposal].
  const AssistantPreferenceProposal({
    required this.proposalId,
    required this.preferenceKey,
    required this.proposedValue,
    required this.reason,
    required this.status,
  });

  /// Menguraikan objek usulan preferensi dari respons API.
  factory AssistantPreferenceProposal.fromJson(Map<String, dynamic> json) {
    return AssistantPreferenceProposal(
      proposalId: json['proposalId'] as String,
      preferenceKey: json['preferenceKey'] as String? ?? '',
      proposedValue: json['proposedValue'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
    );
  }

  /// ID usulan preferensi (UUID).
  final String proposalId;

  /// Kunci preferensi (mis. `taste_preference`).
  final String preferenceKey;

  /// Nilai preferensi yang diusulkan.
  final String proposedValue;

  /// Penjelasan singkat mengapa usulan ditawarkan.
  final String reason;

  /// Status (`pending`, `confirmed`, atau `dismissed`).
  final String status;

  /// Apakah usulan masih menunggu keputusan pengguna.
  bool get isPending => status == 'pending';

  /// Membuat salinan dengan [status] terbaru.
  AssistantPreferenceProposal copyWith({String? status}) {
    return AssistantPreferenceProposal(
      proposalId: proposalId,
      preferenceKey: preferenceKey,
      proposedValue: proposedValue,
      reason: reason,
      status: status ?? this.status,
    );
  }
}

/// Struktur jawaban tervalidasi dari Asisten Gizi AI.
final class AssistantStructuredReply {
  /// Membuat [AssistantStructuredReply].
  const AssistantStructuredReply({
    required this.summary,
    required this.educationNotice,
    this.comparisonTable,
    this.allergyNotice,
    this.citations = const <AssistantCitation>[],
    this.journalPatternNote,
    this.preferenceProposal,
    this.mutationBlocked = false,
  });

  /// Menguraikan objek `structured` pada `assistantMessage`.
  factory AssistantStructuredReply.fromJson(Map<String, dynamic> json) {
    final compRaw = json['comparisonTable'] as Map<String, dynamic>?;
    final propRaw = json['preferenceProposal'] as Map<String, dynamic>?;
    final citationsRaw = json['citations'] as List<dynamic>? ?? const <dynamic>[];
    return AssistantStructuredReply(
      summary: json['summary'] as String? ?? '',
      comparisonTable: compRaw == null ? null : ComparisonTable.fromJson(compRaw),
      allergyNotice: json['allergyNotice'] as String?,
      educationNotice:
          json['educationNotice'] as String? ??
          'Informasi ini bersifat edukasi gizi umum dan bukan pengganti nasihat medis.',
      citations: citationsRaw
          .map((item) => AssistantCitation.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      journalPatternNote: json['journalPatternNote'] as String?,
      preferenceProposal: propRaw == null ? null : AssistantPreferenceProposal.fromJson(propRaw),
      mutationBlocked: json['mutationBlocked'] as bool? ?? false,
    );
  }

  /// Ringkasan jawaban utama berbahasa Indonesia.
  final String summary;

  /// Tabel perbandingan sejajar bila tersedia.
  final ComparisonTable? comparisonTable;

  /// Peringatan alergi khusus berdasarkan profil pengguna, bila relevan.
  final String? allergyNotice;

  /// Catatan edukasi gizi non-medis.
  final String educationNotice;

  /// Daftar sitasi sumber resmi terverifikasi.
  final List<AssistantCitation> citations;

  /// Catatan pola jurnal 14 hari bila bukti mencukupi.
  final String? journalPatternNote;

  /// Usulan preferensi yang perlu konfirmasi eksplisit pengguna.
  final AssistantPreferenceProposal? preferenceProposal;

  /// Penanda bahwa permintaan mutasi jurnal ditolak otomatis oleh sistem.
  final bool mutationBlocked;

  /// Membuat salinan dengan [preferenceProposal] diperbarui.
  AssistantStructuredReply copyWith({AssistantPreferenceProposal? preferenceProposal}) {
    return AssistantStructuredReply(
      summary: summary,
      comparisonTable: comparisonTable,
      allergyNotice: allergyNotice,
      educationNotice: educationNotice,
      citations: citations,
      journalPatternNote: journalPatternNote,
      preferenceProposal: preferenceProposal ?? this.preferenceProposal,
      mutationBlocked: mutationBlocked,
    );
  }
}

/// Satu pesan percakapan (`user` atau `assistant`).
final class AssistantChatMessage {
  /// Membuat [AssistantChatMessage].
  const AssistantChatMessage({
    required this.messageId,
    required this.role,
    required this.mode,
    required this.content,
    required this.createdAt,
    this.structured,
  });

  /// Menguraikan objek pesan dari API.
  factory AssistantChatMessage.fromJson(Map<String, dynamic> json) {
    final structuredRaw = json['structured'] as Map<String, dynamic>?;
    return AssistantChatMessage(
      messageId: json['messageId'] as String,
      role: json['role'] as String,
      mode: AssistantMode.fromApiValue(json['mode'] as String?),
      content: json['content'] as String? ?? '',
      structured: structuredRaw == null ? null : AssistantStructuredReply.fromJson(structuredRaw),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// ID pesan (UUID).
  final String messageId;

  /// Pengirim (`user` atau `assistant`).
  final String role;

  /// Mode pesan (`consultation` atau `comparison`).
  final AssistantMode mode;

  /// Isi teks pesan.
  final String content;

  /// Muatan jawaban terstruktur (khusus `role == 'assistant'`).
  final AssistantStructuredReply? structured;

  /// Waktu pembuatan pesan (UTC).
  final DateTime createdAt;

  /// Apakah pesan berasal dari pengguna.
  bool get isUser => role == 'user';
}

/// Ringkasan satu percakapan Asisten Gizi AI (`GET /v1/conversations`).
final class AssistantConversationSummary {
  /// Membuat [AssistantConversationSummary].
  const AssistantConversationSummary({
    required this.conversationId,
    required this.mode,
    required this.title,
    required this.updatedAt,
    this.scanId,
    this.scanRevision,
    this.journalEntryId,
  });

  /// Menguraikan objek `conversationSchema` dari API.
  factory AssistantConversationSummary.fromJson(Map<String, dynamic> json) {
    return AssistantConversationSummary(
      conversationId: json['conversationId'] as String,
      mode: AssistantMode.fromApiValue(json['mode'] as String?),
      title: json['title'] as String? ?? 'Percakapan Gizi',
      scanId: json['scanId'] as String?,
      scanRevision: (json['scanRevision'] as num?)?.toInt(),
      journalEntryId: json['journalEntryId'] as String?,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  /// ID percakapan (UUID).
  final String conversationId;

  /// Mode default percakapan.
  final AssistantMode mode;

  /// Judul ringkas percakapan.
  final String title;

  /// ID scan tertaut bila ada.
  final String? scanId;

  /// Revisi scan tertaut bila ada.
  final int? scanRevision;

  /// ID entri jurnal tertaut bila ada.
  final String? journalEntryId;

  /// Waktu pembaruan terakhir (UTC).
  final DateTime updatedAt;
}

/// Detail lengkap percakapan (`GET /v1/conversations/:id`).
final class AssistantConversationDetail {
  /// Membuat [AssistantConversationDetail].
  const AssistantConversationDetail({
    required this.conversation,
    required this.messages,
    required this.preferenceProposals,
  });

  /// Menguraikan respons `GET /v1/conversations/:id`.
  factory AssistantConversationDetail.fromJson(Map<String, dynamic> json) {
    final messagesRaw = json['messages'] as List<dynamic>? ?? const <dynamic>[];
    final proposalsRaw = json['preferenceProposals'] as List<dynamic>? ?? const <dynamic>[];
    return AssistantConversationDetail(
      conversation: AssistantConversationSummary.fromJson(
        json['conversation'] as Map<String, dynamic>,
      ),
      messages: messagesRaw
          .map((item) => AssistantChatMessage.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      preferenceProposals: proposalsRaw
          .map((item) => AssistantPreferenceProposal.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  /// Metadata percakapan.
  final AssistantConversationSummary conversation;

  /// Seluruh pesan dalam percakapan secara kronologis.
  final List<AssistantChatMessage> messages;

  /// Daftar usulan preferensi dalam percakapan ini.
  final List<AssistantPreferenceProposal> preferenceProposals;
}

/// Satu potongan hasil pencarian pengetahuan RAG (`GET /v1/knowledge/search`).
final class KnowledgePassage {
  /// Membuat [KnowledgePassage].
  const KnowledgePassage({
    required this.chunkId,
    required this.citationKey,
    required this.documentTitle,
    required this.publisher,
    required this.versionLabel,
    required this.pageNumber,
    required this.excerpt,
  });

  /// Menguraikan objek `passages[]` dari `GET /v1/knowledge/search`.
  factory KnowledgePassage.fromJson(Map<String, dynamic> json) {
    return KnowledgePassage(
      chunkId: json['chunkId'] as String,
      citationKey: json['citationKey'] as String? ?? '',
      documentTitle: json['documentTitle'] as String? ?? '',
      publisher: json['publisher'] as String? ?? '',
      versionLabel: json['versionLabel'] as String? ?? '',
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 1,
      excerpt: json['excerpt'] as String? ?? '',
    );
  }

  /// ID potongan teks.
  final String chunkId;

  /// Kunci sitasi.
  final String citationKey;

  /// Judul dokumen referensi.
  final String documentTitle;

  /// Penerbit dokumen.
  final String publisher;

  /// Versi dokumen.
  final String versionLabel;

  /// Nomor halaman dokumen PDF.
  final int pageNumber;

  /// Cuplikan teks relevan.
  final String excerpt;
}

/// Event progres aliran SSE saat mengirim pesan ke Asisten Gizi AI.
sealed class AssistantStreamUpdate {
  /// Konstruktor dasar [AssistantStreamUpdate].
  const AssistantStreamUpdate();
}

/// Status tahapan (`retrieving` / `streaming`) dari SSE `event: status`.
final class AssistantStreamStatus extends AssistantStreamUpdate {
  /// Membuat [AssistantStreamStatus].
  const AssistantStreamStatus({required this.stage, required this.message});

  /// Nama tahap (`retrieving` atau `streaming`).
  final String stage;

  /// Pesan status berbahasa Indonesia.
  final String message;
}

/// Potongan teks progresif dari SSE `event: delta`.
final class AssistantStreamDelta extends AssistantStreamUpdate {
  /// Membuat [AssistantStreamDelta].
  const AssistantStreamDelta({required this.text});

  /// Potongan teks tambahan.
  final String text;
}

/// Jawaban final tervalidasi dari SSE `event: done`.
final class AssistantStreamDone extends AssistantStreamUpdate {
  /// Membuat [AssistantStreamDone].
  const AssistantStreamDone({
    required this.userMessage,
    required this.assistantMessage,
  });

  /// Pesan pengguna yang tersimpan di server.
  final AssistantChatMessage userMessage;

  /// Pesan jawaban asisten tervalidasi.
  final AssistantChatMessage assistantMessage;
}

/// Galat streaming dari SSE `event: error`.
final class AssistantStreamError extends AssistantStreamUpdate {
  /// Membuat [AssistantStreamError].
  const AssistantStreamError({required this.message});

  /// Pesan galat ramah pengguna.
  final String message;
}
