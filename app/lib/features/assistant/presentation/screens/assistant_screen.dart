import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';

/// Layar Asisten Gizi AI (Desain 11: `11-asisten`).
///
/// Menampilkan header asisten, gelembung pesan pengguna, kartu perbandingan
/// gizi per 100 g (`Goreng` vs `Rebus`) beserta catatan alergi & sumber TKPI,
/// tombol `Salin jawaban` & `Lanjut tanya`, pemilih mode (`Bandingkan makanan`
/// / `Konsultasi tanya biasa`), bilah input pesan, serta bilah navigasi bawah.
class AssistantScreen extends StatefulWidget {
  /// Membuat [AssistantScreen].
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final List<String> _extraUserMessages = <String>[];

  String _selectedMode = 'Bandingkan makanan';
  bool _showModeSelector = true;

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
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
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
                        child: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppColors.primaryGreen,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Asisten Gizi AI',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.textInk,
                                    fontWeight: FontWeight.w700,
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
                                    'Siap konsultasi gizi & perbandingan',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: AppColors.textMuted),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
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
                            _messageController.text =
                                'Bagaimana kalau tempe bacem?';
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
                              isSelected:
                                  _selectedMode == 'Bandingkan makanan',
                              onTap: () => setState(
                                () => _selectedMode = 'Bandingkan makanan',
                              ),
                            ),
                            const SizedBox(height: 2),
                            _ModeOptionTile(
                              label: 'Konsultasi tanya biasa',
                              isSelected:
                                  _selectedMode == 'Konsultasi tanya biasa',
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
                        IconButton(
                          icon: const Icon(Icons.camera_alt_outlined),
                          color: AppColors.primaryGreen,
                          tooltip: 'Pindai makanan',
                          onPressed: () => context.push(AppRoutes.scan),
                        ),
                        InkWell(
                          onTap: () => setState(
                            () => _showModeSelector = !_showModeSelector,
                          ),
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.softMint,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.freshMint),
                            ),
                            child: const Icon(
                              Icons.view_column_outlined,
                              color: AppColors.primaryGreen,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            focusNode: _inputFocusNode,
                            onSubmitted: (_) => _sendMessage(),
                            decoration: const InputDecoration(
                              hintText: 'Ketik makanan atau pesan...',
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: _sendMessage,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryGreen,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 19,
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
            color: AppColors.softMint,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textInk,
                  fontWeight: FontWeight.w500,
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
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: onCopy,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textInk,
                    side: const BorderSide(color: AppColors.borderStrong),
                    shape: const StadiumBorder(),
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text(
                    'Salin jawaban',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onFollowUp,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.softMint,
                    foregroundColor: AppColors.textInk,
                    shape: const StadiumBorder(),
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text(
                    'Lanjut tanya',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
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
                color: isSelected
                    ? AppColors.primaryGreen
                    : AppColors.borderStrong,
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
