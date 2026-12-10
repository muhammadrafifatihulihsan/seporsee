import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';

/// Layar hasil estimasi gizi makanan (Desain 14: `14-scan-hasil-estimasi`).
///
/// Menampilkan nama makanan, porsi yang dapat diubah lewat tombol `Edit porsi`,
/// ringkasan energi & makro dengan grafik radial dan matriks titik, kartu
/// serat pangan & natrium, catatan perhitungan TKPI, serta tombol aksi.
class ScanEstimationResultScreen extends StatefulWidget {
  /// Membuat [ScanEstimationResultScreen].
  const ScanEstimationResultScreen({super.key});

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

  MealScanSnapshot? _readLiveMealScan() {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      if (container.read(authSessionProvider) == null) return null;
      return container.read(scanWorkflowProvider).activeMealScan;
    } catch (_) {
      return null;
    }
  }

  int _roundNum(String? raw, int fallback) =>
      raw == null ? fallback : (double.tryParse(raw)?.round() ?? fallback);

  double _parseDouble(String? raw, double fallback) =>
      raw == null ? fallback : (double.tryParse(raw) ?? fallback);

  int get _calories {
    final live = _readLiveMealScan()?.result?.consumed['energyKcal'];
    return _roundNum(live, (540 * _portion.multiplier).round());
  }

  int get _minCalories {
    final live = _readLiveMealScan()?.result?.energyRangeMin;
    return _roundNum(live, (490 * _portion.multiplier).round());
  }

  int get _maxCalories {
    final live = _readLiveMealScan()?.result?.energyRangeMax;
    return _roundNum(live, (595 * _portion.multiplier).round());
  }

  int get _carbs {
    final live = _readLiveMealScan()?.result?.consumed['carbohydrateG'];
    return _roundNum(live, (52 * _portion.multiplier).round());
  }

  int get _fat {
    final live = _readLiveMealScan()?.result?.consumed['fatG'];
    return _roundNum(live, (22 * _portion.multiplier).round());
  }

  int get _protein {
    final live = _readLiveMealScan()?.result?.consumed['proteinG'];
    return _roundNum(live, (28 * _portion.multiplier).round());
  }

  double get _fiber {
    final live = _readLiveMealScan()?.result?.consumed['fibreG'];
    return _parseDouble(live, 4.2 * _portion.multiplier);
  }

  int get _sodium {
    final live = _readLiveMealScan()?.result?.consumed['sodiumMg'];
    return _roundNum(live, (410 * _portion.multiplier).round());
  }

  Future<void> _handleAskAi() async {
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

  String _formatDecimal(double value) {
    return value.toStringAsFixed(1).replaceAll('.', ',');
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

  String _fiberLabel(String? level) => switch (level) {
    'low' => 'Rendah',
    'adequate' => 'Cukup',
    'high' => 'Tinggi',
    _ => 'Cukup',
  };

  String _sodiumLabel(String? level) => switch (level) {
    'low' => 'Rendah',
    'moderate' => 'Moderat',
    'high' => 'Tinggi',
    _ => 'Moderat',
  };

  @override
  Widget build(BuildContext context) {
    var hasProviderScope = false;
    try {
      ProviderScope.containerOf(context, listen: false);
      hasProviderScope = true;
    } catch (_) {
      hasProviderScope = false;
    }
    if (hasProviderScope) {
      return Consumer(
        builder: (context, ref, _) {
          final live = ref.watch(authSessionProvider) != null
              ? ref.watch(scanWorkflowProvider).activeMealScan
              : null;
          return _buildScaffold(context, live: live);
        },
      );
    }
    return _buildScaffold(context);
  }

  Widget _buildScaffold(BuildContext context, {MealScanSnapshot? live}) {
    final liveResult = live?.result;
    final displayTitle = live?.title ?? 'Nasi Ayam Goreng & Tumis';
    final displaySubtitle = liveResult?.portionSummary.isNotEmpty == true
        ? liveResult!.portionSummary
        : live?.portionSummary.isNotEmpty == true
        ? live!.portionSummary
        : '${_portion.label} · $_cookingMethod';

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
          'Hasil estimasi',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: 20,
            color: AppColors.textInk,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: <Widget>[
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
                  _EnergyMacroCard(
                    calories: _calories,
                    minCalories: _minCalories,
                    maxCalories: _maxCalories,
                    carbs: _carbs,
                    fat: _fat,
                    protein: _protein,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _MicroMetricCard(
                          label: 'Serat pangan',
                          value: '~${_formatDecimal(_fiber)}',
                          unit: 'g',
                          statusText: _fiberLabel(liveResult?.fiberLevel),
                          accentColor: AppColors.freshMint,
                          fillRatio: liveResult?.fiberLevel == 'high'
                              ? 0.85
                              : liveResult?.fiberLevel == 'low'
                              ? 0.25
                              : 0.62,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MicroMetricCard(
                          label: 'Natrium',
                          value: '~$_sodium',
                          unit: 'mg',
                          statusText: _sodiumLabel(liveResult?.sodiumLevel),
                          accentColor: const Color(0xFF2874A6),
                          fillRatio: liveResult?.sodiumLevel == 'high'
                              ? 0.85
                              : liveResult?.sodiumLevel == 'low'
                              ? 0.22
                              : 0.45,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _CalculationNoteCard(result: liveResult),
                  const SizedBox(height: 16),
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

class _EnergyMacroCard extends StatelessWidget {
  const _EnergyMacroCard({
    required this.calories,
    required this.minCalories,
    required this.maxCalories,
    required this.carbs,
    required this.fat,
    required this.protein,
  });

  final int calories;
  final int minCalories;
  final int maxCalories;
  final int carbs;
  final int fat;
  final int protein;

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
              Text(
                '$minCalories–$maxCalories kkal',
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
                        painter: _RadialTickGaugePainter(progress: 0.78),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                '~$calories',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textInk,
                                ),
                              ),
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
                      'Perkiraan rentang\nVariasi olah sedang',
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
                  children: <Widget>[
                    _MacroDotColumn(
                      label: 'Karbo',
                      valueText: '~$carbs g',
                      color: const Color(0xFFD97706),
                      filledDots: 15,
                    ),
                    _MacroDotColumn(
                      label: 'Lemak',
                      valueText: '~$fat g',
                      color: const Color(0xFFDB2777),
                      filledDots: 10,
                    ),
                    _MacroDotColumn(
                      label: 'Protein',
                      valueText: '~$protein g',
                      color: AppColors.freshMint,
                      filledDots: 17,
                    ),
                  ],
                ),
              ),
            ],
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
  });

  final String label;
  final String valueText;
  final Color color;
  final int filledDots;

  @override
  Widget build(BuildContext context) {
    const totalDots = 25;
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
            Text(
              valueText,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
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
          label,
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
  });

  final String label;
  final String value;
  final String unit;
  final String statusText;
  final Color accentColor;
  final double fillRatio;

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
                    Text(
                      statusText,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
                heightFactor: fillRatio,
                child: Container(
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
  const _CalculationNoteCard({this.result});

  final MealScanResult? result;

  @override
  Widget build(BuildContext context) {
    final notesText = result != null && result!.calculationNotes.isNotEmpty
        ? result!.calculationNotes.join(' ')
        : 'Minyak goreng & bumbu memengaruhi estimasi lemak.';
    final sourceText = result != null && result!.sourceTitles.isNotEmpty
        ? 'Sumber: ${result!.sourceTitles.join(', ')} · Bukan uji lab'
        : result != null && result!.source.isNotEmpty
        ? 'Sumber: ${result!.source} · Bukan uji lab'
        : 'Sumber: TKPI Kemenkes RI · Bukan uji lab';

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
          Text(
            notesText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
          ),
          if (result != null && result!.allergens.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Alergen terdeteksi: ${result!.allergens.join(', ')}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF8A5A00),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            sourceText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.actionGreen,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
