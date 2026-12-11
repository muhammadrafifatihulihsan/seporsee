import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_feedback.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../../scan/data/scan_image_preparation.dart';
import '../../../scan/domain/entities/scan_models.dart';
import '../../../scan/presentation/providers/scan_providers.dart';
import '../../../scan/presentation/widgets/scan_gate_dialog.dart';
import '../../domain/entities/assistant_models.dart';
import '../providers/assistant_providers.dart';

/// Ruang konsultasi dan perbandingan makanan seporsee.
class AssistantScreen extends StatefulWidget {
  /// Membuat [AssistantScreen] dengan opsional lampiran konteks scan/jurnal.
  const AssistantScreen({
    super.key,
    this.initialScanId,
    this.initialScanRevision,
    this.initialJournalEntryId,
    this.initialContextTitle,
    this.initialPhoto,
  });

  /// ID pemindaian yang ditautkan dari tombol *Tanya AI*.
  final String? initialScanId;

  /// Nomor revisi pemindaian tertaut.
  final int? initialScanRevision;

  /// ID entri jurnal yang ditautkan dari layar Riwayat.
  final String? initialJournalEntryId;

  /// Judul ringkas makanan/catatan yang sedang dibahas.
  final String? initialContextTitle;

  /// Foto produk yang ditambahkan dari alur Scan.
  final ScanComparisonPhoto? initialPhoto;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final List<ScanComparisonPhoto> _photos = [];
  bool _preparedInitialContext = false;
  bool _detachedFromInitialContext = false;
  bool _pickingPhoto = false;

  String? get _effectiveScanId => _detachedFromInitialContext ? null : widget.initialScanId;
  int? get _effectiveScanRevision =>
      _detachedFromInitialContext ? null : widget.initialScanRevision;
  String? get _effectiveJournalEntryId =>
      _detachedFromInitialContext ? null : widget.initialJournalEntryId;
  String? get _effectiveContextTitle =>
      _detachedFromInitialContext ? null : widget.initialContextTitle;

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
  void initState() {
    super.initState();
    if (widget.initialPhoto case final photo?) _photos.add(photo);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_preparedInitialContext || !_hasLiveSession()) return;
    _preparedInitialContext = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hasLiveSession()) return;
      final notifier = _tryContainer()!.read(assistantChatProvider.notifier);
      if (widget.initialScanId != null ||
          widget.initialJournalEntryId != null ||
          widget.initialPhoto != null) {
        notifier.startNewConversation();
      } else {
        unawaited(notifier.restoreLastConversation());
      }
    });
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
      const target = 0.0;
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
                        setState(() {
                          _detachedFromInitialContext = true;
                          _photos.clear();
                        });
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
                                _photos.clear();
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

  Future<void> _pickAttachment({required bool gallery}) async {
    if (_pickingPhoto) return;
    _inputFocusNode.unfocus();
    final container = _tryContainer();
    final accountId = container?.read(authSessionProvider)?.accountId;
    if (container == null || accountId == null) return;
    setState(() => _pickingPhoto = true);
    ScanComparisonPhoto? attachment;
    try {
      if (gallery) {
        final photo = await container
            .read(scanImagePickerProvider)
            .pickImage(
              source: ImageSource.gallery,
              requestFullMetadata: false,
            );
        if (!mounted ||
            photo == null ||
            container.read(authSessionProvider)?.accountId != accountId) {
          return;
        }
        final result = await inspectScanPhoto(photo, container.read(onDeviceScanAnalyzerProvider));
        if (!mounted) return;
        attachment = result.attachment;
        if (attachment == null) {
          await showScanGateRejectionDialog(
            context,
            kind: ScanGateRejectionKind.notFood,
            customMessage: result.food.errorMessage ?? 'Aku belum bisa mengenali isi foto ini. Coba pilih foto hidangan yang lebih jelas atau dekatkan ke tulisan kemasan.',
          );
        }
      } else {
        attachment = await context.push<ScanComparisonPhoto>(AppRoutes.scanAttachment);
      }
    } on FormatException {
      if (mounted) _showFeedback('Foto ini tidak bisa dibuka. Coba pilih foto yang lebih kecil.');
    } on PlatformException {
      if (mounted) _showFeedback('Galeri belum bisa dibuka. Coba lagi, ya.');
    } catch (_) {
      if (mounted) _showFeedback('Foto belum bisa diperiksa. Coba foto lain, ya.');
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
    final selected = attachment;
    if (!mounted || selected == null || _photos.length >= 2) return;
    if (container.read(authSessionProvider)?.accountId != accountId) return;
    if (_photos.isNotEmpty && _photos.first.kind != selected.kind) {
      final expected = _photos.first.kind == ScanPhotoKind.product ? 'produk' : 'hidangan';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pilih dua foto sejenis'),
          content: Text('Foto pertama berisi $expected. Pilih satu foto $expected lagi, ya.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Pilih ulang'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() => _photos.add(selected));
  }

  Future<void> _sendMessage() async {
    final container = _tryContainer();
    if (container == null || !_hasLiveSession() || _photos.length == 1 || _pickingPhoto) return;
    final chat = container.read(assistantChatProvider);
    if (chat.isStreaming || chat.isLoading) return;

    final draft = _messageController.text;
    final photos = List<ScanComparisonPhoto>.of(_photos);
    final message = draft.trim().isNotEmpty
        ? draft.trim()
        : photos.length == 2
        ? 'Bandingkan dua foto ini.'
        : '';
    if (message.isEmpty) return;

    final isComparison =
        photos.length == 2 ||
        RegExp(
          r'\b(?:bandingkan|perbandingan|versus|vs)\b',
          caseSensitive: false,
        ).hasMatch(message);
    _messageController.clear();
    _scrollToBottom();
    final sent = await container
        .read(assistantChatProvider.notifier)
        .sendMessage(
          mode: isComparison ? AssistantMode.comparison : AssistantMode.consultation,
          message: message,
          scanId: photos.isEmpty ? _effectiveScanId : null,
          scanRevision: photos.isEmpty ? _effectiveScanRevision : null,
          journalEntryId: photos.isEmpty ? _effectiveJournalEntryId : null,
          initialTitle: photos.isEmpty ? _effectiveContextTitle : 'Perbandingan dua foto',
          photos: photos,
        );
    if (!mounted) return;
    if (sent) {
      setState(_photos.clear);
    } else {
      _messageController.text = draft;
    }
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
    if (!_hasLiveSession()) return _buildRoom(context);
    return Consumer(
      builder: (context, ref, _) =>
          _buildRoom(context, state: ref.watch(assistantChatProvider), ref: ref),
    );
  }

  Widget _buildRoom(BuildContext context, {AssistantChatState? state, WidgetRef? ref}) {
    final busy = state?.isStreaming ?? false;
    final loading = state?.isLoading ?? false;
    final showNavigation = MediaQuery.viewInsetsOf(context).bottom == 0;
    final canSend = state != null && !busy && !loading && !_pickingPhoto && _photos.length != 1;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: SeporseeTopAppBar(
        maxContentWidth: 640,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ref != null) ...[
              IconButton(
                tooltip: 'Riwayat percakapan',
                color: AppColors.primaryGreen,
                icon: const Icon(Icons.history),
                onPressed: busy || loading ? null : () => unawaited(_openConversationsSheet(ref)),
              ),
              IconButton(
                tooltip: 'Percakapan baru',
                color: AppColors.primaryGreen,
                icon: const Icon(Icons.edit_square),
                onPressed: busy
                    ? null
                    : () {
                        setState(() {
                          _detachedFromInitialContext = true;
                          _photos.clear();
                        });
                        _messageController.clear();
                        ref.read(assistantChatProvider.notifier).startNewConversation();
                      },
              ),
            ],
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: !showNavigation,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                if (_effectiveContextTitle case final title?)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: InputChip(
                      backgroundColor: AppColors.softMint,
                      side: const BorderSide(color: AppColors.softCardDivider),
                      label: Text('Membahas $title', overflow: TextOverflow.ellipsis),
                      onDeleted: busy
                          ? null
                          : () => setState(() => _detachedFromInitialContext = true),
                    ),
                  ),
                Expanded(
                  child: state == null
                      ? Center(
                          child: TextButton(
                            onPressed: () => context.go(AppRoutes.login),
                            child: const Text('Masuk untuk menggunakan Asisten'),
                          ),
                        )
                      : _buildMessages(state, ref!),
                ),
                if (state?.errorMessage case final error?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: Text(error, style: const TextStyle(color: AppColors.dangerInk)),
                  ),
                if (_pickingPhoto)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('Sebentar, aku cek fotonya dulu.'),
                  ),
                if (_photos.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: Row(
                      children: [
                        for (final (index, attachment) in _photos.indexed)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: InputChip(
                              backgroundColor: AppColors.softMint,
                              side: const BorderSide(color: AppColors.softCardDivider),
                              avatar: ClipOval(
                                child: Image.memory(
                                  attachment.photo.bytes,
                                  width: 24,
                                  height: 24,
                                  cacheWidth: 48,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              label: Text('Foto ${index + 1}'),
                              onDeleted: busy
                                  ? null
                                  : () => setState(() => _photos.removeAt(index)),
                            ),
                          ),
                        if (_photos.length == 1)
                          Expanded(
                            child: Text(
                              _attachmentHint(_photos.first.kind),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.softCardDivider),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppColors.primaryGreen.withValues(alpha: 0.07),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        PopupMenuButton<bool>(
                          tooltip: 'Lampirkan foto',
                          enabled:
                              state != null &&
                              !busy &&
                              !loading &&
                              !_pickingPhoto &&
                              _photos.length < 2,
                          icon: const Icon(
                            Icons.add_photo_alternate_outlined,
                            color: AppColors.actionGreen,
                          ),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: false, child: Text('Ambil foto')),
                            PopupMenuItem(value: true, child: Text('Pilih dari galeri')),
                          ],
                          onSelected: (gallery) => unawaited(_pickAttachment(gallery: gallery)),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            focusNode: _inputFocusNode,
                            enabled: state != null && !busy,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1500,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 16),
                            textInputAction: TextInputAction.send,
                            onSubmitted: canSend ? (_) => unawaited(_sendMessage()) : null,
                            decoration: InputDecoration(
                              hintText: _photos.isEmpty ? 'Mau tanya apa?' : 'Tambahkan pertanyaan',
                              counterText: '',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('assistant_send_button'),
                          tooltip: 'Kirim pesan',
                          color: AppColors.actionGreen,
                          icon: const Icon(Icons.send_rounded),
                          onPressed: canSend ? () => unawaited(_sendMessage()) : null,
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
      bottomNavigationBar: showNavigation
          ? SeporseeBottomNavBar(activeTab: SeporseeNavTab.assistant, onTabSelected: _handleNavTab)
          : null,
    );
  }

  String _attachmentHint(ScanPhotoKind kind) =>
      kind == ScanPhotoKind.meal ? 'Tambahkan foto hidangan lain' : 'Tambahkan foto produk lain';

  Widget _buildMessages(AssistantChatState state, WidgetRef ref) {
    final pending = state.pendingUserMessage;
    final offset = pending == null ? 0 : 2;
    if (state.messages.isEmpty && pending == null) {
      return Center(
        child: state.isLoading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Hai! 👋\nMau cari ide makan, cek gizi, atau bandingkan dua foto?',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 17,
                    color: AppColors.textInk,
                    height: 1.5,
                  ),
                ),
              ),
      );
    }
    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      itemCount: state.messages.length + offset,
      itemBuilder: (context, index) {
        if (pending != null && index == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.freshMint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(state.streamStatusMessage ?? 'Menyiapkan jawaban...')),
              ],
            ),
          );
        }
        if (pending != null && index == 1) return _UserBubble(text: pending);
        final message = state.messages[state.messages.length - 1 - (index - offset)];
        return Padding(
          key: ValueKey(message.messageId),
          padding: const EdgeInsets.only(bottom: 10),
          child: message.isUser
              ? _UserBubble(text: message.content)
              : _LiveAssistantReplyCard(
                  message: message,
                  onResolveProposal: (proposalId, action) async {
                    final error = await ref
                        .read(assistantChatProvider.notifier)
                        .resolveProposal(proposalId: proposalId, action: action);
                    if (mounted) {
                      _showFeedback(
                        error ??
                            (action == 'confirm' ? 'Preferensi disimpan.' : 'Usulan diabaikan.'),
                      );
                    }
                  },
                ),
        );
      },
    );
  }
}

final class _FormattedAssistantText extends StatelessWidget {
  const _FormattedAssistantText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontFamily: AppTypography.fontFamily,
      fontSize: 16,
      color: AppColors.textInk,
      height: 1.5,
    );
    final formatted = text
        .replaceAll(r'\r\n', '\n')
        .replaceAll(r'\n', '\n')
        .replaceAll(RegExp(r'^[ \t]*[-*][ \t]+', multiLine: true), '• ')
        .replaceAllMapped(
          RegExp(r'^#{1,3}[ \t]+(.+)$', multiLine: true),
          (match) => '**${match[1]}**',
        );
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'(\*\*|__)([^\r\n]+?)\1');
    var cursor = 0;
    for (final match in pattern.allMatches(formatted)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: formatted.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(2),
          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textInk),
        ),
      );
      cursor = match.end;
    }
    if (cursor < formatted.length) {
      spans.add(TextSpan(text: formatted.substring(cursor)));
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
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: <double>[0.0, 0.42, 1.0],
              colors: <Color>[
                AppColors.warmLimeCtaStart,
                AppColors.lightMintCtaStart,
                AppColors.warmLimeCtaMid,
              ],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
            border: Border.all(
              color: AppColors.lightMintCtaEnd.withValues(alpha: 0.55),
              width: 1,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.lightMintCtaEnd.withValues(alpha: 0.24),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontFamily: AppTypography.fontFamily,
              fontSize: 16,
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

class _LiveAssistantReplyCard extends StatelessWidget {
  const _LiveAssistantReplyCard({
    required this.message,
    required this.onResolveProposal,
  });

  final AssistantChatMessage message;
  final Future<void> Function(String proposalId, String action) onResolveProposal;

  String _shortCitationLabel(AssistantCitation citation) {
    final title = citation.title.trim();
    final lower = title.toLowerCase();

    final permenkes = RegExp(
      r'(?:permenkes|peraturan\s+menteri\s+kesehatan)\b.*?no(?:mor|\.)?\s*(\d+)\s*(?:tahun\s*)?(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (permenkes != null) return 'Permenkes ${permenkes.group(1)}/${permenkes.group(2)}';

    final bpom = RegExp(
      r'(?:bpom|badan\s+pengawas\s+obat)\b.*?no(?:mor|\.)?\s*(\d+)\s*(?:tahun\s*)?(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (bpom != null) return 'BPOM ${bpom.group(1)}/${bpom.group(2)}';

    final bgn = RegExp(
      r'(?:bgn|badan\s+gizi\s+nasional)\b.*?no(?:mor|\.)?\s*(\d+)\s*(?:tahun\s*)?(\d{4})',
      caseSensitive: false,
    ).firstMatch(title);
    if (bgn != null) return 'BGN ${bgn.group(1)}/${bgn.group(2)}';

    if (lower.contains('tkpi') || lower.contains('komposisi pangan indonesia')) {
      return 'TKPI Kemenkes';
    }

    if (citation.kind == 'web') {
      final host = citation.publisher.trim().replaceFirst(RegExp(r'^www\.'), '');
      if (host.isNotEmpty) return host;
    }

    final compact = title
        .replaceFirst(RegExp(r'\s+tentang\s+.*$', caseSensitive: false), '')
        .trim();
    return compact.length > 22 ? '${compact.substring(0, 21).trimRight()}…' : compact;
  }

  List<({String label, String fullTitle, bool isWeb, List<AssistantCitation> items})>
  _groupCitations(List<AssistantCitation> citations) {
    final grouped =
        <String, ({String label, String fullTitle, bool isWeb, List<AssistantCitation> items})>{};
    for (final citation in citations) {
      final label = _shortCitationLabel(citation);
      final key = label.trim().toLowerCase();
      final existing = grouped[key];
      if (existing != null) {
        existing.items.add(citation);
      } else {
        grouped[key] = (
          label: label,
          fullTitle: citation.title,
          isWeb: citation.kind == 'web',
          items: <AssistantCitation>[citation],
        );
      }
    }
    return grouped.values.toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final structured = message.structured;
    final table = structured?.comparisonTable;
    final proposal = structured?.preferenceProposal;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: AppGradients.softLimeMintCard,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(22),
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
        border: Border.all(color: AppColors.softCardBorder),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryGreen.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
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
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.softCardDivider),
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
          if (structured != null && structured.citations.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: <Widget>[
                for (final group in _groupCitations(structured.citations))
                  Semantics(
                    button: true,
                    label: 'Detail sumber ${group.fullTitle}',
                    child: Material(
                      color: AppColors.surface.withValues(alpha: 0.92),
                      shape: const StadiumBorder(
                        side: BorderSide(color: AppColors.softCardDivider, width: 0.8),
                      ),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (dialogContext) {
                            final distinctTitles = group.items
                                .map((item) => item.title.trim())
                                .where((t) => t.isNotEmpty)
                                .toSet();
                            final showItemTitles = distinctTitles.length > 1;
                            final sections = <String>[];
                            for (final item in group.items) {
                              final parts = <String>[];
                              if (showItemTitles && item.title.trim().isNotEmpty) {
                                parts.add(item.title.trim());
                              }
                              final heading = item.pageNumber != null
                                  ? 'Hlm. ${item.pageNumber}: '
                                  : '';
                              final excerpt = item.excerpt.trim();
                              if (excerpt.isNotEmpty) {
                                parts.add('$heading$excerpt');
                              }
                              final url = item.url?.trim();
                              if (url != null && url.isNotEmpty) {
                                parts.add(url);
                              }
                              if (parts.isNotEmpty) {
                                sections.add(parts.join('\n'));
                              }
                            }
                            return AlertDialog(
                              title: Text(showItemTitles ? group.label : group.fullTitle),
                              content: SingleChildScrollView(
                                child: SelectableText(sections.join('\n\n')),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text('Tutup'),
                                ),
                              ],
                            );
                          },
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                group.isWeb ? Icons.public_rounded : Icons.menu_book_rounded,
                                size: 11,
                                color: AppColors.actionGreen,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  group.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.actionGreen,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
                color: AppColors.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.softCardDivider),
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
        ],
      ),
    );
  }
}
