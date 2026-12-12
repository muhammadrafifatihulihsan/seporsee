import 'dart:async';
import 'dart:math' as math;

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
import '../../../history/domain/entities/journal_entry.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';
import '../widgets/scan_result_insight.dart';

/// Layar hasil estimasi gizi makanan (Desain 14: `14-scan-hasil-estimasi`).
///
/// Menampilkan nama makanan, porsi yang dapat diubah lewat tombol `Edit porsi`,
/// ringkasan energi dan makro, kartu serat dan natrium, serta catatan perhitungan.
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

    final mealType = await showDialog<JournalMealType>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Pilih waktu makan'),
        children: <Widget>[
          for (final type in JournalMealType.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(type),
              child: Text(type.label),
            ),
        ],
      ),
    );
    if (mealType == null || !mounted) return;

    setState(() => _isSaving = true);
    final container = ProviderScope.containerOf(context, listen: false);
    final result = await container
        .read(scanWorkflowProvider.notifier)
        .saveActiveMealToJournal(mealType: mealType);
    if (!mounted) return;
    setState(() => _isSaving = false);

    switch (result) {
      case Success<JournalEntry>(:final value):
        _showFeedback('${value.title} ditambahkan ke Jurnal (${mealType.label}).');
      case Failure<JournalEntry>(:final exception):
        _showFeedback(exception.message);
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Edit porsi & cara olah',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              ..._PortionSize.values.map(
                (size) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(size.label),
                  trailing: Icon(
                    !useCustomGrams && tempPortion == size
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: !useCustomGrams && tempPortion == size
                        ? AppColors.primaryGreen
                        : AppColors.textMuted,
                  ),
                  onTap: () => setSheetState(() {
                    useCustomGrams = false;
                    tempPortion = size;
                  }),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Berat kustom (Gram)'),
                trailing: Icon(
                  useCustomGrams ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: useCustomGrams ? AppColors.primaryGreen : AppColors.textMuted,
                ),
                onTap: () => setSheetState(() => useCustomGrams = true),
              ),
              if (useCustomGrams) ...<Widget>[
                TextField(
                  controller: gramsController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Berat porsi (gram)',
                    suffixText: 'g',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: <String>['Digoreng', 'Dipanggang', 'Direbus', 'Ditumis']
                    .map(
                      (method) => ChoiceChip(
                        label: Text(method),
                        selected: tempMethod == method,
                        selectedColor: AppColors.softMint,
                        onSelected: (_) => setSheetState(() => tempMethod = method),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Terapkan porsi'),
              ),
            ],
          ),
        ),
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
          todayEntryCount: signedIn && entry == null && ref.read(homeDashboardProvider.exists)
              ? _todayEntryCount(ref)
              : null,
        );
      },
    );
  }

  int? _todayEntryCount(WidgetRef ref) {
    final summary = ref.watch(homeDashboardProvider).asData?.value.summary;
    final todayInJakarta = DateTime.now().toUtc().add(const Duration(hours: 7));
    return summary?.date == DateFormat('yyyy-MM-dd').format(todayInJakarta)
        ? summary?.entryCount
        : null;
  }

  Widget _buildScaffold(
    BuildContext context, {
    MealScanSnapshot? live,
    bool preview = false,
    bool isLoading = false,
    VoidCallback? onRetry,
    int? todayEntryCount,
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
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: 20,
            color: AppColors.textInk,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: <Widget>[
          if (entry == null && (preview || live != null))
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: OutlinedButton(
                onPressed: _openEditPortionSheet,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.mintControlFill,
                  foregroundColor: AppColors.textInk,
                  side: const BorderSide(color: AppColors.borderStrong),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 38),
                ),
                child: const Text(
                  'Edit porsi',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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
            4,
            16,
            SeporseeBottomNavBar.scrollBottomPadding(context),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    displayTitle,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 22,
                      color: AppColors.textInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displaySubtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (isLoading) const LinearProgressIndicator(),
                  if (onRetry != null)
                    TextButton(
                      onPressed: onRetry,
                      child: const Text('Muat ulang rincian revisi'),
                    ),
                  _NutritionSummary(
                    result: result,
                    entry: entry,
                    componentCount: live?.components.length,
                    todayEntryCount: todayEntryCount,
                  ),
                  const SizedBox(height: 16),
                  if (entry != null || live != null || preview)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppGradients.forestCta,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: FilledButton(
                        onPressed: () => unawaited(_handleAskAi()),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(52),
                          shape: const StadiumBorder(),
                          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Tanya AI tentang makanan ini'),
                      ),
                    ),
                  if (entry == null && (live != null || preview)) ...[
                    const SizedBox(height: 10),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppGradients.softLimeMintCard,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: AppColors.freshMint, width: 1.3),
                      ),
                      child: OutlinedButton.icon(
                        onPressed: _isSaving ? null : () => unawaited(_handleSaveToJournal()),
                        icon: const Icon(Icons.add, size: 20),
                        label: Text(_isSaving ? 'Menyimpan...' : 'Tambahkan ke Jurnal'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: AppColors.textInk,
                          side: BorderSide.none,
                          minimumSize: const Size.fromHeight(52),
                          shape: const StadiumBorder(),
                          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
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

class _NutritionSummary extends StatelessWidget {
  const _NutritionSummary({this.result, this.entry, this.componentCount, this.todayEntryCount});

  final MealScanResult? result;
  final JournalEntry? entry;
  final int? componentCount;
  final int? todayEntryCount;

  @override
  Widget build(BuildContext context) {
    final values = result?.consumed ?? entry?.consumedNutrients ?? const <String, String>{};
    final format = NumberFormat.decimalPatternDigits(locale: 'id_ID', decimalDigits: 1)
      ..minimumFractionDigits = 0;
    final missing = result?.missingNutrients ?? const <String>[];
    double? value(String key) {
      final parsed = double.tryParse(values[key] ?? '');
      return parsed != null && parsed.isFinite && parsed >= 0 ? parsed : null;
    }

    bool isPartial(String key) =>
        missing.contains(key) ||
        (result?.completeness == 'partial' && (result?.calculationVersion ?? 0) < 2);

    String amount(double? number) =>
        number == null ? '-' : '${entry?.scanKind == 'label' ? '' : '~'}${format.format(number)}';

    final energy = value('energyKcal');
    final low = double.tryParse(result?.energyRangeMin ?? '');
    final high = double.tryParse(result?.energyRangeMax ?? '');
    final hasRange =
        energy != null &&
        low != null &&
        high != null &&
        low.isFinite &&
        high.isFinite &&
        low >= 0 &&
        low <= energy.round() &&
        energy.round() <= high &&
        high > low &&
        !isPartial('energyKcal');

    final macros = [
      ('carbohydrateG', 'Karbo', const Color(0xFFD97706)),
      ('fatG', 'Lemak', const Color(0xFFDB2777)),
      ('proteinG', 'Protein', AppColors.freshMint),
    ];
    final macroValues = [for (final (key, _, _) in macros) value(key)];
    final hasCompleteRevision = result != null || entry?.scanKind == 'label';
    final showMacroShare =
        hasCompleteRevision &&
        macroValues.every((item) => item != null) &&
        macros.every((item) => !isPartial(item.$1));
    final macroTotal = macroValues.whereType<double>().fold(0.0, (sum, item) => sum + item);

    final fibre = value('fibreG');
    final sodium = value('sodiumMg');
    final fibreFill = fibre == null || !hasCompleteRevision || isPartial('fibreG')
        ? null
        : (fibre / 6).clamp(0.0, 1.0);
    final sodiumFill = sodium == null || !hasCompleteRevision || isPartial('sodiumMg')
        ? null
        : (sodium / 600).clamp(0.0, 1.0);

    String status(String key, double? number, double? fill, double scaleEnd) {
      if (number == null) return 'Belum tersedia';
      if (isPartial(key)) return 'Data sebagian';
      if (fill == null) return 'Skala belum tersedia';
      return number > scaleEnd ? 'Melebihi skala' : 'Per porsi';
    }

    final consumedGrams = result?.totalGrams ?? 0;
    final source = result?.sourceTitles.isNotEmpty == true
        ? result!.sourceTitles.join(', ')
        : result?.source ?? entry?.sourceAttribution;
    final notes = [
      if (consumedGrams > 0)
        'Porsi yang kamu pilih sekitar ${format.format(consumedGrams)} g. Perhitungan gizi mengikuti berat bagian yang bisa dimakan.',
      if (componentCount case final count? when count > 0)
        'Nilai gizi dijumlahkan dari $count komponen hidangan.',
      if (entry?.scanKind == 'label') 'Angka gizi mengikuti jumlah sajian yang kamu catat.',
      if (result?.completeness == 'partial') 'Sebagian data gizi belum tersedia. Angka yang ada bisa bertambah jika komponen dilengkapi.',
      ...?result?.calculationNotes,
      if (entry?.mediaState == JournalMediaState.expired ||
          entry?.mediaState == JournalMediaState.deleted)
        'Foto di server sudah tidak tersedia. Data gizi tetap bisa dibaca.',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EnergyMacroCard(
          calories: amount(energy),
          range: hasRange ? '${format.format(low)}\u2013${format.format(high)} kkal' : null,
          progress: hasRange ? ((energy - low) / (high - low)).clamp(0.0, 1.0) : 0.0,
          hint: hasRange
              ? 'Posisi energi dalam rentang'
              : energy == null
              ? 'Energi belum tersedia'
              : isPartial('energyKcal')
              ? 'Energi sebagian'
              : 'Rentang belum tersedia',
          showMacroShare: showMacroShare && macroTotal > 0,
          macros: [
            for (var index = 0; index < macros.length; index++)
              _MacroDotColumn(
                label: macros[index].$2,
                valueText: macroValues[index] == null ? '-' : '${amount(macroValues[index])} g',
                color: macros[index].$3,
                share: showMacroShare && macroTotal > 0
                    ? (100 * macroValues[index]! / macroTotal).round()
                    : null,
                filledDots: showMacroShare && macroTotal > 0
                    ? (_MacroDotColumn.totalDots * macroValues[index]! / macroTotal).round()
                    : 0,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MicroMetricCard(
                label: 'Serat pangan',
                value: amount(fibre),
                unit: fibre == null ? '' : 'g',
                statusText: status('fibreG', fibre, fibreFill, 6),
                scaleText: '0–6 g',
                accentColor: AppColors.freshMint,
                fillRatio: fibreFill,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MicroMetricCard(
                label: 'Natrium',
                value: amount(sodium),
                unit: sodium == null ? '' : 'mg',
                statusText: status('sodiumMg', sodium, sodiumFill, 600),
                scaleText: '0–600 mg',
                accentColor: const Color(0xFF2874A6),
                fillRatio: sodiumFill,
              ),
            ),
          ],
        ),
        if (fibreFill != null || sodiumFill != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4, right: 4),
            child: Text(
              'Batang penuh di ujung skala. Angka di atas menunjukkan jumlah dalam porsi ini.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ),
        const SizedBox(height: 12),
        _CalculationNoteCard(
          notes: notes,
          source: source,
          allergens: result?.allergens ?? const [],
        ),
        if (entry == null && result != null) ...[
          const SizedBox(height: 12),
          ScanResultInsight(
            summary: energy == null
                ? 'Porsinya sudah dipilih. Lengkapi bagian hidangan yang belum dikenali supaya estimasinya makin jelas.'
                : isPartial('energyKcal')
                ? 'Dari bagian yang dikenali, energinya sekitar ${format.format(energy)} kkal. Bagian yang belum dikenali masih bisa menambah hasil ini.'
                : 'Porsi ini diperkirakan sekitar ${format.format(energy)} kkal. Kalau jumlah yang kamu makan berbeda, kamu bisa edit porsinya.',
            suggestion: (todayEntryCount ?? 0) > 0
                ? 'Kamu sudah punya $todayEntryCount catatan hari ini. Kalau belum sempat makan sayur, coba tambahkan sayur favoritmu di makan berikutnya.'
                : 'Kalau belum sempat makan sayur hari ini, kamu bisa mulai dari satu lauk sayur yang kamu suka.',
          ),
        ],
      ],
    );
  }
}

class _EnergyMacroCard extends StatelessWidget {
  const _EnergyMacroCard({
    required this.calories,
    required this.range,
    required this.progress,
    required this.hint,
    required this.macros,
    required this.showMacroShare,
  });

  final String calories;
  final String? range;
  final double progress;
  final String hint;
  final List<_MacroDotColumn> macros;
  final bool showMacroShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Energi & makro',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (range != null)
                Text(
                  range!,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.actionGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 112,
                child: Column(
                  children: <Widget>[
                    SizedBox(
                      width: 104,
                      height: 104,
                      child: CustomPaint(
                        painter: _RadialTickGaugePainter(progress: progress),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                calories,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textInk,
                                ),
                              ),
                              if (calories != '-')
                                Text(
                                  'kkal',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.textMuted),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      hint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final macro in macros) Flexible(child: macro),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            showMacroShare
                ? 'Titik berwarna menunjukkan bagian dari total gram karbo, lemak, dan protein.'
                : 'Proporsi titik muncul setelah ketiga nilai makro tersedia.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _MacroDotColumn extends StatelessWidget {
  const _MacroDotColumn({
    required this.label,
    required this.valueText,
    required this.color,
    required this.filledDots,
    this.share,
  });

  final String label;
  final String valueText;
  final Color color;
  final int filledDots;
  final int? share;
  static const totalDots = 25;

  @override
  Widget build(BuildContext context) {
    final emptyThreshold = totalDots - filledDots;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                valueText,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 58,
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalDots,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemBuilder: (_, index) {
              final isFilled = index >= emptyThreshold;
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: isFilled ? color : color.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Text(
          share == null ? label : '$label\n$share%',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _RadialTickGaugePainter extends CustomPainter {
  _RadialTickGaugePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 2;
    final innerRadius = outerRadius - 9;
    const tickCount = 28;
    const startAngle = math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    final activeTicks = (tickCount * progress).round();

    for (var i = 0; i < tickCount; i++) {
      final angle = startAngle + (sweepAngle / (tickCount - 1)) * i;
      final p1 = Offset(
        center.dx + math.cos(angle) * innerRadius,
        center.dy + math.sin(angle) * innerRadius,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outerRadius,
        center.dy + math.sin(angle) * outerRadius,
      );

      final paint = Paint()
        ..color = i < activeTicks ? AppColors.freshMint : AppColors.borderSubtle
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadialTickGaugePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _MicroMetricCard extends StatelessWidget {
  const _MicroMetricCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.statusText,
    required this.accentColor,
    required this.fillRatio,
    required this.scaleText,
  });

  final String label;
  final String value;
  final String unit;
  final String statusText;
  final Color accentColor;
  final double? fillRatio;
  final String scaleText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    text: value,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textInk,
                    ),
                    children: <TextSpan>[
                      if (unit.isNotEmpty)
                        TextSpan(
                          text: ' $unit',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        statusText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (fillRatio != null)
                  Text(
                    'Skala $scaleText',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 16,
            height: 76,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppColors.borderSubtle.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: fillRatio ?? 0,
                child: (fillRatio ?? 0) == 0
                    ? null
                    : Container(
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Center(
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalculationNoteCard extends StatelessWidget {
  const _CalculationNoteCard({required this.notes, required this.source, required this.allergens});

  final List<String> notes;
  final String? source;
  final List<String> allergens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.limeMist,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Catatan perhitungan',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textInk,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          if (notes.isNotEmpty)
            Text(
              notes.join(' '),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          if (allergens.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Alergen pada data komponen: ${allergens.join(', ')}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF8A5A00),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (source != null && source!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Sumber: $source',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.actionGreen,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
