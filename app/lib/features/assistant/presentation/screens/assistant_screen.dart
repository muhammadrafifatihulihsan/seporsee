import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../../core/widgets/seporsee_refresh_indicator.dart';
import '../../../../core/widgets/seporsee_skeleton.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../domain/entities/assistant_models.dart';
import '../providers/assistant_providers.dart';

/// Layar Asisten Gizi AI (Desain 11: `11-asisten`).
///
/// Mendukung mode `Bandingkan makanan` (`comparison`) dan `Konsultasi tanya biasa`
/// (`consultation`), streaming SSE real-time (`status`/`delta`/`done`), riwayat
/// percakapan, tabel perbandingan 4 baris, multi-sitasi, peringatan alergi & edukasi
/// terpisah, konfirmasi usulan preferensi, serta konteks lampiran scan/jurnal.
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
  final List<String> _extraUserMessages = <String>[];

  String _selectedMode = 'Bandingkan makanan';
  bool _showModeSelector = true;
  bool _didLoadLiveConversations = false;
  bool _detachedFromInitialContext = false;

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
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final state = ref.read(assistantChatProvider);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Riwayat Percakapan',
                        style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() => _detachedFromInitialContext = true);
                        notifier.startNewConversation();
                        Navigator.of(sheetContext).pop();
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Chat baru'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (state.conversations.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Belum ada percakapan tersimpan.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: state.conversations.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = state.conversations[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(item.mode.label),
                          trailing: IconButton(
                            tooltip: 'Hapus percakapan',
                            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                            onPressed: () async {
                              await notifier.deleteConversation(item.conversationId);
                              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                            },
                          ),
                          onTap: () async {
                            setState(() => _detachedFromInitialContext = true);
                            await notifier.selectConversation(item.conversationId);
                            if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                          },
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

  @override
  void dispose() {
    _messageController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryDark,
        ),
      );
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

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      _showFeedback('Ketik makanan atau pesan terlebih dahulu');
      return;
    }

    if (_hasLiveSession()) {
      final container = _tryContainer()!;
      unawaited(
        container
            .read(assistantChatProvider.notifier)
            .sendMessage(
              mode: _activeMode,
              message: text,
              scanId: _effectiveScanId,
              scanRevision: _effectiveScanRevision,
              journalEntryId: _effectiveJournalEntryId,
              initialTitle: _effectiveContextTitle,
            )
            .then((ok) {
              if (ok && mounted) {
                _messageController.clear();
              }
            }),
      );
      return;
    }

    setState(() {
      _extraUserMessages.add(text);
      _messageController.clear();
    });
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
    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: const SeporseeTopAppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.softMint,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.borderStrong),
                        ),
                        child: Center(
                          child: SeporseeIcons.assistant(
                            size: 24,
                            strokeColor: AppColors.actionGreen,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Asisten Gizi AI',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontSize: 20,
                                color: AppColors.textInk,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.freshMint,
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
                                      fontSize: 13,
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
                        IconButton(
                          tooltip: 'Riwayat percakapan',
                          onPressed: () => unawaited(_openConversationsSheet(ref)),
                          icon: const Icon(Icons.history_rounded, color: AppColors.primaryGreen),
                        ),
                        IconButton(
                          tooltip: 'Percakapan baru',
                          onPressed: () {
                            setState(() => _detachedFromInitialContext = true);
                            ref.read(assistantChatProvider.notifier).startNewConversation();
                          },
                          icon: const Icon(
                            Icons.add_comment_outlined,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
                const SizedBox(height: 8),
                if (_effectiveContextTitle != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.limeMist,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        'Membahas: $_effectiveContextTitle',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.actionGreen,
                        ),
                      ),
                    ),
                  ),
                if (liveState?.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        liveState!.errorMessage!,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.dangerInk),
                      ),
                    ),
                  ),
                Expanded(
                  child: isLive
                      ? SeporseeRefreshWrapper(
                          onRefresh: () async {
                            final notifier = ref.read(assistantChatProvider.notifier);
                            await notifier.loadConversations();
                            final activeId = ref
                                .read(assistantChatProvider)
                                .activeConversation
                                ?.conversationId;
                            if (activeId != null) {
                              await notifier.selectConversation(activeId);
                            }
                          },
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                if (liveState.isLoading && liveState.messages.isEmpty)
                                  const AssistantSkeletonView()
                                else if (liveState.messages.isEmpty && !liveState.isStreaming)
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: AppColors.borderSubtle),
                                    ),
                                    child: const Text(
                                      'Tanyakan kandungan gizi, perbandingan dua hidangan, atau rujukan pedoman gizi resmi. Jawaban akan disusun berdasarkan katalog terkurasi & dokumen RAG.',
                                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                                    ),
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
                                  const SizedBox(height: 12),
                                ],
                                if (liveState.isStreaming)
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: AppColors.borderSubtle),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          liveState.streamStatusMessage ?? 'Menyusun jawaban...',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.actionGreen,
                                          ),
                                        ),
                                        if (liveState.streamingPreviewText.isNotEmpty) ...<Widget>[
                                          const SizedBox(height: 6),
                                          Text(liveState.streamingPreviewText),
                                        ],
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              const _UserBubble(
                                text:
                                    'Bandingkan protein tempe goreng dan tempe rebus per 100 gram.',
                              ),
                              const SizedBox(height: 12),
                              _ComparisonResponseCard(
                                onCopy: _copyAnswer,
                                onFollowUp: () {
                                  _messageController.text = 'Bagaimana kalau tempe bacem?';
                                  _inputFocusNode.requestFocus();
                                },
                              ),
                              for (final msg in _extraUserMessages) ...<Widget>[
                                const SizedBox(height: 12),
                                _UserBubble(text: msg),
                              ],
                            ],
                          ),
                        ),
                ),
                if (_showModeSelector)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 248,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.borderStrong),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _ModeOptionTile(
                              label: 'Bandingkan makanan',
                              isSelected: _selectedMode == 'Bandingkan makanan',
                              onTap: () => setState(
                                () => _selectedMode = 'Bandingkan makanan',
                              ),
                            ),
                            const SizedBox(height: 2),
                            _ModeOptionTile(
                              label: 'Konsultasi tanya biasa',
                              isSelected: _selectedMode == 'Konsultasi tanya biasa',
                              onTap: () => setState(
                                () => _selectedMode = 'Konsultasi tanya biasa',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: <Widget>[
                        Tooltip(
                          message: 'Pindai makanan',
                          child: InkWell(
                            onTap: () => context.push(AppRoutes.scan),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 38,
                              height: 38,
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
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Pilih mode asisten',
                          child: InkWell(
                            onTap: () => setState(
                              () => _showModeSelector = !_showModeSelector,
                            ),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.softMint,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.freshMint, width: 1.4),
                              ),
                              child: Center(
                                child: SeporseeIcons.compare(
                                  size: 19,
                                  strokeColor: AppColors.actionGreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            focusNode: _inputFocusNode,
                            onSubmitted: (_) => _sendMessage(),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textInk,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Ketik makanan atau pesan...',
                              hintStyle: TextStyle(
                                fontSize: 14,
                                color: AppColors.textMuted,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Kirim pesan',
                          child: InkWell(
                            key: const Key('assistant_send_button'),
                            onTap: _sendMessage,
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: const BoxDecoration(
                                gradient: AppGradients.forestCta,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: SeporseeIcons.send(
                                  size: 20,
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
      bottomNavigationBar: SeporseeBottomNavBar(
        activeTab: SeporseeNavTab.assistant,
        onTabSelected: _handleNavTab,
      ),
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
        constraints: const BoxConstraints(maxWidth: 300),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: AppGradients.softLimeMintCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.softCardDivider),
          ),
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: 14.5,
              color: AppColors.textInk,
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
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Perkiraan perbandingan per 100 g:',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textInk,
              fontWeight: FontWeight.w600,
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
                _ComparisonRow(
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

class _ModeOptionTile extends StatelessWidget {
  const _ModeOptionTile({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.softMint : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryGreen : AppColors.borderStrong,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textInk,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            structured?.summary ?? message.content,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textInk,
              height: 1.45,
            ),
          ),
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
              padding: const EdgeInsets.all(10),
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
              child: Text(
                structured!.allergyNotice!,
                style: const TextStyle(fontSize: 12, color: Color(0xFF7A5600)),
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
                style: const TextStyle(fontSize: 12, color: AppColors.textInk),
              ),
            ),
          ],
          if (structured != null && structured.citations.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            for (final citation in structured.citations)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'Sumber: ${citation.title}'
                  '${citation.pageNumber != null ? ' (hlm. ${citation.pageNumber})' : ''}'
                  '${citation.publisher.isNotEmpty ? ' · ${citation.publisher}' : ''}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.actionGreen,
                  ),
                ),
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
          child: OutlinedButton(
            onPressed: onCopy,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textInk,
              side: const BorderSide(color: AppColors.borderStrong),
              shape: const StadiumBorder(),
              minimumSize: const Size.fromHeight(44),
            ),
            child: const Text(
              'Salin jawaban',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppGradients.softLimeMintCard,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.avatarRing),
            ),
            child: FilledButton(
              onPressed: onFollowUp,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: AppColors.textInk,
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(44),
              ),
              child: const Text(
                'Lanjut tanya',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
