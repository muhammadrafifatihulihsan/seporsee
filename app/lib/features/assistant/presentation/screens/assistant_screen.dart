import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_feedback.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../../core/widgets/seporsee_refresh_indicator.dart';
import '../../../../core/widgets/seporsee_skeleton.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../domain/entities/assistant_models.dart';
import '../providers/assistant_providers.dart';

/// Layar Ruang Obrolan Asisten Gizi AI (Desain 11: `11-asisten`).
///
/// Menyediakan pengalaman ruang chat AI modern: pesan pengguna langsung tampil
/// (optimistic), streaming SSE real-time dengan indikator mengetik, kartu pemula
/// sekali ketuk, peralihan mode ringkas (`Konsultasi tanya biasa` / `Bandingkan
/// makanan`), riwayat percakapan, tabel perbandingan gizi, peringatan alergi,
/// sitasi pedoman resmi, dan konfirmasi usulan preferensi.
class AssistantScreen extends StatefulWidget {
  /// Membuat [AssistantScreen] dengan opsional lampiran konteks scan/jurnal.
  const AssistantScreen({
    super.key,
    this.initialScanId,
    this.initialScanRevision,
    this.initialJournalEntryId,
    this.initialContextTitle,
  });

  /// ID pemindaian yang ditautkan dari tombol *Tanya AI*.
  final String? initialScanId;

  /// Nomor revisi pemindaian tertaut.
  final int? initialScanRevision;

  /// ID entri jurnal yang ditautkan dari layar Riwayat.
  final String? initialJournalEntryId;

  /// Judul ringkas makanan/catatan yang sedang dibahas.
  final String? initialContextTitle;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final List<String> _extraUserMessages = <String>[];

  String _selectedMode = 'Konsultasi tanya biasa';
  bool _didLoadLiveConversations = false;
  bool _detachedFromInitialContext = false;
  int _lastObservedScrollSignature = 0;

  String? get _effectiveScanId => _detachedFromInitialContext ? null : widget.initialScanId;
  int? get _effectiveScanRevision =>
      _detachedFromInitialContext ? null : widget.initialScanRevision;
  String? get _effectiveJournalEntryId =>
      _detachedFromInitialContext ? null : widget.initialJournalEntryId;
  String? get _effectiveContextTitle =>
      _detachedFromInitialContext ? null : widget.initialContextTitle;

  AssistantMode get _activeMode =>
      _selectedMode == 'Bandingkan makanan' ? AssistantMode.comparison : AssistantMode.consultation;

  ProviderContainer? _tryContainer() {
    try {
      return ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  bool _hasLiveSession() {
    final container = _tryContainer();
    return container != null && container.read(authSessionProvider) != null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didLoadLiveConversations && _hasLiveSession()) {
      _didLoadLiveConversations = true;
      final container = _tryContainer()!;
      if (widget.initialScanId != null || widget.initialJournalEntryId != null) {
        container.read(assistantChatProvider.notifier).startNewConversation();
        _selectedMode = 'Konsultasi tanya biasa';
      }
      unawaited(container.read(assistantChatProvider.notifier).loadConversations());
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _inputFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (animated) {
        unawaited(
          _scrollController.animateTo(
            target,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
          ),
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  Future<void> _copyText(String text) async {
    _showFeedback('Jawaban disalin ke papan klip');
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (_) {
      // Abaikan jika clipboard platform tidak tersedia di lingkungan uji.
    }
  }

  Future<void> _openConversationsSheet(WidgetRef ref) async {
    final notifier = ref.read(assistantChatProvider.notifier);
    await notifier.loadConversations();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final state = ref.read(assistantChatProvider);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Riwayat Percakapan',
                        style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textInk,
                        ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        setState(() => _detachedFromInitialContext = true);
                        notifier.startNewConversation();
                        Navigator.of(sheetContext).pop();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.softMint,
                        foregroundColor: AppColors.primaryGreen,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Chat baru'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (state.conversations.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Belum ada percakapan tersimpan. Mulai obrolan baru untuk menyimpan riwayat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 380),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: state.conversations.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final item = state.conversations[index];
                        final isActive =
                            state.activeConversation?.conversationId == item.conversationId;
                        return Material(
                          color: isActive
                              ? AppColors.softMint.withValues(alpha: 0.7)
                              : AppColors.canvas,
                          borderRadius: BorderRadius.circular(16),
                          child: ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            leading: Icon(
                              item.mode == AssistantMode.comparison
                                  ? Icons.compare_arrows_rounded
                                  : Icons.chat_bubble_outline_rounded,
                              size: 20,
                              color: isActive ? AppColors.primaryGreen : AppColors.textMuted,
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                                color: AppColors.textInk,
                              ),
                            ),
                            subtitle: Text(
                              item.mode.label,
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                            trailing: IconButton(
                              tooltip: 'Hapus percakapan',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.danger,
                                size: 20,
                              ),
                              onPressed: () async {
                                await notifier.deleteConversation(item.conversationId);
                                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                              },
                            ),
                            onTap: () async {
                              setState(() {
                                _detachedFromInitialContext = true;
                                _selectedMode = item.mode == AssistantMode.comparison
                                    ? 'Bandingkan makanan'
                                    : 'Konsultasi tanya biasa';
                              });
                              await notifier.selectConversation(item.conversationId);
                              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                              _scrollToBottom(animated: false);
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFeedback(String message) {
    showSeporseeToast(context, message);
  }

  Future<void> _copyAnswer() async {
    _showFeedback('Jawaban disalin ke papan klip');
    try {
      await Clipboard.setData(
        const ClipboardData(
          text:
              'Perkiraan perbandingan per 100 g:\n'
              'Energi: Goreng ~350 kkal | Rebus ~193 kkal\n'
              'Protein: Goreng ~20,5 g | Rebus ~19,0 g\n'
              'Lemak: Goreng ~24,0 g | Rebus ~7,5 g\n'
              'Sumber: TKPI Kemenkes RI',
        ),
      );
    } catch (_) {
      // Abaikan jika clipboard platform tidak tersedia di lingkungan uji.
    }
  }

  void _sendPromptText(String rawText, {String? forceMode}) {
    final text = rawText.trim();
    if (text.isEmpty) {
      _showFeedback('Ketik makanan atau pesan terlebih dahulu');
      return;
    }

    if (forceMode != null && forceMode != _selectedMode) {
      setState(() => _selectedMode = forceMode);
    }

    if (_hasLiveSession()) {
      final container = _tryContainer()!;
      if (container.read(assistantChatProvider).isStreaming) return;
      _messageController.clear();
      _inputFocusNode.unfocus();
      final effectiveMode = forceMode != null
          ? (forceMode == 'Bandingkan makanan'
                ? AssistantMode.comparison
                : AssistantMode.consultation)
          : _activeMode;
      unawaited(
        container
            .read(assistantChatProvider.notifier)
            .sendMessage(
              mode: effectiveMode,
              message: text,
              scanId: _effectiveScanId,
              scanRevision: _effectiveScanRevision,
              journalEntryId: _effectiveJournalEntryId,
              initialTitle: _effectiveContextTitle,
            ),
      );
      _scrollToBottom();
      return;
    }

    setState(() {
      _extraUserMessages.add(text);
      _messageController.clear();
    });
    _scrollToBottom();
  }

  void _sendMessage() {
    _sendPromptText(_messageController.text);
  }

  void _handleNavTab(SeporseeNavTab tab) {
    switch (tab) {
      case SeporseeNavTab.home:
        context.go(AppRoutes.home);
      case SeporseeNavTab.assistant:
        break;
      case SeporseeNavTab.scan:
        context.push(AppRoutes.scan);
      case SeporseeNavTab.history:
        context.go(AppRoutes.history);
      case SeporseeNavTab.profile:
        context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasLiveSession()) {
      return Consumer(
        builder: (context, ref, _) {
          final liveState = ref.watch(assistantChatProvider);
          final scrollSig = Object.hash(
            liveState.messages.length,
            liveState.pendingUserMessage,
            liveState.streamingPreviewText.length,
            liveState.isStreaming,
          );
          if (scrollSig != _lastObservedScrollSignature) {
            _lastObservedScrollSignature = scrollSig;
            if (liveState.messages.isNotEmpty ||
                liveState.pendingUserMessage != null ||
                liveState.isStreaming) {
              _scrollToBottom();
            }
          }
          return _buildScaffold(context, liveState: liveState, ref: ref);
        },
      );
    }
    return _buildScaffold(context);
  }

  Widget _buildScaffold(
    BuildContext context, {
    AssistantChatState? liveState,
    WidgetRef? ref,
  }) {
    final isLive = liveState != null && ref != null;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 80;
    final isStreaming = liveState?.isStreaming ?? false;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      resizeToAvoidBottomInset: true,
      appBar: const SeporseeTopAppBar(),
      body: SafeArea(
        top: false,
        bottom: isKeyboardOpen,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: <Widget>[
                // Header ruang obrolan ringkas
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: AppGradients.softLimeMintCard,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.freshMint.withValues(alpha: 0.7)),
                        ),
                        child: Center(
                          child: SeporseeIcons.assistant(
                            size: 21,
                            strokeColor: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Asisten Gizi AI',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontSize: 17,
                                color: AppColors.textInk,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: isStreaming ? AppColors.warning : AppColors.freshMint,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    liveState?.streamStatusMessage ??
                                        'Siap konsultasi gizi & perbandingan',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (isLive) ...<Widget>[
                        _HeaderActionPill(
                          tooltip: 'Riwayat percakapan',
                          icon: Icons.history_rounded,
                          badgeCount: liveState.conversations.length,
                          onTap: () => unawaited(_openConversationsSheet(ref)),
                        ),
                        const SizedBox(width: 6),
                        _HeaderActionPill(
                          tooltip: 'Percakapan baru',
                          icon: Icons.edit_square,
                          onTap: () {
                            setState(() => _detachedFromInitialContext = true);
                            ref.read(assistantChatProvider.notifier).startNewConversation();
                            _inputFocusNode.requestFocus();
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                // Pemilih mode ringkas horizontal (tidak menutupi area obrolan)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _CompactModePill(
                            label: 'Konsultasi tanya biasa',
                            icon: Icons.chat_bubble_outline_rounded,
                            isSelected: _selectedMode == 'Konsultasi tanya biasa',
                            onTap: () => setState(() => _selectedMode = 'Konsultasi tanya biasa'),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _CompactModePill(
                            label: 'Bandingkan makanan',
                            icon: Icons.compare_arrows_rounded,
                            isSelected: _selectedMode == 'Bandingkan makanan',
                            onTap: () => setState(() => _selectedMode = 'Bandingkan makanan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),

                if (_effectiveContextTitle != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.limeMist,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.link_rounded,
                            size: 16,
                            color: AppColors.actionGreen,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Membahas: $_effectiveContextTitle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.actionGreen,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _detachedFromInitialContext = true),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (liveState?.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 16,
                            color: AppColors.dangerInk,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              liveState!.errorMessage!,
                              style: const TextStyle(fontSize: 12.5, color: AppColors.dangerInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Area isi chatroom utama
                Expanded(
                  child: isLive
                      ? _buildLiveChatArea(context, liveState, ref)
                      : _buildPreviewChatArea(context),
                ),

                // Composer input pesan gaya AI chatroom
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: _inputFocusNode.hasFocus
                            ? AppColors.freshMint
                            : AppColors.borderStrong,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Tooltip(
                          message: 'Pindai makanan',
                          child: InkWell(
                            onTap: () => context.push(AppRoutes.scan),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: AppColors.mintControlFill,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: SeporseeIcons.camera(
                                  size: 20,
                                  strokeColor: AppColors.actionGreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 110),
                            child: TextField(
                              controller: _messageController,
                              focusNode: _inputFocusNode,
                              minLines: 1,
                              maxLines: 4,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendMessage(),
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: 14,
                                color: AppColors.textInk,
                                height: 1.35,
                              ),
                              decoration: InputDecoration(
                                hintText: _selectedMode == 'Bandingkan makanan'
                                    ? 'Bandingkan dua makanan, mis. tempe vs tahu...'
                                    : 'Tanya apa saja soal gizi atau pola makanmu...',
                                hintStyle: const TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontSize: 13.5,
                                  color: AppColors.textMuted,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Kirim pesan',
                          child: InkWell(
                            key: const Key('assistant_send_button'),
                            onTap: isStreaming ? null : _sendMessage,
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: isStreaming ? null : AppGradients.forestCta,
                                color: isStreaming ? AppColors.borderStrong : null,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: isStreaming
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : SeporseeIcons.send(
                                        size: 19,
                                        strokeColor: Colors.white,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: isKeyboardOpen
          ? null
          : SeporseeBottomNavBar(
              activeTab: SeporseeNavTab.assistant,
              onTabSelected: _handleNavTab,
            ),
    );
  }

  Widget _buildLiveChatArea(
    BuildContext context,
    AssistantChatState liveState,
    WidgetRef ref,
  ) {
    final hasAnyMessages =
        liveState.messages.isNotEmpty ||
        liveState.pendingUserMessage != null ||
        liveState.isStreaming;

    return SeporseeRefreshWrapper(
      onRefresh: () async {
        final notifier = ref.read(assistantChatProvider.notifier);
        await notifier.loadConversations();
        final activeId = ref.read(assistantChatProvider).activeConversation?.conversationId;
        if (activeId != null) {
          await notifier.selectConversation(activeId);
        }
      },
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (liveState.isLoading && !hasAnyMessages)
              const AssistantSkeletonView()
            else if (!hasAnyMessages)
              _AssistantWelcomeEmptyState(
                onSelectPrompt: (prompt, mode) => _sendPromptText(prompt, forceMode: mode),
              ),
            for (final message in liveState.messages) ...<Widget>[
              if (message.isUser)
                _UserBubble(text: message.content)
              else
                _LiveAssistantReplyCard(
                  message: message,
                  onCopy: () => unawaited(_copyText(message.content)),
                  onFollowUp: () => _inputFocusNode.requestFocus(),
                  onResolveProposal: (proposalId, action) async {
                    final err = await ref
                        .read(assistantChatProvider.notifier)
                        .resolveProposal(
                          proposalId: proposalId,
                          action: action,
                        );
                    if (!mounted) return;
                    _showFeedback(
                      err ??
                          (action == 'confirm'
                              ? 'Preferensi disimpan ke akun Anda.'
                              : 'Usulan preferensi diabaikan.'),
                    );
                  },
                ),
              const SizedBox(height: 14),
            ],
            if (liveState.pendingUserMessage != null) ...<Widget>[
              _UserBubble(text: liveState.pendingUserMessage!),
              const SizedBox(height: 14),
            ],
            if (liveState.isStreaming)
              _StreamingAssistantBubble(
                statusMessage: liveState.streamStatusMessage ?? 'Menyusun jawaban...',
                previewText: liveState.streamingPreviewText,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewChatArea(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _UserBubble(
            text: 'Bandingkan protein tempe goreng dan tempe rebus per 100 gram.',
          ),
          const SizedBox(height: 14),
          _ComparisonResponseCard(
            onCopy: _copyAnswer,
            onFollowUp: () {
              _messageController.text = 'Bagaimana kalau tempe bacem?';
              _inputFocusNode.requestFocus();
            },
          ),
          for (final msg in _extraUserMessages) ...<Widget>[
            const SizedBox(height: 14),
            _UserBubble(text: msg),
          ],
        ],
      ),
    );
  }
}

final class _HeaderActionPill extends StatelessWidget {
  const _HeaderActionPill({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 38,
          padding: EdgeInsets.symmetric(horizontal: badgeCount > 0 ? 10 : 9),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 19, color: AppColors.primaryGreen),
              if (badgeCount > 0) ...<Widget>[
                const SizedBox(width: 4),
                Text(
                  '$badgeCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

final class _CompactModePill extends StatelessWidget {
  const _CompactModePill({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          gradient: isSelected ? AppGradients.softLimeMintCard : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? AppColors.freshMint.withValues(alpha: 0.7) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppColors.primaryGreen : AppColors.textMuted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.textInk : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _AssistantWelcomeEmptyState extends StatelessWidget {
  const _AssistantWelcomeEmptyState({required this.onSelectPrompt});

  final void Function(String prompt, String mode) onSelectPrompt;

  static const List<({IconData icon, String title, String prompt, String mode})> _starters =
      <({IconData icon, String title, String prompt, String mode})>[
        (
          icon: Icons.compare_arrows_rounded,
          title: 'Bandingkan olahan makanan',
          prompt: 'Bandingkan protein dan lemak tempe goreng vs tempe rebus per 100 gram.',
          mode: 'Bandingkan makanan',
        ),
        (
          icon: Icons.menu_book_rounded,
          title: 'Batas gula & garam harian',
          prompt: 'Berapa batas anjuran gula, garam, dan lemak harian menurut Kemenkes RI?',
          mode: 'Konsultasi tanya biasa',
        ),
        (
          icon: Icons.wb_sunny_outlined,
          title: 'Ide sarapan tinggi protein',
          prompt: 'Berikan ide sarapan praktis tinggi protein dan rendah gula dari bahan lokal.',
          mode: 'Konsultasi tanya biasa',
        ),
        (
          icon: Icons.insights_rounded,
          title: 'Evaluasi catatan jurnal saya',
          prompt: 'Bagaimana pola makan dan keseimbangan gizi dari catatan jurnal terbaruku?',
          mode: 'Konsultasi tanya biasa',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: AppGradients.softLimeMintCard,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.freshMint, width: 1.4),
              ),
              child: Center(
                child: SeporseeIcons.assistant(size: 30, strokeColor: AppColors.primaryGreen),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Halo! Mau tanya apa soal gizi hari ini?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textInk,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Didukung katalog pangan TKPI & 6 pedoman resmi Kemenkes/BPOM RI. Pilih topik cepat atau ketik pertanyaanmu di bawah.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 12.5,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < _starters.length; i++) ...<Widget>[
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => onSelectPrompt(_starters[i].prompt, _starters[i].mode),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: AppColors.softMint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(_starters[i].icon, size: 18, color: AppColors.actionGreen),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _starters[i].title,
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _starters[i].prompt,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: 12,
                                color: AppColors.textMuted,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (i < _starters.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

final class _StreamingAssistantBubble extends StatefulWidget {
  const _StreamingAssistantBubble({
    required this.statusMessage,
    required this.previewText,
  });

  final String statusMessage;
  final String previewText;

  @override
  State<_StreamingAssistantBubble> createState() => _StreamingAssistantBubbleState();
}

final class _StreamingAssistantBubbleState extends State<_StreamingAssistantBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(22),
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
        border: Border.all(color: AppColors.freshMint.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List<Widget>.generate(3, (index) {
                      final phase = (_controller.value * 3 - index).clamp(0.0, 1.0);
                      final opacity = 0.3 + 0.7 * (1 - (phase - 0.5).abs() * 2).clamp(0.0, 1.0);
                      return Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: AppColors.actionGreen.withValues(alpha: opacity),
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  );
                },
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.statusMessage,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.actionGreen,
                  ),
                ),
              ),
            ],
          ),
          if (widget.previewText.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            _FormattedAssistantText(text: widget.previewText),
          ],
        ],
      ),
    );
  }
}

/// Merender teks jawaban AI dengan dukungan penekanan **tebal** agar rapi dibaca di chatroom.
final class _FormattedAssistantText extends StatelessWidget {
  const _FormattedAssistantText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontFamily: AppTypography.fontFamily,
      fontSize: 14,
      color: AppColors.textInk,
      height: 1.5,
    );
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*');
    var cursor = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textInk),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return SelectableText.rich(
      TextSpan(style: baseStyle, children: spans),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: AppGradients.forestCta,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.primaryGreen.withValues(alpha: 0.16),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontFamily: AppTypography.fontFamily,
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _ComparisonResponseCard extends StatelessWidget {
  const _ComparisonResponseCard({
    required this.onCopy,
    required this.onFollowUp,
  });

  final VoidCallback onCopy;
  final VoidCallback onFollowUp;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(22),
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Perkiraan perbandingan per 100 g:',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textInk,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const _ComparisonRow(
                  label: 'Zat gizi / 100 g',
                  col1: 'Goreng',
                  col2: 'Rebus',
                  isHeader: true,
                ),
                const Divider(height: 16, color: AppColors.borderSubtle),
                const _ComparisonRow(
                  label: 'Energi (kkal)',
                  col1: '~350',
                  col2: '~193',
                ),
                const Divider(height: 16, color: AppColors.borderSubtle),
                const _ComparisonRow(
                  label: 'Protein (g)',
                  col1: '~20,5',
                  col2: '~19,0',
                ),
                const Divider(height: 16, color: AppColors.borderSubtle),
                const _ComparisonRow(
                  label: 'Lemak (g)',
                  col1: '~24,0',
                  col2: '~7,5',
                  col1Color: AppColors.warning,
                ),
                const SizedBox(height: 8),
                Text(
                  'Serapan minyak goreng bervariasi sesuai olahan.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF6DF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Catatan alergi & edukasi',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Berbahan kedelai. Bukan pengganti ahli gizi.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.limeMist,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Sumber: TKPI Kemenkes RI',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.actionGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tabel Komposisi Pangan Indonesia',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _AssistantReplyActionsRow(
            onCopy: onCopy,
            onFollowUp: onFollowUp,
          ),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.label,
    required this.col1,
    required this.col2,
    this.isHeader = false,
    this.col1Color,
  });

  final String label;
  final String col1;
  final String col2;
  final bool isHeader;
  final Color? col1Color;

  @override
  Widget build(BuildContext context) {
    final style = isHeader
        ? Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
          )
        : Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textInk,
            fontWeight: FontWeight.w600,
          );

    return Row(
      children: <Widget>[
        Expanded(flex: 5, child: Text(label, style: style)),
        Expanded(
          flex: 3,
          child: Text(
            col1,
            textAlign: TextAlign.right,
            style: style?.copyWith(
              color: col1Color ?? (isHeader ? AppColors.textInk : null),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            col2,
            textAlign: TextAlign.right,
            style: style?.copyWith(color: AppColors.actionGreen),
          ),
        ),
      ],
    );
  }
}

class _LiveAssistantReplyCard extends StatelessWidget {
  const _LiveAssistantReplyCard({
    required this.message,
    required this.onCopy,
    required this.onFollowUp,
    required this.onResolveProposal,
  });

  final AssistantChatMessage message;
  final VoidCallback onCopy;
  final VoidCallback onFollowUp;
  final Future<void> Function(String proposalId, String action) onResolveProposal;

  @override
  Widget build(BuildContext context) {
    final structured = message.structured;
    final table = structured?.comparisonTable;
    final proposal = structured?.preferenceProposal;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(22),
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppColors.softMint,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SeporseeIcons.assistant(size: 13, strokeColor: AppColors.primaryGreen),
                ),
              ),
              const SizedBox(width: 7),
              const Text(
                'seporsee AI',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.actionGreen,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Text(
                  message.mode.label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _FormattedAssistantText(text: structured?.summary ?? message.content),
          if (table != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              'Perbandingan (${table.basisLabel})',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textInk,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Expanded(
                        flex: 4,
                        child: Text(
                          'Zat Gizi',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          table.leftLabel,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          table.rightLabel,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.actionGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  for (final row in table.rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            flex: 4,
                            child: Text(row.nutrient, style: const TextStyle(fontSize: 12)),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              row.leftValue,
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              row.rightValue,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.actionGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (structured?.allergyNotice != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF3D58D)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFF9A6B00)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      structured!.allergyNotice!,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF7A5600), height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (structured?.journalPatternNote != null) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.limeMist,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                structured!.journalPatternNote!,
                style: const TextStyle(fontSize: 12, color: AppColors.textInk, height: 1.35),
              ),
            ),
          ],
          if (structured != null && structured.citations.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final citation in structured.citations)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.limeMist,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.softCardBorder),
                    ),
                    child: Text(
                      '${citation.title}'
                      '${citation.pageNumber != null ? ' (hlm. ${citation.pageNumber})' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.actionGreen,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (proposal != null && proposal.isPending) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.softMint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderStrong),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Simpan preferensi ini? (${proposal.reason})',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      FilledButton(
                        onPressed: () =>
                            unawaited(onResolveProposal(proposal.proposalId, 'confirm')),
                        child: const Text('Simpan'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () =>
                            unawaited(onResolveProposal(proposal.proposalId, 'dismiss')),
                        child: const Text('Abaikan'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (structured != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              structured.educationNotice,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 10),
          _AssistantReplyActionsRow(
            onCopy: onCopy,
            onFollowUp: onFollowUp,
          ),
        ],
      ),
    );
  }
}

class _AssistantReplyActionsRow extends StatelessWidget {
  const _AssistantReplyActionsRow({
    required this.onCopy,
    required this.onFollowUp,
  });

  final VoidCallback onCopy;
  final VoidCallback onFollowUp;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onCopy,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textInk,
              side: const BorderSide(color: AppColors.borderStrong),
              shape: const StadiumBorder(),
              minimumSize: const Size.fromHeight(40),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            icon: const Icon(Icons.copy_rounded, size: 15),
            label: const Text(
              'Salin jawaban',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppGradients.softLimeMintCard,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.avatarRing),
            ),
            child: FilledButton.icon(
              onPressed: onFollowUp,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: AppColors.textInk,
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(40),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              icon: const Icon(Icons.reply_rounded, size: 16),
              label: const Text(
                'Lanjut tanya',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
