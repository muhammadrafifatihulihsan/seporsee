import 'dart:async';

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
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';

/// Layar hasil pindai label gizi kemasan (Desain 15: `15-scan-label-gizi`).
///
/// Menampilkan ringkasan produk terdeteksi, informasi nilai gizi per sajian
/// yang dapat dikoreksi per baris maupun sekaligus, estimasi konsumsi satu
/// kemasan penuh, serta tombol konfirmasi ke Asisten AI atau Jurnal.
class ScanNutritionLabelScreen extends StatefulWidget {
  /// Membuat [ScanNutritionLabelScreen].
  const ScanNutritionLabelScreen({super.key});

  @override
  State<ScanNutritionLabelScreen> createState() => _ScanNutritionLabelScreenState();
}

class _ScanNutritionLabelScreenState extends State<ScanNutritionLabelScreen> {
  String _productName = 'Biskuit Gandum Oat';
  double _servingAmountGrams = 30;
  double _servingsPerPack = 4;
  double _consumedServings = 1;

  double _energyKcal = 140;
  double _sugarGrams = 6;
  double _fatGrams = 5;
  double _sodiumMg = 110;
  double _proteinGrams = 3;
  double _fiberGrams = 2.5;
  double? _carbohydrateGrams;
  double? _saturatedFatGrams;
  double? _saltGrams;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      final ocr = container?.read(scanWorkflowProvider).prefilledLabelFromOcr;
      if (ocr == null || !ocr.hasReliableEvidence) return;
      setState(() {
        if (ocr.servingAmountGrams != null && ocr.servingAmountGrams! > 0) {
          _servingAmountGrams = ocr.servingAmountGrams!;
        }
        if (ocr.servingsPerPack != null && ocr.servingsPerPack! > 0) {
          _servingsPerPack = ocr.servingsPerPack!;
        }
        if (ocr.energyKcal != null) _energyKcal = ocr.energyKcal!;
        if (ocr.sugarGrams != null) _sugarGrams = ocr.sugarGrams!;
        if (ocr.fatGrams != null) _fatGrams = ocr.fatGrams!;
        if (ocr.sodiumMg != null) _sodiumMg = ocr.sodiumMg!;
        if (ocr.proteinGrams != null) _proteinGrams = ocr.proteinGrams!;
        if (ocr.fiberGrams != null) _fiberGrams = ocr.fiberGrams!;
        if (ocr.carbohydrateGrams != null) _carbohydrateGrams = ocr.carbohydrateGrams!;
        if (ocr.saturatedFatGrams != null) _saturatedFatGrams = ocr.saturatedFatGrams!;
        if (ocr.saltGrams != null) _saltGrams = ocr.saltGrams!;
      });
    });
  }

  LabelScanInput _buildLabelInput() {
    return LabelScanInput(
      productName: _productName.trim().isEmpty ? 'Produk Kemasan' : _productName.trim(),
      basis: 'serving',
      servingAmount: LabelScanInput.formatDecimal(_servingAmountGrams),
      servingUnit: 'g',
      packageServings: LabelScanInput.formatDecimal(_servingsPerPack),
      consumedServings: LabelScanInput.formatDecimal(_consumedServings),
      nutrients: <String, String>{
        'energyKcal': LabelScanInput.formatDecimal(_energyKcal),
        'sugarG': LabelScanInput.formatDecimal(_sugarGrams),
        'fatG': LabelScanInput.formatDecimal(_fatGrams),
        'sodiumMg': LabelScanInput.formatDecimal(_sodiumMg),
        'proteinG': LabelScanInput.formatDecimal(_proteinGrams),
        'fibreG': LabelScanInput.formatDecimal(_fiberGrams),
        if (_carbohydrateGrams != null)
          'carbohydrateG': LabelScanInput.formatDecimal(_carbohydrateGrams!),
        if (_saturatedFatGrams != null)
          'saturatedFatG': LabelScanInput.formatDecimal(_saturatedFatGrams!),
        if (_saltGrams != null) 'saltG': LabelScanInput.formatDecimal(_saltGrams!),
      },
    );
  }

  Future<void> _confirmAndAskAi() async {
    if (_isSubmitting) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }

    if (container == null || container.read(authSessionProvider) == null) {
      _showFeedback('Label gizi dikonfirmasi. Mengirim ke Asisten AI...');
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await container
        .read(scanWorkflowProvider.notifier)
        .submitAndConfirmLabel(_buildLabelInput());
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case Success<LabelScanSnapshot>(:final value):
        context.go(
          Uri(
            path: AppRoutes.assistant,
            queryParameters: <String, String>{
              'scanId': value.scanId,
              'scanRevision': value.revision.toString(),
              'title': value.productName,
            },
          ).toString(),
        );
      case Failure<LabelScanSnapshot>(:final exception):
        _showFeedback(exception.message);
    }
  }

  Future<void> _saveLabelToJournal() async {
    if (_isSubmitting) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }

    if (container == null || container.read(authSessionProvider) == null) {
      _showFeedback('$_productName ditambahkan ke Jurnal');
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

    setState(() => _isSubmitting = true);
    final result = await container
        .read(scanWorkflowProvider.notifier)
        .saveActiveLabelToJournal(
          label: _buildLabelInput(),
          mealType: mealType,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case Success<JournalEntry>(:final value):
        _showFeedback('${value.title} ditambahkan ke Jurnal (${mealType.label}).');
      case Failure<JournalEntry>(:final exception):
        _showFeedback(exception.message);
    }
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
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

  Future<void> _editSingleValue({
    required String title,
    required String unit,
    required double currentValue,
    required ValueChanged<double> onSaved,
  }) async {
    final controller = TextEditingController(
      text: _formatNumber(currentValue).replaceAll(',', '.'),
    );

    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Koreksi $title',
          style: Theme.of(dialogContext).textTheme.titleMedium,
        ),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            suffixText: unit,
            hintText: 'Masukkan angka',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(
                controller.text.trim().replaceAll(',', '.'),
              );
              if (parsed != null && parsed >= 0) {
                Navigator.of(dialogContext).pop(parsed);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    Future<void>.delayed(const Duration(milliseconds: 350), controller.dispose);
    if (result != null) {
      setState(() => onSaved(result));
      _showFeedback('$title diperbarui');
    }
  }

  Future<void> _editProteinFiber() async {
    final proteinController = TextEditingController(
      text: _formatNumber(_proteinGrams).replaceAll(',', '.'),
    );
    final fiberController = TextEditingController(
      text: _formatNumber(_fiberGrams).replaceAll(',', '.'),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Koreksi Protein / Serat',
          style: Theme.of(dialogContext).textTheme.titleMedium,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: proteinController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Protein',
                suffixText: 'g',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: fiberController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Serat',
                suffixText: 'g',
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final p = double.tryParse(
        proteinController.text.trim().replaceAll(',', '.'),
      );
      final f = double.tryParse(
        fiberController.text.trim().replaceAll(',', '.'),
      );
      setState(() {
        if (p != null && p >= 0) _proteinGrams = p;
        if (f != null && f >= 0) _fiberGrams = f;
      });
      _showFeedback('Protein / Serat diperbarui');
    }

    Future<void>.delayed(const Duration(milliseconds: 350), () {
      proteinController.dispose();
      fiberController.dispose();
    });
  }

  Future<void> _editAllValues() async {
    final productCtrl = TextEditingController(text: _productName);
    final servingAmountCtrl = TextEditingController(
      text: _formatNumber(_servingAmountGrams).replaceAll(',', '.'),
    );
    final servingsPackCtrl = TextEditingController(
      text: _formatNumber(_servingsPerPack).replaceAll(',', '.'),
    );
    final consumedServingsCtrl = TextEditingController(
      text: _formatNumber(_consumedServings).replaceAll(',', '.'),
    );
    final energyCtrl = TextEditingController(
      text: _formatNumber(_energyKcal).replaceAll(',', '.'),
    );
    final sugarCtrl = TextEditingController(
      text: _formatNumber(_sugarGrams).replaceAll(',', '.'),
    );
    final fatCtrl = TextEditingController(
      text: _formatNumber(_fatGrams).replaceAll(',', '.'),
    );
    final sodiumCtrl = TextEditingController(
      text: _formatNumber(_sodiumMg).replaceAll(',', '.'),
    );
    final proteinCtrl = TextEditingController(
      text: _formatNumber(_proteinGrams).replaceAll(',', '.'),
    );
    final fiberCtrl = TextEditingController(
      text: _formatNumber(_fiberGrams).replaceAll(',', '.'),
    );
    final carbCtrl = TextEditingController(
      text: _carbohydrateGrams == null
          ? ''
          : _formatNumber(_carbohydrateGrams!).replaceAll(',', '.'),
    );
    final satFatCtrl = TextEditingController(
      text: _saturatedFatGrams == null
          ? ''
          : _formatNumber(_saturatedFatGrams!).replaceAll(',', '.'),
    );
    final saltCtrl = TextEditingController(
      text: _saltGrams == null ? '' : _formatNumber(_saltGrams!).replaceAll(',', '.'),
    );

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Edit semua nilai gizi',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextField(
                        controller: productCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama produk',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: servingAmountCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Takaran saji',
                                suffixText: 'g',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: servingsPackCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Sajian / kemasan',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: consumedServingsCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Dikonsumsi',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: energyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Energi per sajian',
                          suffixText: 'kkal',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: sugarCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Gula',
                          suffixText: 'g',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: fatCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Lemak total',
                          suffixText: 'g',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: sodiumCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Natrium',
                          suffixText: 'mg',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: proteinCtrl,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Protein',
                                suffixText: 'g',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: fiberCtrl,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Serat',
                                suffixText: 'g',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: carbCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Karbo (opsional)',
                                suffixText: 'g',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: satFatCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Lemak jenuh',
                                suffixText: 'g',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: saltCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Garam',
                                suffixText: 'g',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Simpan perubahan'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true) {
      double? parsePositive(String raw) {
        final v = double.tryParse(raw.trim().replaceAll(',', '.'));
        return (v != null && v > 0) ? v : null;
      }

      double? parseNonNegative(String raw) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) return null;
        final v = double.tryParse(trimmed.replaceAll(',', '.'));
        return (v != null && v >= 0) ? v : null;
      }

      setState(() {
        final nextName = productCtrl.text.trim();
        if (nextName.isNotEmpty) _productName = nextName;
        _servingAmountGrams = parsePositive(servingAmountCtrl.text) ?? _servingAmountGrams;
        _servingsPerPack = parsePositive(servingsPackCtrl.text) ?? _servingsPerPack;
        _consumedServings = parsePositive(consumedServingsCtrl.text) ?? _consumedServings;
        _energyKcal = parseNonNegative(energyCtrl.text) ?? _energyKcal;
        _sugarGrams = parseNonNegative(sugarCtrl.text) ?? _sugarGrams;
        _fatGrams = parseNonNegative(fatCtrl.text) ?? _fatGrams;
        _sodiumMg = parseNonNegative(sodiumCtrl.text) ?? _sodiumMg;
        _proteinGrams = parseNonNegative(proteinCtrl.text) ?? _proteinGrams;
        _fiberGrams = parseNonNegative(fiberCtrl.text) ?? _fiberGrams;
        _carbohydrateGrams = parseNonNegative(carbCtrl.text);
        _saturatedFatGrams = parseNonNegative(satFatCtrl.text);
        _saltGrams = parseNonNegative(saltCtrl.text);
      });
      _showFeedback('Semua nilai gizi diperbarui');
    }

    Future<void>.delayed(const Duration(milliseconds: 350), () {
      productCtrl.dispose();
      servingAmountCtrl.dispose();
      servingsPackCtrl.dispose();
      consumedServingsCtrl.dispose();
      energyCtrl.dispose();
      sugarCtrl.dispose();
      fatCtrl.dispose();
      sodiumCtrl.dispose();
      proteinCtrl.dispose();
      fiberCtrl.dispose();
      carbCtrl.dispose();
      satFatCtrl.dispose();
      saltCtrl.dispose();
    });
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

  @override
  Widget build(BuildContext context) {
    ScanCapturedPhoto? capturedPhoto;
    LabelScanSnapshot? confirmedLabel;
    try {
      final workflow = ProviderScope.containerOf(context, listen: false).read(scanWorkflowProvider);
      capturedPhoto = workflow.capturedPhoto;
      confirmedLabel = workflow.activeLabelScan;
    } catch (_) {
      capturedPhoto = null;
      confirmedLabel = null;
    }

    final totalEnergy = _energyKcal * _servingsPerPack;
    final totalSugar = _sugarGrams * _servingsPerPack;
    final totalSodium = _sodiumMg * _servingsPerPack;
    final totalWeight = _servingAmountGrams * _servingsPerPack;
    final servingSubtitle =
        'Takaran saji ${_formatNumber(_servingAmountGrams)} g '
        '(${_formatNumber(_servingsPerPack)} sajian / kemasan)';
    final confirmedPerPackage = confirmedLabel?.result?.perPackage;
    final fullPackageSummary =
        confirmedPerPackage != null && confirmedPerPackage['energyKcal'] != null
        ? 'Sekitar ~${confirmedPerPackage['energyKcal']} kkal, '
              '${confirmedPerPackage['sugarG'] ?? _formatNumber(totalSugar)} g gula, dan '
              '${confirmedPerPackage['sodiumMg'] ?? _formatNumber(totalSodium)} mg natrium.'
        : 'Sekitar ~${_formatNumber(totalEnergy)} kkal, '
              '${_formatNumber(totalSugar)} g gula, dan '
              '${_formatNumber(totalSodium)} mg natrium.';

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
          'Label gizi kemasan',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: 20,
            color: AppColors.textInk,
            fontWeight: FontWeight.w800,
          ),
        ),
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
                  _ProductSummaryCard(
                    title: '$_productName (${_formatNumber(totalWeight)} g)',
                    capturedPhoto: capturedPhoto,
                  ),
                  const SizedBox(height: 12),
                  const _CorrectionBanner(),
                  const SizedBox(height: 12),
                  _NutritionInfoCard(
                    servingSubtitle: servingSubtitle,
                    energyText: '${_formatNumber(_energyKcal)} kkal',
                    sugarText: '${_formatNumber(_sugarGrams)} g',
                    fatText: '${_formatNumber(_fatGrams)} g',
                    sodiumText: '${_formatNumber(_sodiumMg)} mg',
                    proteinFiberText:
                        '${_formatNumber(_proteinGrams)} g / ${_formatNumber(_fiberGrams)} g',
                    onEditAll: _editAllValues,
                    onEditEnergy: () => _editSingleValue(
                      title: 'Energi per sajian',
                      unit: 'kkal',
                      currentValue: _energyKcal,
                      onSaved: (v) => _energyKcal = v,
                    ),
                    onEditSugar: () => _editSingleValue(
                      title: 'Gula',
                      unit: 'g',
                      currentValue: _sugarGrams,
                      onSaved: (v) => _sugarGrams = v,
                    ),
                    onEditFat: () => _editSingleValue(
                      title: 'Lemak total',
                      unit: 'g',
                      currentValue: _fatGrams,
                      onSaved: (v) => _fatGrams = v,
                    ),
                    onEditSodium: () => _editSingleValue(
                      title: 'Natrium',
                      unit: 'mg',
                      currentValue: _sodiumMg,
                      onSaved: (v) => _sodiumMg = v,
                    ),
                    onEditProteinFiber: _editProteinFiber,
                  ),
                  const SizedBox(height: 12),
                  _FullPackageSummaryCard(summaryText: fullPackageSummary),
                  const SizedBox(height: 16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: _isSubmitting ? null : AppGradients.forestCta,
                      color: _isSubmitting ? AppColors.borderStrong : null,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: FilledButton(
                      onPressed: _isSubmitting ? null : () => unawaited(_confirmAndAskAi()),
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
                      child: const Text('Konfirmasi dan Tanya AI'),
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
                      onPressed: _isSubmitting ? null : () => unawaited(_saveLabelToJournal()),
                      icon: const Icon(Icons.add, size: 20),
                      label: Text(_isSubmitting ? 'Menyimpan...' : 'Tambahkan ke Jurnal'),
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

class _ProductSummaryCard extends StatelessWidget {
  const _ProductSummaryCard({
    required this.title,
    this.capturedPhoto,
  });

  final String title;
  final ScanCapturedPhoto? capturedPhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.softMint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: capturedPhoto != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(
                      capturedPhoto!.bytes,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                  )
                : Center(
                    child: SeporseeIcons.document(
                      size: 26,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softMint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Terdeteksi otomatis',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Hasil baca teks label gizi kemasan',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CorrectionBanner extends StatelessWidget {
  const _CorrectionBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF6DF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3E2B3)),
      ),
      child: Text(
        'Hasil baca bisa keliru, ketuk angka untuk koreksi.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.warning,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _NutritionInfoCard extends StatelessWidget {
  const _NutritionInfoCard({
    required this.servingSubtitle,
    required this.energyText,
    required this.sugarText,
    required this.fatText,
    required this.sodiumText,
    required this.proteinFiberText,
    required this.onEditAll,
    required this.onEditEnergy,
    required this.onEditSugar,
    required this.onEditFat,
    required this.onEditSodium,
    required this.onEditProteinFiber,
  });

  final String servingSubtitle;
  final String energyText;
  final String sugarText;
  final String fatText;
  final String sodiumText;
  final String proteinFiberText;
  final VoidCallback onEditAll;
  final VoidCallback onEditEnergy;
  final VoidCallback onEditSugar;
  final VoidCallback onEditFat;
  final VoidCallback onEditSodium;
  final VoidCallback onEditProteinFiber;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Informasi nilai gizi',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      servingSubtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onEditAll,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.actionGreen,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Edit semua',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _NutritionRow(
            label: 'Energi per sajian',
            value: energyText,
            onTap: onEditEnergy,
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          _NutritionRow(
            label: 'Gula',
            value: sugarText,
            valueColor: AppColors.warning,
            onTap: onEditSugar,
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          _NutritionRow(
            label: 'Lemak total',
            value: fatText,
            onTap: onEditFat,
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          _NutritionRow(
            label: 'Natrium',
            value: sodiumText,
            onTap: onEditSodium,
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          _NutritionRow(
            label: 'Protein / Serat',
            value: proteinFiberText,
            valueColor: AppColors.actionGreen,
            onTap: onEditProteinFiber,
          ),
        ],
      ),
    );
  }
}

class _NutritionRow extends StatelessWidget {
  const _NutritionRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.valueColor,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textInk,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: valueColor ?? AppColors.textInk,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            SeporseeIcons.edit(
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

class _FullPackageSummaryCard extends StatelessWidget {
  const _FullPackageSummaryCard({required this.summaryText});

  final String summaryText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppGradients.softLimeMintCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.softCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Jika habis 1 kemasan penuh',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textInk,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            summaryText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
