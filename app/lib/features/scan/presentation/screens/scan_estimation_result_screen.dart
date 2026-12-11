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
import '../../../history/domain/entities/journal_entry.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';

/// Layar hasil estimasi gizi makanan (Desain 14: `14-scan-hasil-estimasi`).
///
/// Menampilkan nama makanan, porsi yang dapat diubah lewat tombol `Edit porsi`,
/// ringkasan energi & makro, nilai
/// serat pangan & natrium, catatan perhitungan TKPI, serta tombol aksi.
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
      variationLabel: '',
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
  const _NutritionSummary({this.result, this.entry, this.componentCount});

  final MealScanResult? result;
  final JournalEntry? entry;
  final int? componentCount;

  static const measures = [
    ('carbohydrateG', 'Karbohidrat', 'g'),
    ('fatG', 'Lemak', 'g'),
    ('proteinG', 'Protein', 'g'),
    ('fibreG', 'Serat pangan', 'g'),
    ('sodiumMg', 'Natrium', 'mg'),
  ];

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

    String show(String key, String unit) {
      final amount = value(key);
      if (amount == null) return 'Belum tersedia';
      return '${format.format(amount)} $unit${missing.contains(key) ? ' (sebagian)' : ''}';
    }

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
        !missing.contains('energyKcal') &&
        (result?.completeness == 'complete' || (result?.calculationVersion ?? 0) >= 2);
    final consumedGrams = result?.totalGrams ?? 0;
    final source = result?.sourceTitles.isNotEmpty == true
        ? result!.sourceTitles.join(', ')
        : result?.source ?? entry?.sourceAttribution;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: AppColors.surface,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Energi & makro'),
                const SizedBox(height: 6),
                Text(
                  show('energyKcal', 'kkal'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (hasRange)
                  Text(
                    'Rentang perkiraan energi: ${format.format(low)} sampai ${format.format(high)} kkal',
                  ),
                const Divider(height: 24),
                for (final (key, label, unit) in measures)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(child: Text(label)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(show(key, unit), textAlign: TextAlign.end)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: AppColors.surface,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Catatan perhitungan', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (consumedGrams > 0)
                  Text(
                    'Porsi yang kamu pilih sekitar ${format.format(consumedGrams)} g. Perhitungan gizi mengikuti berat bagian yang bisa dimakan.',
                  ),
                if (componentCount case final count? when count > 0)
                  Text('Nilai gizi dijumlahkan dari $count komponen yang kamu konfirmasi.'),
                if (entry?.scanKind == 'label')
                  const Text('Angka gizi mengikuti jumlah sajian yang kamu catat.'),
                if (hasRange)
                  const Text(
                    'Rentang energi menggambarkan variasi cara olah. Minyak atau bumbu bisa mengubah hasil.',
                  ),
                if (result?.completeness == 'partial')
                  const Text(
                    'Sebagian data gizi belum tersedia. Angka yang ada bisa bertambah jika komponen dilengkapi.',
                  ),
                for (final note in result?.calculationNotes ?? const <String>[]) Text(note),
                if (source != null && source.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Sumber: $source'),
                ],
                if (result?.allergens.isNotEmpty == true)
                  Text('Alergen pada data komponen: ${result!.allergens.join(', ')}'),
                if (entry?.mediaState == JournalMediaState.expired ||
                    entry?.mediaState == JournalMediaState.deleted)
                  const Text('Foto di server sudah tidak tersedia. Data gizi tetap bisa dibaca.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
