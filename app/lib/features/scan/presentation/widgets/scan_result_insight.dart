import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import 'scan_nutrition_icons.dart';

enum _InsightTier { summary, advice, calculation }

/// Bagian penjelasan hasil pindai dengan hierarki visual yang dibedakan sesuai perannya:
///
/// - [ScanResultInsight.summary]: sorotan sekunder bergradien Warm Lime-Mint agar langsung terbaca.
/// - [ScanResultInsight.advice]: kartu saran terstruktur bertata letak horizontal dengan ikon piring seimbang.
/// - [ScanResultInsight.calculation]: catatan perhitungan bernuansa tenang, disertai blok peringatan alergen bila ada.
class ScanResultInsight extends StatelessWidget {
  /// Inti temuan dari makanan atau produk yang dipilih (sorotan sekunder).
  const ScanResultInsight.summary(this.body, {super.key})
    : title = 'Ringkasan',
      detail = null,
      _tier = _InsightTier.summary;

  /// Langkah praktis berikutnya berdasarkan jurnal harian bila tersedia.
  const ScanResultInsight.advice(this.body, {super.key})
    : title = 'Saran',
      detail = null,
      _tier = _InsightTier.advice;

  /// Penjelasan ringkas dasar perhitungan angka gizi serta catatan alergen opsional.
  const ScanResultInsight.calculation(this.body, {this.detail, super.key})
    : title = 'Catatan perhitungan',
      _tier = _InsightTier.calculation;

  /// Judul bagian.
  final String title;

  /// Isi utama bagian.
  final String body;

  /// Rincian tambahan (mis. bahan yang perlu diperiksa untuk alergi).
  final String? detail;

  final _InsightTier _tier;

  @override
  Widget build(BuildContext context) {
    return switch (_tier) {
      _InsightTier.summary => _buildSummarySpotlight(context),
      _InsightTier.advice => _buildAdviceCard(context),
      _InsightTier.calculation => _buildCalculationNote(context),
    };
  }

  Widget _buildSummarySpotlight(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      key: const Key('scan_result_summary_spotlight'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      decoration: BoxDecoration(
        gradient: AppGradients.softLimeMintCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.freshMint.withValues(alpha: 0.36),
          width: 1.25,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryGreen.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Center(
                  child: ScanNutritionIcon(
                    kind: ScanNutritionIconKind.summary,
                    size: 19,
                    strokeColor: Colors.white,
                    fillColor: AppColors.freshLime.withValues(alpha: 0.45),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.wordmarkForest,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          const Divider(height: 1, thickness: 1, color: AppColors.softCardDivider),
          const SizedBox(height: 11),
          Text(
            body,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textInk,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdviceCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      key: const Key('scan_result_advice_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.limeMist,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.softCardBorder),
            ),
            child: Center(
              child: ScanNutritionIcon(
                kind: ScanNutritionIconKind.advice,
                size: 20,
                strokeColor: AppColors.actionGreen,
                fillColor: AppColors.freshLime.withValues(alpha: 0.65),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.actionGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  body,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13.8,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textInk,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculationNote(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      key: const Key('scan_result_calculation_note'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mintControlFill.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const ScanNutritionIcon(
                kind: ScanNutritionIconKind.calculation,
                size: 17,
                strokeColor: AppColors.textMuted,
                fillColor: AppColors.dividerSoft,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12.6,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
              height: 1.48,
            ),
          ),
          if (detail case final allergenNote?) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF7EC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.32),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: ScanNutritionIcon(
                      kind: ScanNutritionIconKind.allergen,
                      size: 18,
                      strokeColor: AppColors.warning,
                      fillColor: Color(0xFFFDE68A),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      allergenNote,
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 12.6,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF7C3A06),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
