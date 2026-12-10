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
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            TextButton(
                              key: const Key('legal_back_button'),
                              onPressed: () => _handleBack(context),
                              style: const ButtonStyle(
                                minimumSize: WidgetStatePropertyAll<Size>(
                                  Size(48, 48),
                                ),
                                padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                  EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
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
                                  const SizedBox(width: 2),
                                  Text(
                                    l10n.backButtonTooltip,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.fontFamily,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.only(left: 12),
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
                                      fontSize: 12.5,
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
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    _LegalSectionHeader(
                                      icon: FlexDuoIconKind.document,
                                      badgeColor: AppColors.softMint,
                                      title: liveLegal?.terms.title ?? l10n.legalTermsSectionTitle,
                                    ),
                                    const SizedBox(height: 16),
                                    if (liveLegal != null)
                                      _LegalClauseItem(
                                        number: '01',
                                        title:
                                            'Versi ${liveLegal.terms.version} (${liveLegal.terms.effectiveDate})',
                                        body: liveLegal.terms.body,
                                        showDivider: false,
                                      )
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
                                            title:
                                                liveLegal?.privacy.title ??
                                                l10n.legalPrivacySectionTitle,
                                          ),
                                          const SizedBox(height: 16),
                                          if (liveLegal != null)
                                            _LegalClauseItem(
                                              number: '01',
                                              title:
                                                  'Versi ${liveLegal.privacy.version} (${liveLegal.privacy.effectiveDate})',
                                              body: liveLegal.privacy.body,
                                              showDivider: false,
                                            )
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
                                        constraints: const BoxConstraints(minHeight: 40),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 10,
                                          ),
                                          child: Center(
                                            child: Text(
                                              l10n.legalFooterNote,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontFamily: AppTypography.fontFamily,
                                                fontSize: 11.5,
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
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textInk,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                      height: 1.45,
                    ),
                  ),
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
