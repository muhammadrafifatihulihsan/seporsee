import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../providers/auth_providers.dart';

/// Bagian awal yang disorot ketika membuka halaman Ketentuan & Privasi (`06`).
enum LegalDocumentSection {
  /// Bagian pertama berisi ketentuan penggunaan layanan seporsee.
  terms,

  /// Bagian kedua berisi kebijakan pengumpulan, perlindungan, dan hak data.
  privacy;

  /// Memetakan nilai parameter kueri URL menjadi [LegalDocumentSection].
  static LegalDocumentSection fromQuery(String? value) {
    return value == LegalDocumentSection.privacy.name
        ? LegalDocumentSection.privacy
        : LegalDocumentSection.terms;
  }
}

/// Layar lengkap Syarat & Ketentuan serta Kebijakan Privasi (`06-syarat-ketentuan-dan-privasi`).
final class LegalTermsPrivacyScreen extends ConsumerStatefulWidget {
  /// Membuat widget [LegalTermsPrivacyScreen] dengan bagian tujuan [initialSection].
  const LegalTermsPrivacyScreen({
    super.key,
    this.initialSection = LegalDocumentSection.terms,
  });

  /// Bagian dokumen yang digulirkan menjadi sorotan awal saat halaman dibuka.
  final LegalDocumentSection initialSection;

  @override
  ConsumerState<LegalTermsPrivacyScreen> createState() => _LegalTermsPrivacyScreenState();
}

final class _LegalTermsPrivacyScreenState extends ConsumerState<LegalTermsPrivacyScreen> {
  final GlobalKey _privacySectionKey = GlobalKey();
  bool _didScrollToInitialSection = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didScrollToInitialSection) {
      return;
    }
    _didScrollToInitialSection = true;

    if (widget.initialSection == LegalDocumentSection.privacy) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final targetContext = _privacySectionKey.currentContext;
        if (!mounted || targetContext == null) {
          return;
        }
        final disableAnimations = MediaQuery.disableAnimationsOf(context);
        unawaited(
          Scrollable.ensureVisible(
            targetContext,
            duration: disableAnimations ? Duration.zero : const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: 0.08,
          ),
        );
      });
    }
  }

  List<Widget> _buildLiveClauses(String rawBody) {
    final blocks = rawBody
        .split(RegExp(r'\r?\n\s*\r?\n'))
        .map((block) => block.trim())
        .where((block) => block.isNotEmpty)
        .toList(growable: false);
    final numberedPattern = RegExp(r'^(\d+)\.\s*(.+)$');
    final parsed = <({String number, String title, String body})>[];

    for (final block in blocks) {
      final lines = block.split(RegExp(r'\r?\n')).map((l) => l.trim()).where((l) => l.isNotEmpty);
      if (lines.isEmpty) continue;
      final firstLine = lines.first;
      final match = numberedPattern.firstMatch(firstLine);
      if (match != null) {
        final numStr = match.group(1)!.padLeft(2, '0');
        final title = match.group(2)!.trim();
        final body = lines.skip(1).join('\n');
        parsed.add((number: numStr, title: title, body: body));
      } else if (parsed.isEmpty) {
        // Paragraf pembuka sebelum pasal bernomor
        continue;
      } else {
        final last = parsed.removeLast();
        parsed.add((
          number: last.number,
          title: last.title,
          body: last.body.isEmpty ? block : '${last.body}\n$block',
        ));
      }
    }

    if (parsed.isEmpty) {
      return <Widget>[
        _LegalClauseItem(
          number: '01',
          title: 'Ketentuan Berlaku',
          body: rawBody.trim(),
          showDivider: false,
        ),
      ];
    }

    return <Widget>[
      for (var i = 0; i < parsed.length; i++)
        _LegalClauseItem(
          number: parsed[i].number,
          title: parsed[i].title,
          body: parsed[i].body,
          showDivider: i < parsed.length - 1,
        ),
    ];
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final liveLegal = ref.watch(currentLegalDocumentsProvider).asData?.value;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surface,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppGradients.heroAir,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 24, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              TextButton(
                                key: const Key('legal_back_button'),
                                onPressed: () => _handleBack(context),
                                style: const ButtonStyle(
                                  minimumSize: WidgetStatePropertyAll<Size>(
                                    Size(48, 44),
                                  ),
                                  padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                    EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const FlexDuoIcon(
                                      kind: FlexDuoIconKind.chevronLeft,
                                      size: 22,
                                      strokeColor: AppColors.textInk,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      l10n.backButtonTooltip,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textInk,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Semantics(
                                      header: true,
                                      child: Text(
                                        l10n.legalPageTitle,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.fontFamily,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textInk,
                                          height: 1.2,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      liveLegal != null
                                          ? 'Versi ${liveLegal.terms.version} · Berlaku ${liveLegal.terms.effectiveDate}'
                                          : l10n.legalEffectiveDate,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      border: Border(
                        top: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      child: SingleChildScrollView(
                        child: SafeArea(
                          top: false,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: SizedBox(
                                width: double.infinity,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      _LegalSectionHeader(
                                        icon: FlexDuoIconKind.document,
                                        badgeColor: AppColors.softMint,
                                        title: l10n.legalTermsSectionTitle,
                                      ),
                                      const SizedBox(height: 16),
                                      if (liveLegal != null)
                                        ..._buildLiveClauses(liveLegal.terms.body)
                                      else ...<Widget>[
                                        _LegalClauseItem(
                                          number: '01',
                                          title: l10n.legalTermsClause1Title,
                                          body: l10n.legalTermsClause1Body,
                                          showDivider: true,
                                        ),
                                        _LegalClauseItem(
                                          number: '02',
                                          title: l10n.legalTermsClause2Title,
                                          body: l10n.legalTermsClause2Body,
                                          showDivider: true,
                                        ),
                                        _LegalClauseItem(
                                          number: '03',
                                          title: l10n.legalTermsClause3Title,
                                          body: l10n.legalTermsClause3Body,
                                          showDivider: false,
                                        ),
                                      ],
                                      const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 20),
                                        child: Divider(
                                          color: AppColors.dividerSoft,
                                          thickness: 1.2,
                                          height: 1,
                                        ),
                                      ),
                                      Container(
                                        key: _privacySectionKey,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: <Widget>[
                                            _LegalSectionHeader(
                                              icon: FlexDuoIconKind.shieldCheck,
                                              badgeColor: AppColors.limeMist,
                                              title: l10n.legalPrivacySectionTitle,
                                            ),
                                            const SizedBox(height: 16),
                                            if (liveLegal != null)
                                              ..._buildLiveClauses(liveLegal.privacy.body)
                                            else ...<Widget>[
                                              _LegalClauseItem(
                                                number: '01',
                                                title: l10n.legalPrivacyClause1Title,
                                                body: l10n.legalPrivacyClause1Body,
                                                showDivider: true,
                                              ),
                                              _LegalClauseItem(
                                                number: '02',
                                                title: l10n.legalPrivacyClause2Title,
                                                body: l10n.legalPrivacyClause2Body,
                                                showDivider: true,
                                              ),
                                              _LegalClauseItem(
                                                number: '03',
                                                title: l10n.legalPrivacyClause3Title,
                                                body: l10n.legalPrivacyClause3Body,
                                                showDivider: false,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: AppColors.canvas,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: AppColors.borderSubtle,
                                          ),
                                        ),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(minHeight: 42),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 11,
                                            ),
                                            child: Center(
                                              child: Text(
                                                l10n.legalFooterNote,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontFamily: AppTypography.fontFamily,
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _LegalSectionHeader extends StatelessWidget {
  const _LegalSectionHeader({
    required this.icon,
    required this.badgeColor,
    required this.title,
  });

  final FlexDuoIconKind icon;
  final Color badgeColor;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Row(
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: SizedBox(
              width: 30,
              height: 30,
              child: Center(
                child: FlexDuoIcon(
                  kind: icon,
                  size: 20,
                  strokeColor: AppColors.legalLinkGreen,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _LegalClauseItem extends StatelessWidget {
  const _LegalClauseItem({
    required this.number,
    required this.title,
    required this.body,
    required this.showDivider,
  });

  final String number;
  final String title;
  final String body;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 26),
              child: Text(
                number,
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.legalLinkGreen,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textInk,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _LegalClauseBody(body: body),
                ],
              ),
            ),
          ],
        ),
        if (showDivider)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              color: AppColors.authSegmentTrack,
              thickness: 1,
              height: 1,
            ),
          ),
      ],
    );
  }
}

final class _LegalClauseBody extends StatelessWidget {
  const _LegalClauseBody({required this.body});

  final String body;

  @override
  Widget build(BuildContext context) {
    final lines = body
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);

    if (lines.length <= 1 && !body.trimLeft().startsWith('- ')) {
      return Text(
        body,
        style: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: AppColors.textMuted,
          height: 1.5,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var i = 0; i < lines.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 6),
          if (lines[i].startsWith('- '))
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 7, right: 8),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.legalLinkGreen,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox(width: 4.5, height: 4.5),
                  ),
                ),
                Expanded(
                  child: Text(
                    lines[i].substring(2).trim(),
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            )
          else
            Text(
              lines[i],
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
        ],
      ],
    );
  }
}
