import '../../../../core/error/result.dart';
import '../entities/assistant_models.dart';

/// Kontrak repositori Asisten Gizi AI, streaming SSE, dan pencarian pengetahuan RAG.
abstract interface class AssistantRepository {
  /// Mengambil daftar percakapan milik akun (`GET /v1/conversations`).
  Future<Result<List<AssistantConversationSummary>>> listConversations({int limit = 20});

  /// Membuat percakapan baru (`POST /v1/conversations`).
  Future<Result<AssistantConversationSummary>> createConversation({
    required AssistantMode mode,
    String? title,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
  });

  /// Membaca detail percakapan beserta seluruh pesan (`GET /v1/conversations/:id`).
  Future<Result<AssistantConversationDetail>> getConversation(String conversationId);

  /// Menghapus percakapan milik akun (`DELETE /v1/conversations/:id`).
  Future<Result<void>> deleteConversation(String conversationId);

  /// Mengirim pesan dan menerima balasan JSON lengkap (`POST /v1/conversations/:id/messages`).
  Future<Result<({AssistantChatMessage userMessage, AssistantChatMessage assistantMessage})>>
  sendMessage({
    required String conversationId,
    required AssistantMode mode,
    required String message,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
  });

  /// Mengirim pesan dengan streaming SSE (`POST /v1/conversations/:id/messages/stream`).
  Stream<AssistantStreamUpdate> streamMessage({
    required String conversationId,
    required AssistantMode mode,
    required String message,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
    List<({String mediaId, String kind})> photos = const [],
  });

  /// Mengonfirmasi (`confirm`) atau menolak (`dismiss`) usulan preferensi.
  Future<Result<AssistantPreferenceProposal>> resolvePreferenceProposal({
    required String conversationId,
    required String proposalId,
    required String action,
  });

  /// Mencari potongan dokumen pengetahuan gizi terbit (`GET /v1/knowledge/search`).
  Future<Result<List<KnowledgePassage>>> searchKnowledge(String query, {int limit = 5});
}
