import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../scan/domain/entities/scan_models.dart';
import '../../../scan/presentation/providers/scan_providers.dart';
import '../../data/remote_assistant_repository.dart';
import '../../domain/entities/assistant_models.dart';
import '../../domain/repositories/assistant_repository.dart';

/// Provider [AssistantRepository] aktif yang terhubung ke `/v1/conversations*` & `/v1/knowledge/*`.
final Provider<AssistantRepository> assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => RemoteAssistantRepository(apiClient: ref.watch(apiClientProvider)),
);

/// State layar Asisten Gizi AI termasuk daftar percakapan, pesan aktif, dan status streaming SSE.
final class AssistantChatState {
  /// Membuat [AssistantChatState].
  const AssistantChatState({
    this.conversations = const <AssistantConversationSummary>[],
    this.activeConversation,
    this.messages = const <AssistantChatMessage>[],
    this.pendingUserMessage,
    this.isLoading = false,
    this.isStreaming = false,
    this.streamStatusMessage,
    this.errorMessage,
  });

  /// Daftar percakapan milik akun.
  final List<AssistantConversationSummary> conversations;

  /// Percakapan yang sedang dibuka.
  final AssistantConversationSummary? activeConversation;

  /// Daftar pesan pada percakapan aktif.
  final List<AssistantChatMessage> messages;

  /// Pesan pengguna yang baru dikirim dan sedang menunggu balasan streaming selesai.
  final String? pendingUserMessage;

  /// Menandakan daftar/detail percakapan sedang dimuat.
  final bool isLoading;

  /// Menandakan balasan AI sedang mengalir melalui SSE.
  final bool isStreaming;

  /// Pesan tahap SSE (`retrieving` / `streaming`).
  final String? streamStatusMessage;

  /// Pesan galat terakhir bila pengiriman gagal.
  final String? errorMessage;

  /// Menghasilkan salinan [AssistantChatState].
  AssistantChatState copyWith({
    List<AssistantConversationSummary>? conversations,
    AssistantConversationSummary? activeConversation,
    bool clearActiveConversation = false,
    List<AssistantChatMessage>? messages,
    String? pendingUserMessage,
    bool clearPendingUserMessage = false,
    bool? isLoading,
    bool? isStreaming,
    String? streamStatusMessage,
    bool clearStreamStatus = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AssistantChatState(
      conversations: conversations ?? this.conversations,
      activeConversation: clearActiveConversation
          ? null
          : (activeConversation ?? this.activeConversation),
      messages: messages ?? this.messages,
      pendingUserMessage: clearPendingUserMessage
          ? null
          : (pendingUserMessage ?? this.pendingUserMessage),
      isLoading: isLoading ?? this.isLoading,
      isStreaming: isStreaming ?? this.isStreaming,
      streamStatusMessage: clearStreamStatus
          ? null
          : (streamStatusMessage ?? this.streamStatusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Pengelola state percakapan Asisten Gizi AI dengan streaming SSE & fallback JSON.
final class AssistantChatNotifier extends Notifier<AssistantChatState> {
  bool _roomInitialized = false;
  int _roomRequest = 0;

  @override
  AssistantChatState build() {
    ref.watch(authSessionProvider.select((session) => session?.accountId));
    _roomInitialized = false;
    _roomRequest++;
    return const AssistantChatState();
  }

  /// Memuat kembali ruang terakhir milik akun saat layar Asisten dibuka pertama kali.
  Future<void> restoreLastConversation() async {
    if (_roomInitialized || state.isLoading || state.isStreaming) return;
    _roomInitialized = true;
    final request = ++_roomRequest;
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(assistantRepositoryProvider).listConversations(limit: 1);
    if (!_isCurrentRoom(request)) return;
    if (result case Success<List<AssistantConversationSummary>>(:final value)
        when value.isNotEmpty) {
      await _loadConversation(value.first.conversationId, request);
    } else {
      state = state.copyWith(isLoading: false, errorMessage: result.errorOrNull?.message);
    }
  }

  bool _isCurrentRoom(int request) => ref.mounted && request == _roomRequest;

  /// Memuat daftar percakapan milik akun dari server.
  Future<void> loadConversations() async {
    if (state.isLoading) return;
    final request = _roomRequest;
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(assistantRepositoryProvider).listConversations();
    if (!_isCurrentRoom(request)) return;
    switch (result) {
      case Success<List<AssistantConversationSummary>>(:final value):
        state = state.copyWith(conversations: value, isLoading: false);
      case Failure<List<AssistantConversationSummary>>(:final exception):
        state = state.copyWith(isLoading: false, errorMessage: exception.message);
    }
  }

  /// Membuka percakapan tertentu dan memuat seluruh pesannya.
  Future<void> selectConversation(String conversationId) async {
    if (state.isStreaming) return;
    _roomInitialized = true;
    final request = ++_roomRequest;
    state = state.copyWith(isLoading: true, clearError: true);
    await _loadConversation(conversationId, request);
  }

  Future<void> _loadConversation(String conversationId, int request) async {
    final result = await ref.read(assistantRepositoryProvider).getConversation(conversationId);
    if (!_isCurrentRoom(request)) return;
    switch (result) {
      case Success<AssistantConversationDetail>(:final value):
        state = state.copyWith(
          activeConversation: value.conversation,
          messages: value.messages,
          isLoading: false,
        );
      case Failure<AssistantConversationDetail>(:final exception):
        state = state.copyWith(isLoading: false, errorMessage: exception.message);
    }
  }

  /// Memulai ruang percakapan kosong baru (akan dibuat di server saat pesan pertama dikirim).
  void startNewConversation() {
    if (state.isStreaming) return;
    _roomInitialized = true;
    _roomRequest++;
    state = state.copyWith(
      clearActiveConversation: true,
      messages: const <AssistantChatMessage>[],
      clearPendingUserMessage: true,
      clearStreamStatus: true,
      clearError: true,
      isLoading: false,
    );
  }

  /// Menghapus percakapan milik akun di server (`DELETE /v1/conversations/:id`).
  Future<void> deleteConversation(String conversationId) async {
    final result = await ref.read(assistantRepositoryProvider).deleteConversation(conversationId);
    if (result is Success<void>) {
      final remaining = state.conversations
          .where((item) => item.conversationId != conversationId)
          .toList(growable: false);
      final isCurrent = state.activeConversation?.conversationId == conversationId;
      state = state.copyWith(
        conversations: remaining,
        clearActiveConversation: isCurrent,
        messages: isCurrent ? const <AssistantChatMessage>[] : state.messages,
      );
    }
  }

  /// Mengirim pesan melalui SSE (`POST .../messages/stream`), otomatis membuat percakapan
  /// baru bila belum ada. Mengembalikan `true` jika berhasil.
  Future<bool> sendMessage({
    required AssistantMode mode,
    required String message,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
    String? initialTitle,
    List<ScanComparisonPhoto> photos = const [],
  }) async {
    final trimmed = message.trim();
    final accountId = ref.read(authSessionProvider)?.accountId;
    if (trimmed.isEmpty || state.isStreaming || state.isLoading || accountId == null) return false;
    _roomInitialized = true;
    bool isSameAccount() => ref.mounted && ref.read(authSessionProvider)?.accountId == accountId;

    final repo = ref.read(assistantRepositoryProvider);
    var conversation = state.activeConversation;

    state = state.copyWith(
      pendingUserMessage: trimmed,
      isStreaming: true,
      streamStatusMessage: 'Menghubungkan ke Asisten Gizi...',
      clearError: true,
    );

    final uploadedPhotos = <({String mediaId, String kind})>[];
    if (photos.isNotEmpty) {
      final scanRepo = ref.read(scanRepositoryProvider);
      final uploads = await Future.wait([
        for (final attachment in photos)
          scanRepo.uploadScanDraftMedia(
            bytes: attachment.photo.bytes,
            contentType: attachment.photo.contentType,
          ),
      ]);
      if (!isSameAccount()) return false;
      for (var index = 0; index < uploads.length; index++) {
        final upload = uploads[index];
        if (upload case Failure<UploadedMediaResult>(:final exception)) {
          state = state.copyWith(
            clearPendingUserMessage: true,
            isStreaming: false,
            clearStreamStatus: true,
            errorMessage: exception.message,
          );
          return false;
        }
        uploadedPhotos.add((
          mediaId: upload.valueOrNull!.mediaId,
          kind: photos[index].kind.name,
        ));
      }
    }

    if (conversation == null) {
      final created = await repo.createConversation(
        mode: mode,
        title: initialTitle ?? (trimmed.length > 60 ? trimmed.substring(0, 60) : trimmed),
        scanId: scanId,
        scanRevision: scanRevision,
        journalEntryId: journalEntryId,
      );
      if (!isSameAccount()) return false;
      switch (created) {
        case Success<AssistantConversationSummary>(:final value):
          conversation = value;
          state = state.copyWith(
            activeConversation: value,
            conversations: <AssistantConversationSummary>[value, ...state.conversations],
          );
        case Failure<AssistantConversationSummary>(:final exception):
          state = state.copyWith(
            clearPendingUserMessage: true,
            isStreaming: false,
            clearStreamStatus: true,
            errorMessage: exception.message,
          );
          return false;
      }
    }

    await for (final update in repo.streamMessage(
      conversationId: conversation.conversationId,
      mode: mode,
      message: trimmed,
      scanId: scanId,
      scanRevision: scanRevision,
      journalEntryId: journalEntryId,
      photos: uploadedPhotos,
    )) {
      if (!isSameAccount()) return false;
      switch (update) {
        case AssistantStreamStatus(:final message):
          state = state.copyWith(streamStatusMessage: message);
        case AssistantStreamDelta():
          break;
        case AssistantStreamDone(:final userMessage, :final assistantMessage):
          state = state.copyWith(
            messages: <AssistantChatMessage>[
              ...state.messages,
              userMessage,
              assistantMessage,
            ],
            clearPendingUserMessage: true,
            isStreaming: false,
            clearStreamStatus: true,
          );
          return true;
        case AssistantStreamError(:final message):
          state = state.copyWith(
            clearPendingUserMessage: true,
            isStreaming: false,
            clearStreamStatus: true,
            errorMessage: message,
          );
          return false;
      }
    }

    if (!isSameAccount()) return false;
    if (state.isStreaming) {
      state = state.copyWith(
        clearPendingUserMessage: true,
        isStreaming: false,
        clearStreamStatus: true,
        errorMessage: 'Koneksi terputus. Periksa riwayat sebelum mengirim ulang.',
      );
    }
    return false;
  }

  /// Mengonfirmasi (`confirm`) atau menolak (`dismiss`) usulan preferensi dari obrolan.
  Future<String?> resolveProposal({
    required String proposalId,
    required String action,
  }) async {
    final convId = state.activeConversation?.conversationId;
    if (convId == null) return 'Percakapan aktif tidak ditemukan.';
    final result = await ref
        .read(assistantRepositoryProvider)
        .resolvePreferenceProposal(
          conversationId: convId,
          proposalId: proposalId,
          action: action,
        );
    return switch (result) {
      Success<AssistantPreferenceProposal>(:final value) => () {
        final updatedMessages = state.messages
            .map((msg) {
              final prop = msg.structured?.preferenceProposal;
              if (prop == null || prop.proposalId != proposalId) return msg;
              return AssistantChatMessage(
                messageId: msg.messageId,
                role: msg.role,
                mode: msg.mode,
                content: msg.content,
                createdAt: msg.createdAt,
                structured: msg.structured!.copyWith(
                  preferenceProposal: prop.copyWith(status: value.status),
                ),
              );
            })
            .toList(growable: false);
        state = state.copyWith(messages: updatedMessages);
        return null;
      }(),
      Failure<AssistantPreferenceProposal>(:final exception) => exception.message,
    };
  }
}

/// Provider pengelola percakapan Asisten Gizi AI.
final NotifierProvider<AssistantChatNotifier, AssistantChatState> assistantChatProvider =
    NotifierProvider<AssistantChatNotifier, AssistantChatState>(AssistantChatNotifier.new);
