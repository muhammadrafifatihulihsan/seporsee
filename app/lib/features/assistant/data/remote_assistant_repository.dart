import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/seporsee_api_client.dart';
import '../domain/entities/assistant_models.dart';
import '../domain/repositories/assistant_repository.dart';

/// Implementasi HTTP + SSE nyata [AssistantRepository] untuk `/v1/conversations*`
/// dan `/v1/knowledge/*`.
final class RemoteAssistantRepository implements AssistantRepository {
  /// Membuat [RemoteAssistantRepository] dengan [apiClient].
  const RemoteAssistantRepository({required this.apiClient});

  /// Klien HTTP/SSE terpusat seporsee.
  final SeporseeApiClient apiClient;

  @override
  Future<Result<List<AssistantConversationSummary>>> listConversations({int limit = 20}) async {
    try {
      final json = await apiClient.getJson(
        ApiEndpoints.conversations,
        queryParameters: <String, String>{'limit': limit.clamp(1, 50).toString()},
      );
      final raw = json['conversations'] as List<dynamic>? ?? const <dynamic>[];
      return Success<List<AssistantConversationSummary>>(
        raw
            .map((item) => AssistantConversationSummary.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );
    } on AppException catch (error) {
      return Failure<List<AssistantConversationSummary>>(error);
    } catch (error) {
      return Failure<List<AssistantConversationSummary>>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<AssistantConversationSummary>> createConversation({
    required AssistantMode mode,
    String? title,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
  }) async {
    try {
      final body = <String, dynamic>{
        'mode': mode.apiValue,
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        'scanId': ?scanId,
        'scanRevision': ?scanRevision,
        'journalEntryId': ?journalEntryId,
      };
      final json = await apiClient.postJson(ApiEndpoints.conversations, body: body);
      return Success<AssistantConversationSummary>(AssistantConversationSummary.fromJson(json));
    } on AppException catch (error) {
      return Failure<AssistantConversationSummary>(error);
    } catch (error) {
      return Failure<AssistantConversationSummary>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<AssistantConversationDetail>> getConversation(String conversationId) async {
    try {
      final json = await apiClient.getJson(ApiEndpoints.conversationById(conversationId));
      return Success<AssistantConversationDetail>(AssistantConversationDetail.fromJson(json));
    } on AppException catch (error) {
      return Failure<AssistantConversationDetail>(error);
    } catch (error) {
      return Failure<AssistantConversationDetail>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<void>> deleteConversation(String conversationId) async {
    try {
      await apiClient.deleteNoContent(ApiEndpoints.conversationById(conversationId));
      return const Success<void>(null);
    } on AppException catch (error) {
      return Failure<void>(error);
    } catch (error) {
      return Failure<void>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<({AssistantChatMessage userMessage, AssistantChatMessage assistantMessage})>>
  sendMessage({
    required String conversationId,
    required AssistantMode mode,
    required String message,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
  }) async {
    try {
      final body = <String, dynamic>{
        'mode': mode.apiValue,
        'message': message.trim(),
        'scanId': ?scanId,
        'scanRevision': ?scanRevision,
        'journalEntryId': ?journalEntryId,
      };
      final json = await apiClient.postJson(
        ApiEndpoints.conversationMessages(conversationId),
        body: body,
      );
      return Success<({AssistantChatMessage userMessage, AssistantChatMessage assistantMessage})>((
        userMessage: AssistantChatMessage.fromJson(json['userMessage'] as Map<String, dynamic>),
        assistantMessage: AssistantChatMessage.fromJson(
          json['assistantMessage'] as Map<String, dynamic>,
        ),
      ));
    } on AppException catch (error) {
      return Failure<({AssistantChatMessage userMessage, AssistantChatMessage assistantMessage})>(
        error,
      );
    } catch (error) {
      return Failure<({AssistantChatMessage userMessage, AssistantChatMessage assistantMessage})>(
        UnexpectedException(cause: error),
      );
    }
  }

  @override
  Stream<AssistantStreamUpdate> streamMessage({
    required String conversationId,
    required AssistantMode mode,
    required String message,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
    List<({String mediaId, String kind})> photos = const [],
  }) async* {
    final body = <String, dynamic>{
      'mode': mode.apiValue,
      'message': message.trim(),
      'scanId': ?scanId,
      'scanRevision': ?scanRevision,
      'journalEntryId': ?journalEntryId,
      if (photos.isNotEmpty)
        'photos': [
          for (final photo in photos) {'mediaId': photo.mediaId, 'kind': photo.kind},
        ],
    };

    try {
      await for (final event in apiClient.streamPostSse(
        ApiEndpoints.conversationMessagesStream(conversationId),
        body: body,
      )) {
        final data = event.jsonData;
        if (data == null) continue;
        switch (event.event) {
          case 'status':
            yield AssistantStreamStatus(
              stage: data['stage'] as String? ?? 'retrieving',
              message: data['message'] as String? ?? 'Memproses pertanyaan...',
            );
          case 'delta':
            yield AssistantStreamDelta(text: data['text'] as String? ?? '');
          case 'done':
            yield AssistantStreamDone(
              userMessage: AssistantChatMessage.fromJson(
                data['userMessage'] as Map<String, dynamic>,
              ),
              assistantMessage: AssistantChatMessage.fromJson(
                data['assistantMessage'] as Map<String, dynamic>,
              ),
            );
          case 'error':
            yield AssistantStreamError(
              message: data['message'] as String? ?? 'Layanan Asisten Gizi sedang sibuk.',
            );
        }
      }
    } on AppException catch (error) {
      yield AssistantStreamError(message: error.message);
    } catch (_) {
      yield const AssistantStreamError(
        message: 'Koneksi streaming ke Asisten Gizi terputus. Coba kirim ulang.',
      );
    }
  }

  @override
  Future<Result<AssistantPreferenceProposal>> resolvePreferenceProposal({
    required String conversationId,
    required String proposalId,
    required String action,
  }) async {
    try {
      final json = await apiClient.postJson(
        ApiEndpoints.conversationPreferenceProposalResolve(conversationId, proposalId),
        body: <String, String>{'action': action},
      );
      return Success<AssistantPreferenceProposal>(
        AssistantPreferenceProposal(
          proposalId: json['proposalId'] as String,
          preferenceKey: json['preferenceKey'] as String? ?? '',
          proposedValue: json['proposedValue'] as String? ?? '',
          reason: '',
          status: json['status'] as String? ?? action,
        ),
      );
    } on AppException catch (error) {
      return Failure<AssistantPreferenceProposal>(error);
    } catch (error) {
      return Failure<AssistantPreferenceProposal>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<List<KnowledgePassage>>> searchKnowledge(String query, {int limit = 5}) async {
    try {
      final json = await apiClient.getJson(
        ApiEndpoints.knowledgeSearch,
        queryParameters: <String, String>{
          'q': query.trim(),
          'limit': limit.clamp(1, 15).toString(),
        },
      );
      final raw = json['passages'] as List<dynamic>? ?? const <dynamic>[];
      return Success<List<KnowledgePassage>>(
        raw
            .map((item) => KnowledgePassage.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );
    } on AppException catch (error) {
      return Failure<List<KnowledgePassage>>(error);
    } catch (error) {
      return Failure<List<KnowledgePassage>>(UnexpectedException(cause: error));
    }
  }
}
