import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_feedback.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../../home/domain/entities/home_dashboard.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../domain/entities/daily_nutrition_advice.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';
import '../widgets/scan_nutrition_icons.dart';
import '../widgets/scan_result_insight.dart';

/// Layar hasil estimasi gizi makanan (Desain 14: `14-scan-hasil-estimasi`).
///
/// Hierarki tampilan disusun dalam empat tingkat:
/// 1. Sorotan utama: kartu hero energi dan kartu nutrisi makro/mikro.
/// 2. Sorotan sekunder: bagian `Ringkasan` bergaya Warm Lime-Mint.
/// 3. Bagian terstruktur: `Saran` langkah praktis berikutnya.
/// 4. Referensi tenang: `Catatan perhitungan` beserta peringatan alergen bila ada.
class ScanEstimationResultScreen extends StatefulWidget {
  /// Membuat [ScanEstimationResultScreen].
  const ScanEstimationResultScreen({super.key, this.journalEntry});

  /// Catatan tersimpan membuka tampilan baca saja untuk revisi yang sama.
  final JournalEntry? journalEntry;

  @override
  State<ScanEstimationResultScreen> createState() => _ScanEstimationResultScreenState();
}

enum _PortionSize {
  small('Porsi kecil (~180 g)', 0.72),
  medium('Porsi sedang (~260 g)', 1.0),
  large('Porsi besar (~360 g)', 1.35);

  const _PortionSize(this.label, this.multiplier);
  final String label;
  final double multiplier;
}

class _ScanEstimationResultScreenState extends State<ScanEstimationResultScreen> {
  _PortionSize _portion = _PortionSize.medium;
  String _cookingMethod = 'Digoreng';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.journalEntry case final entry?) {
      debugPrint('[scan.history] event=open kind=${entry.scanKind} revision=${entry.scanRevision}');
    }
  }

  MealScanSnapshot? _readLiveMealScan() {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      if (container.read(authSessionProvider) == null) return null;
      return container.read(scanWorkflowProvider).activeMealScan;
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleAskAi() async {
    if (widget.journalEntry case final entry?) {
      context.go(
        Uri(
          path: AppRoutes.assistant,
          queryParameters: {'journalEntryId': entry.id, 'title': entry.title},
        ).toString(),
      );
      return;
    }
    final live = _readLiveMealScan();
    if (live != null) {
      context.go(
        Uri(
          path: AppRoutes.assistant,
          queryParameters: <String, String>{
            'scanId': live.scanId,
            'scanRevision': live.revision.toString(),
            'title': live.title,
          },
        ).toString(),
      );
      return;
    }
    _showFeedback('Membuka Asisten AI untuk Nasi Ayam Goreng & Tumis...');
  }

  Future<void> _handleSaveToJournal() async {
    if (_isSaving) return;
    final live = _readLiveMealScan();
    if (live == null) {
      _showFeedback('Nasi Ayam Goreng & Tumis ditambahkan ke Jurnal');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final mealType = await showDialog<JournalMealType>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Pilih waktu makan'),
          contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: <Widget>[
            for (final type in JournalMealType.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: () => Navigator.of(dialogContext).pop(type),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            type.label,
                            style: Theme.of(dialogContext).textTheme.titleSmall?.copyWith(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textInk,
                            ),
                          ),
                        ),
                        SeporseeIcons.chevronRight(
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
      if (mealType == null || !mounted) return;

      final container = ProviderScope.containerOf(context, listen: false);
      final result = await container
          .read(scanWorkflowProvider.notifier)
          .saveActiveMealToJournal(mealType: mealType);
      if (!mounted) return;
      switch (result) {
        case Success<JournalEntry>(:final value):
          _showFeedback('${value.title} ditambahkan ke Jurnal (${mealType.label}).');
          context.go(AppRoutes.history);
        case Failure<JournalEntry>(:final exception):
          _showFeedback(exception.message);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showFeedback(String message) {
    showSeporseeToast(context, message);
  }

  Future<void> _openEditPortionSheet() async {
    var tempPortion = _portion;
    var tempMethod = _cookingMethod;
    var useCustomGrams = false;
    final gramsController = TextEditingController(text: '250');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final textTheme = Theme.of(context).textTheme;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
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
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Edit porsi & cara olah',
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textInk,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Ukuran porsi',
                  style: textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                ..._PortionSize.values.map(
                  (size) {
                    final selected = !useCustomGrams && tempPortion == size;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _PortionOptionTile(
                        label: size.label,
                        selected: selected,
                        onTap: () => setSheetState(() {
                          useCustomGrams = false;
                          tempPortion = size;
                        }),
                      ),
                    );
                  },
                ),
                _PortionOptionTile(
                  label: 'Berat kustom (Gram)',
                  selected: useCustomGrams,
                  onTap: () => setSheetState(() => useCustomGrams = true),
                ),
                if (useCustomGrams) ...<Widget>[
                  const SizedBox(height: 10),
                  TextField(
                    controller: gramsController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Berat porsi (gram)',
                      suffixText: 'g',
                      filled: true,
                      fillColor: AppColors.canvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.borderStrong),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.borderStrong),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Cara pengolahan',
                  style: textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <String>['Digoreng', 'Dipanggang', 'Direbus', 'Ditumis']
                      .map(
                        (method) => ChoiceChip(
                          label: Text(method),
                          selected: tempMethod == method,
                          selectedColor: AppColors.softMint,
                          backgroundColor: AppColors.canvas,
                          side: BorderSide(
                            color: tempMethod == method
                                ? AppColors.primaryGreen
                                : AppColors.borderStrong,
                          ),
                          labelStyle: TextStyle(
                            color: tempMethod == method ? AppColors.primaryDark : AppColors.textInk,
                            fontWeight: tempMethod == method ? FontWeight.w700 : FontWeight.w600,
                            fontSize: 13,
                          ),
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) => setSheetState(() => tempMethod = method),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 22),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradients.forestCta,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('Terapkan porsi'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    final parsedGrams = double.tryParse(gramsController.text.trim().replaceAll(',', '.'));
    gramsController.dispose();

    if (saved == true && mounted) {
      final live = _readLiveMealScan();
      if (live != null) {
        final apiPortion = useCustomGrams
            ? ScanPortionSize.grams
            : switch (tempPortion) {
                _PortionSize.small => ScanPortionSize.small,
                _PortionSize.medium => ScanPortionSize.medium,
                _PortionSize.large => ScanPortionSize.large,
              };
        final container = ProviderScope.containerOf(context, listen: false);
        final res = await container
            .read(scanWorkflowProvider.notifier)
            .updateMealPortion(
              portionSize: apiPortion,
              cookingMethod: ScanCookingMethod.fromValue(tempMethod),
              portionGrams: useCustomGrams ? (parsedGrams ?? 250) : null,
            );
        if (!mounted) return;
        switch (res) {
          case Success<MealScanSnapshot>(:final value):
            setState(() {
              _portion = tempPortion;
              _cookingMethod = tempMethod;
            });
            _showFeedback(
              'Porsi diperbarui ke ${value.result?.portionSummary ?? value.portionSummary}',
            );
          case Failure<MealScanSnapshot>(:final exception):
            _showFeedback(exception.message);
        }
        return;
      }

      setState(() {
        _portion = tempPortion;
        _cookingMethod = tempMethod;
      });
      _showFeedback('Porsi diperbarui ke ${tempPortion.label}');
    }
  }

  void _handleNavTab(SeporseeNavTab tab) {
    switch (tab) {
      case SeporseeNavTab.home:
        context.go(AppRoutes.home);
      case SeporseeNavTab.assistant:
        context.go(AppRoutes.assistant);
      case SeporseeNavTab.scan:
        context.go(AppRoutes.scan);
      case SeporseeNavTab.history:
        context.go(AppRoutes.history);
      case SeporseeNavTab.profile:
        context.go(AppRoutes.profile);
    }
  }

  MealScanResult _previewResult() {
    String scaled(double amount) => (amount * _portion.multiplier).toStringAsFixed(1);
    return MealScanResult(
      source: 'Pratinjau',
      completeness: 'complete',
      totalGrams: 260 * _portion.multiplier,
      portionSummary: '',
      variationLabel: 'Variasi olah sedang',
      fiberLevel: 'adequate',
      sodiumLevel: 'moderate',
      consumed: {
        'energyKcal': scaled(540),
        'carbohydrateG': scaled(52),
        'fatG': scaled(22),
        'proteinG': scaled(28),
        'fibreG': scaled(4.2),
        'sodiumMg': scaled(410),
      },
      energyRangeMin: scaled(490),
      energyRangeMax: scaled(595),
    );
  }

  @override
  Widget build(BuildContext context) {
    try {
      ProviderScope.containerOf(context, listen: false);
    } on StateError {
      return _buildScaffold(context, preview: widget.journalEntry == null);
    }

    return Consumer(
      builder: (context, ref, _) {
        final signedIn = ref.watch(authSessionProvider) != null;
        final entry = widget.journalEntry;
        final scanId = entry?.scanId;
        final revision = entry?.scanRevision;
        if (signedIn && entry?.scanKind == 'meal' && scanId != null && revision != null) {
          final provider = journalMealRevisionProvider((scanId: scanId, revision: revision));
          final saved = ref.watch(provider);
          return _buildScaffold(
            context,
            live: saved.asData?.value,
            isLoading: saved.isLoading,
            onRetry: saved.hasError ? () => ref.invalidate(provider) : null,
          );
        }
        return _buildScaffold(
          context,
          live: signedIn && entry == null ? ref.watch(scanWorkflowProvider).activeMealScan : null,
          preview: !signedIn && entry == null,
          dashboard: signedIn && entry == null
              ? ref.watch(homeDashboardProvider).asData?.value
              : null,
        );
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    MealScanSnapshot? live,
    bool preview = false,
    bool isLoading = false,
    VoidCallback? onRetry,
    HomeDashboardData? dashboard,
  }) {
    final entry = widget.journalEntry;
    final result = live?.result ?? (preview ? _previewResult() : null);
    final displayTitle =
        entry?.title ?? live?.title ?? (preview ? 'Nasi Ayam Goreng & Tumis' : 'Hidangan');
    final displaySubtitle = result?.portionSummary.isNotEmpty == true
        ? result!.portionSummary
        : entry != null
        ? '${entry.dateGroupLabel} \u00B7 ${entry.timeLabel}'
        : live?.portionSummary.isNotEmpty == true
        ? live!.portionSummary
        : preview
        ? '${_portion.label} \u00B7 $_cookingMethod'
        : '';
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const FlexDuoIcon(
            kind: FlexDuoIconKind.chevronLeft,
            size: 24,
            strokeColor: AppColors.textInk,
          ),
          tooltip: 'Kembali',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        titleSpacing: 0,
        title: Text(
          entry?.scanKind == 'label' ? 'Hasil gizi label' : 'Hasil estimasi',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 19.5,
            color: AppColors.textInk,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.25,
          ),
        ),
        actions: <Widget>[
          if (entry == null && (preview || live != null))
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: OutlinedButton.icon(
                onPressed: _isSaving ? null : _openEditPortionSheet,
                icon: SeporseeIcons.edit(size: 16),
                label: const Text(
                  'Edit porsi',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.textInk,
                  side: const BorderSide(color: AppColors.borderStrong),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  minimumSize: const Size(44, 44),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            6,
            16,
            SeporseeBottomNavBar.scrollBottomPadding(context),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _MealIdentityHeader(
                    title: displayTitle,
                    subtitle: displaySubtitle,
                    category: entry?.productCategory,
                    description: entry?.productDescription,
                  ),
                  if (isLoading) ...<Widget>[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: const LinearProgressIndicator(
                        minHeight: 4,
                        color: AppColors.primaryGreen,
                        backgroundColor: AppColors.splashTrack,
                        semanticsLabel: 'Memuat rincian hasil estimasi',
                      ),
                    ),
                  ],
                  if (onRetry != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderStrong),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Expanded(
                            child: Text(
                              'Rincian revisi belum berhasil dimuat.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: onRetry,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primaryGreen,
                              minimumSize: const Size(44, 44),
                            ),
                            child: const Text(
                              'Muat ulang rincian revisi',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _NutritionSummary(
                    result: result,
                    entry: entry,
                    title: displayTitle,
                    dashboard: dashboard,
                  ),
                  if (entry != null || live != null || preview) ...<Widget>[
                    const SizedBox(height: 20),
                    _ResultActionFooter(
                      canSaveToJournal: entry == null && (live != null || preview),
                      isSaving: _isSaving,
                      onAskAi: () => unawaited(_handleAskAi()),
                      onSaveToJournal: () => unawaited(_handleSaveToJournal()),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SeporseeBottomNavBar(
        activeTab: SeporseeNavTab.scan,
        onTabSelected: _handleNavTab,
      ),
    );
  }
}

class _MealIdentityHeader extends StatelessWidget {
  const _MealIdentityHeader({
    required this.title,
    required this.subtitle,
    this.category,
    this.description,
  });

  final String title;
  final String subtitle;
  final String? category;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoryLabel = switch (category) {
      'drink' => 'Minuman',
      'snack' => 'Camilan',
      'meal' => 'Makanan siap santap',
      null => null,
      _ => 'Produk kemasan',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: textTheme.headlineMedium?.copyWith(
            fontSize: 23.5,
            color: AppColors.textInk,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.45,
            height: 1.18,
          ),
        ),
        if (subtitle.isNotEmpty) ...<Widget>[
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
        ],
        if (categoryLabel != null) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.mintControlFill,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Text(
              categoryLabel,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textInk,
              ),
            ),
          ),
        ],
        if (description case final desc? when desc.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            desc,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 13,
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

class _NutritionSummary extends StatelessWidget {
  const _NutritionSummary({required this.title, this.result, this.entry, this.dashboard});

  final String title;
  final MealScanResult? result;
  final JournalEntry? entry;
  final HomeDashboardData? dashboard;

  @override
  Widget build(BuildContext context) {
    final values = result?.consumed ?? entry?.consumedNutrients ?? const <String, String>{};
    final format = NumberFormat.decimalPatternDigits(locale: 'id_ID', decimalDigits: 1)
      ..minimumFractionDigits = 0;
    final isLabel = entry?.scanKind == 'label';
    final partial = result?.completeness == 'partial';
    bool isPartial(String key) =>
        result?.missingNutrients.contains(key) == true ||
        (partial && (result?.calculationVersion ?? 0) < 2);

    double? value(String key) {
      final parsed = double.tryParse(values[key] ?? '');
      return parsed != null && parsed.isFinite && parsed >= 0 ? parsed : null;
    }

    String amount(String key, String unit) {
      final number = value(key);
      return number == null ? 'Tidak tercatat' : '${format.format(number)} $unit';
    }

    final energy = value('energyKcal');
    final carbs = value('carbohydrateG');
    final protein = value('proteinG');
    final fat = value('fatG');
    final fiber = value('fibreG');
    final sodium = value('sodiumMg');

    final low = double.tryParse(result?.energyRangeMin ?? '');
    final high = double.tryParse(result?.energyRangeMax ?? '');
    final range =
        energy != null &&
            !isPartial('energyKcal') &&
            low != null &&
            high != null &&
            low.isFinite &&
            high.isFinite &&
            low >= 0 &&
            low <= energy.round() &&
            energy.round() <= high &&
            high > low
        ? 'Perkiraan ${format.format(low)} sampai ${format.format(high)} kkal'
        : null;

    final hasCompleteMacroShare =
        carbs != null &&
        protein != null &&
        fat != null &&
        !isPartial('carbohydrateG') &&
        !isPartial('proteinG') &&
        !isPartial('fatG') &&
        (carbs + protein + fat) > 0;

    final summary = _buildSummaryCopy(
      title: title,
      isLabel: isLabel,
      isSavedEntry: entry != null,
      energy: energy,
      energyPartial: isPartial('energyKcal'),
      protein: protein,
      proteinPartial: isPartial('proteinG'),
      format: format,
    );

    final selected = <String, String>{
      for (final pair in values.entries)
        if (!isPartial(pair.key)) pair.key: pair.value,
    };

    final recordedPortion = result?.totalGrams;
    final note = isLabel
        ? 'Nilai gizi dihitung mengikuti tabel informasi pada kemasan sesuai jumlah sajian yang dicatat.'
        : '${recordedPortion != null && recordedPortion > 0 ? 'Berat porsi diperkirakan sekitar ${format.format(recordedPortion)} g.' : 'Ukuran porsi diperkirakan dari foto dan pilihanmu.'} '
              '${partial ? 'Hanya bagian hidangan yang memiliki data gizi yang ikut dihitung.' : 'Angka aktual dapat berubah sesuai takaran, bahan, dan cara olah.'}';
    final allergens = result?.allergens ?? const <String>[];

    final fiberCue = fiber != null && !isPartial('fibreG')
        ? _levelCueForFiber(result?.fiberLevel)
        : null;
    final sodiumCue = sodium != null && !isPartial('sodiumMg')
        ? _levelCueForSodium(result?.sodiumLevel)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // TIER 1A: Hero Energi (titik fokus utama layar)
        _EnergyHeroCard(
          value: amount('energyKcal', 'kkal'),
          recorded: energy != null,
          range: range,
          isPartial: partial,
          macroShare: hasCompleteMacroShare
              ? _MacroShareData.fromGrams(carbs: carbs, protein: protein, fat: fat)
              : null,
        ),
        const SizedBox(height: 10),
        // TIER 1B: Tiga Makronutrisi Utama (Karbohidrat, Protein, Lemak)
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final macroCards = <Widget>[
              _MacroNutrientCard(
                iconKind: ScanNutritionIconKind.carbohydrate,
                label: 'Karbohidrat',
                value: amount('carbohydrateG', 'g'),
                recorded: carbs != null,
                iconBg: AppColors.limeMist,
                iconStroke: AppColors.primaryGreen,
                iconFill: AppColors.freshLime,
                accentColor: const Color(0xFF9AC95B),
              ),
              _MacroNutrientCard(
                iconKind: ScanNutritionIconKind.protein,
                label: 'Protein',
                value: amount('proteinG', 'g'),
                recorded: protein != null,
                iconBg: AppColors.softMint,
                iconStroke: AppColors.actionGreen,
                iconFill: AppColors.lightMintCtaStart,
                accentColor: AppColors.freshMint,
              ),
              _MacroNutrientCard(
                iconKind: ScanNutritionIconKind.fat,
                label: 'Lemak',
                value: amount('fatG', 'g'),
                recorded: fat != null,
                iconBg: const Color(0xFFFEF5E4),
                iconStroke: const Color(0xFF9A5B13),
                iconFill: const Color(0xFFF6D58E),
                accentColor: const Color(0xFFD98A2B),
              ),
            ];

            if (constraints.maxWidth >= 304 && textScale <= 1.15) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: macroCards[0]),
                    const SizedBox(width: 8),
                    Expanded(child: macroCards[1]),
                    const SizedBox(width: 8),
                    Expanded(child: macroCards[2]),
                  ],
                ),
              );
            }

            final twoColumns = constraints.maxWidth >= 260 && textScale <= 1.45;
            final cardWidth = twoColumns ? (constraints.maxWidth - 10) / 2 : constraints.maxWidth;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                for (final card in macroCards) SizedBox(width: cardWidth, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        // TIER 1C: Pasangan Serat Pangan & Natrium (2 kolom seimbang tanpa kartu yatim)
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final fiberCard = _CompanionNutrientCard(
              iconKind: ScanNutritionIconKind.fiber,
              label: 'Serat pangan',
              value: amount('fibreG', 'g'),
              recorded: fiber != null,
              iconBg: AppColors.softMint,
              iconStroke: AppColors.actionGreen,
              iconFill: AppColors.flexDuoFill,
              levelCue: fiberCue,
            );
            final sodiumCard = _CompanionNutrientCard(
              iconKind: ScanNutritionIconKind.sodium,
              label: 'Natrium',
              value: amount('sodiumMg', 'mg'),
              recorded: sodium != null,
              iconBg: sodiumCue?.isWarning == true
                  ? const Color(0xFFFEF5E4)
                  : AppColors.mintControlFill,
              iconStroke: sodiumCue?.isWarning == true
                  ? AppColors.warning
                  : AppColors.botanicalDepth,
              iconFill: sodiumCue?.isWarning == true
                  ? const Color(0xFFFDE68A)
                  : AppColors.dividerSoft,
              levelCue: sodiumCue,
            );

            if (constraints.maxWidth >= 304 && textScale <= 1.25) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: fiberCard),
                    const SizedBox(width: 10),
                    Expanded(child: sodiumCard),
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                fiberCard,
                const SizedBox(height: 10),
                sodiumCard,
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        // TIER 2: Spotlight Ringkasan
        ScanResultInsight.summary(summary),
        const SizedBox(height: 12),
        // TIER 3: Saran Praktis
        ScanResultInsight.advice(
          entry == null ? dailyNutritionAdvice(dashboard, selected, DateTime.now()) : 'Gunakan catatan ini untuk memantau pola asupanmu. Pada makan berikutnya, padukan lauk berprotein, sayur, dan buah sesuai kebutuhanmu.',
        ),
        const SizedBox(height: 12),
        // TIER 4: Catatan Perhitungan (referensi tenang + peringatan alergen bila ada)
        ScanResultInsight.calculation(
          note,
          detail: allergens.isEmpty
              ? null
              : 'Bahan yang perlu dicek jika kamu memiliki alergi: ${allergens.join(', ')}.',
        ),
      ],
    );
  }

  static String _buildSummaryCopy({
    required String title,
    required bool isLabel,
    required bool isSavedEntry,
    required double? energy,
    required bool energyPartial,
    required double? protein,
    required bool proteinPartial,
    required NumberFormat format,
  }) {
    if (isLabel) {
      if (energy == null) {
        return '$title dicatat sesuai jumlah sajian yang kamu pilih. Cek kembali nilai gizi pada kemasan sebelum menyimpan.';
      }
      return '$title menyumbang sekitar ${format.format(energy)} kkal sesuai jumlah sajian yang kamu pilih.';
    }

    if (energy == null) {
      final lead = isSavedEntry
          ? 'Catatan ini menyimpan data untuk $title.'
          : 'Hidangan ini terdeteksi sebagai $title.';
      return '$lead Pilih porsi yang paling dekat dengan jumlah yang kamu makan agar estimasi lebih sesuai.';
    }

    if (energyPartial) {
      return 'Bagian yang terbaca dari $title menyumbang sekitar ${format.format(energy)} kkal.';
    }

    final proteinClause = protein != null && protein > 0 && !proteinPartial
        ? ' dengan ${format.format(protein)} g protein'
        : '';
    final subject = isSavedEntry ? 'Porsi $title ini' : 'Satu porsi $title ini';
    return '$subject diperkirakan menyumbang ${format.format(energy)} kkal$proteinClause.';
  }

  static _NutrientLevelCue? _levelCueForFiber(String? level) {
    return switch (level) {
      'high' => const _NutrientLevelCue(
        label: 'Serat tinggi',
        dotColor: AppColors.freshMint,
        textColor: AppColors.actionGreen,
      ),
      'adequate' => const _NutrientLevelCue(
        label: 'Serat cukup',
        dotColor: AppColors.freshMint,
        textColor: AppColors.actionGreen,
      ),
      'low' => const _NutrientLevelCue(
        label: 'Serat rendah',
        dotColor: AppColors.textMuted,
        textColor: AppColors.textMuted,
      ),
      _ => null,
    };
  }

  static _NutrientLevelCue? _levelCueForSodium(String? level) {
    return switch (level) {
      'high' => const _NutrientLevelCue(
        label: 'Natrium tinggi',
        dotColor: AppColors.warning,
        textColor: Color(0xFF92400E),
        isWarning: true,
      ),
      'moderate' => const _NutrientLevelCue(
        label: 'Natrium sedang',
        dotColor: AppColors.primaryGreen,
        textColor: AppColors.textMuted,
      ),
      'low' => const _NutrientLevelCue(
        label: 'Natrium rendah',
        dotColor: AppColors.freshMint,
        textColor: AppColors.actionGreen,
      ),
      _ => null,
    };
  }
}

final class _MacroShareData {
  const _MacroShareData({
    required this.carbPercent,
    required this.proteinPercent,
    required this.fatPercent,
  });

  factory _MacroShareData.fromGrams({
    required double carbs,
    required double protein,
    required double fat,
  }) {
    final total = carbs + protein + fat;
    final carbPct = ((carbs / total) * 100).round().clamp(0, 100);
    final proteinPct = ((protein / total) * 100).round().clamp(0, 100 - carbPct);
    final fatPct = (100 - carbPct - proteinPct).clamp(0, 100);
    return _MacroShareData(
      carbPercent: carbPct,
      proteinPercent: proteinPct,
      fatPercent: fatPct,
    );
  }

  final int carbPercent;
  final int proteinPercent;
  final int fatPercent;
}

final class _NutrientLevelCue {
  const _NutrientLevelCue({
    required this.label,
    required this.dotColor,
    required this.textColor,
    this.isWarning = false,
  });

  final String label;
  final Color dotColor;
  final Color textColor;
  final bool isWarning;
}

class _EnergyHeroCard extends StatelessWidget {
  const _EnergyHeroCard({
    required this.value,
    required this.recorded,
    required this.isPartial,
    this.range,
    this.macroShare,
  });

  final String value;
  final bool recorded;
  final bool isPartial;
  final String? range;
  final _MacroShareData? macroShare;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      key: const Key('scan_result_energy_hero'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: <double>[0.0, 0.55, 1.0],
              colors: <Color>[
                AppColors.botanicalHeroMid,
                AppColors.botanicalDepth,
                AppColors.primaryDark,
              ],
            ),
          ),
          child: Stack(
            children: <Widget>[
              const Positioned.fill(
                child: CustomPaint(painter: _HeroBotanicalContourPainter()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: ScanNutritionIcon(
                              kind: ScanNutritionIconKind.energy,
                              size: 20,
                              strokeColor: Colors.white,
                              fillColor: AppColors.freshLime.withValues(alpha: 0.52),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Energi total',
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFEBF8C6),
                            ),
                          ),
                        ),
                        if (isPartial)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                            ),
                            child: const Text(
                              'Sebagian tercatat',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      value,
                      style: textTheme.headlineMedium?.copyWith(
                        fontSize: recorded ? 33 : 23,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: recorded ? -0.9 : -0.3,
                        height: 1.1,
                        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                      ),
                    ),
                    if (range case final text?) ...<Widget>[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                        ),
                        child: Text(
                          text,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFEAF7F0),
                          ),
                        ),
                      ),
                    ],
                    if (macroShare case final share?) ...<Widget>[
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: SizedBox(
                          height: 6,
                          child: Row(
                            children: <Widget>[
                              if (share.carbPercent > 0)
                                Expanded(
                                  flex: share.carbPercent,
                                  child: const ColoredBox(color: AppColors.freshLime),
                                ),
                              if (share.proteinPercent > 0)
                                Expanded(
                                  flex: share.proteinPercent,
                                  child: const ColoredBox(color: AppColors.lightMintCtaStart),
                                ),
                              if (share.fatPercent > 0)
                                Expanded(
                                  flex: share.fatPercent,
                                  child: const ColoredBox(color: Color(0xFFF3C969)),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: <Widget>[
                          _HeroShareDot(
                            color: AppColors.freshLime,
                            text: 'Karbo ${share.carbPercent}%',
                          ),
                          _HeroShareDot(
                            color: AppColors.lightMintCtaStart,
                            text: 'Protein ${share.proteinPercent}%',
                          ),
                          _HeroShareDot(
                            color: const Color(0xFFF3C969),
                            text: 'Lemak ${share.fatPercent}%',
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroShareDot extends StatelessWidget {
  const _HeroShareDot({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFFE3F4EA),
          ),
        ),
      ],
    );
  }
}

final class _HeroBotanicalContourPainter extends CustomPainter {
  const _HeroBotanicalContourPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..color = AppColors.freshLime.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    canvas.drawCircle(Offset(size.width * 0.90, size.height * 0.72), 76, ringPaint);

    final fillPaint = Paint()
      ..color = AppColors.freshLime.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.94, size.height * 0.18), 46, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MacroNutrientCard extends StatelessWidget {
  const _MacroNutrientCard({
    required this.iconKind,
    required this.label,
    required this.value,
    required this.recorded,
    required this.iconBg,
    required this.iconStroke,
    required this.iconFill,
    required this.accentColor,
  });

  final ScanNutritionIconKind iconKind;
  final String label;
  final String value;
  final bool recorded;
  final Color iconBg;
  final Color iconStroke;
  final Color iconFill;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Center(
                  child: ScanNutritionIcon(
                    kind: iconKind,
                    size: 19,
                    strokeColor: iconStroke,
                    fillColor: iconFill,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 3),
              if (recorded)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textInk,
                      letterSpacing: -0.35,
                      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                )
              else
                Text(
                  value,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: 24,
            height: 3,
            decoration: BoxDecoration(
              color: recorded ? accentColor : AppColors.borderSubtle,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanionNutrientCard extends StatelessWidget {
  const _CompanionNutrientCard({
    required this.iconKind,
    required this.label,
    required this.value,
    required this.recorded,
    required this.iconBg,
    required this.iconStroke,
    required this.iconFill,
    this.levelCue,
  });

  final ScanNutritionIconKind iconKind;
  final String label;
  final String value;
  final bool recorded;
  final Color iconBg;
  final Color iconStroke;
  final Color iconFill;
  final _NutrientLevelCue? levelCue;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final warningBorder = levelCue?.isWarning == true;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: warningBorder ? AppColors.warning.withValues(alpha: 0.35) : AppColors.borderSubtle,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
              child: ScanNutritionIcon(
                kind: iconKind,
                size: 19,
                strokeColor: iconStroke,
                fillColor: iconFill,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: recorded
                      ? textTheme.titleMedium?.copyWith(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textInk,
                          letterSpacing: -0.3,
                          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                        )
                      : textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                ),
                if (levelCue case final cue?) ...<Widget>[
                  const SizedBox(height: 5),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: cue.dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          cue.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: cue.textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultActionFooter extends StatelessWidget {
  const _ResultActionFooter({
    required this.canSaveToJournal,
    required this.isSaving,
    required this.onAskAi,
    required this.onSaveToJournal,
  });

  final bool canSaveToJournal;
  final bool isSaving;
  final VoidCallback onAskAi;
  final VoidCallback onSaveToJournal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppGradients.forestCta,
            borderRadius: BorderRadius.circular(16),
          ),
          child: FilledButton.icon(
            onPressed: onAskAi,
            icon: SeporseeIcons.assistant(size: 19, strokeColor: Colors.white),
            label: const Text('Tanya AI tentang makanan ini'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              textStyle: textTheme.labelLarge?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (canSaveToJournal) ...<Widget>[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: isSaving ? null : onSaveToJournal,
            icon: isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.primaryGreen,
                    ),
                  )
                : const ScanNutritionIcon(
                    kind: ScanNutritionIconKind.journalAdd,
                    size: 19,
                    strokeColor: AppColors.primaryGreen,
                    fillColor: AppColors.flexDuoFill,
                  ),
            label: Text(isSaving ? 'Menyimpan...' : 'Tambahkan ke Jurnal'),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.primaryGreen,
              side: const BorderSide(color: AppColors.primaryGreen, width: 1.4),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              textStyle: textTheme.labelLarge?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PortionOptionTile extends StatelessWidget {
  const _PortionOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.softMint : AppColors.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.borderSubtle,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.textInk,
                ),
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: selected ? AppColors.primaryGreen : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
