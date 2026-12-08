import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';

/// Layar konfirmasi porsi & detail makanan (Desain 13: `13-scan-konfirmasi-porsi`).
///
/// Menampilkan indikator 3 langkah (`Foto` -> `Detail` -> `Hasil`), ringkasan
/// foto makanan terdeteksi, pemilih ukuran porsi (`Kecil`, `Sedang`, `Besar`,
/// `Gram`), cara pengolahan (`Digoreng`, `Direbus`, `Dipanggang`, `Ditumis`),
/// deskripsi tambahan dengan tombol mikrofon, serta tombol `Analisis dengan AI`.
class ScanPortionConfirmScreen extends StatefulWidget {
  /// Membuat [ScanPortionConfirmScreen].
  const ScanPortionConfirmScreen({super.key});

  @override
  State<ScanPortionConfirmScreen> createState() => _ScanPortionConfirmScreenState();
}

class _ScanPortionConfirmScreenState extends State<ScanPortionConfirmScreen> {
  static const List<String> _portionOptions = <String>[
    'Kecil',
    'Sedang',
    'Besar',
    'Gram',
  ];

  static const List<String> _cookingOptions = <String>[
    'Digoreng',
    'Direbus',
    'Dipanggang',
    'Ditumis',
  ];

  String _selectedPortion = 'Sedang';
  String _selectedCooking = 'Digoreng';
  bool _isListening = false;
  bool _isAnalyzing = false;

  final TextEditingController _gramsController = TextEditingController(text: '250');

  late final TextEditingController _notesController = TextEditingController(
    text: 'Nasi setengah porsi, ayam paha goreng tepung, tumis kangkung sedikit minyak + sambal 1 sdm.',
  );

  @override
  void dispose() {
    _gramsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitAnalysis() async {
    if (_isAnalyzing) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }

    if (container == null || container.read(authSessionProvider) == null) {
      unawaited(context.push(AppRoutes.scanResult));
      return;
    }

    final portion = ScanPortionSize.fromValue(_selectedPortion);
    final cooking = ScanCookingMethod.fromValue(_selectedCooking);
    double? grams;
    if (portion == ScanPortionSize.grams) {
      grams = double.tryParse(_gramsController.text.trim().replaceAll(',', '.'));
      if (grams == null || grams < 1 || grams > 5000) {
        _showFeedback('Masukkan berat gram yang valid (1–5000 g).');
        return;
      }
    }

    setState(() => _isAnalyzing = true);
    final result = await container
        .read(scanWorkflowProvider.notifier)
        .analyzeAndConfirmMeal(
          portionSize: portion,
          cookingMethod: cooking,
          portionGrams: grams,
          description: _notesController.text.trim(),
        );
    if (!mounted) return;
    setState(() => _isAnalyzing = false);

    switch (result) {
      case Success<MealScanSnapshot>():
        unawaited(context.push(AppRoutes.scanResult));
      case Failure<MealScanSnapshot>(:final exception):
        _showFeedback(exception.message);
    }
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

  void _toggleMic() {
    setState(() => _isListening = !_isListening);
    _showFeedback(
      _isListening ? 'Mendengarkan dikte suara...' : 'Dikte suara dihentikan',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          color: AppColors.textInk,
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
          'Detail makanan',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.textInk,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: OutlinedButton(
              onPressed: () => _showFeedback('Membuka kamera untuk foto ulang'),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surface,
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
                'Foto ulang',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const _ScanStepIndicator(),
                        const SizedBox(height: 16),
                        const _DetectedFoodCard(),
                        const SizedBox(height: 18),
                        Text(
                          'Ukuran porsi',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.textInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: _portionOptions.map((option) {
                            final isSelected = _selectedPortion == option;
                            final isGram = option == 'Gram';
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: option == _portionOptions.last ? 0 : 8,
                                ),
                                child: InkWell(
                                  onTap: () => setState(
                                    () => _selectedPortion = option,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.primaryGreen
                                          : isGram
                                          ? AppColors.limeMist
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isSelected
                                            ? AppColors.primaryGreen
                                            : AppColors.borderSubtle,
                                      ),
                                    ),
                                    child: Text(
                                      option,
                                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                        color: isSelected
                                            ? Colors.white
                                            : isGram
                                            ? AppColors.actionGreen
                                            : AppColors.textInk,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (_selectedPortion == 'Gram') ...<Widget>[
                          const SizedBox(height: 10),
                          TextField(
                            key: const Key('scan_portion_grams_field'),
                            controller: _gramsController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Perkiraan berat (gram)',
                              hintText: 'Contoh: 250',
                              suffixText: 'g',
                              filled: true,
                              fillColor: AppColors.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Text(
                          'Cara pengolahan',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.textInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _cookingOptions.map((option) {
                            final isSelected = _selectedCooking == option;
                            return ChoiceChip(
                              label: Text(option),
                              selected: isSelected,
                              showCheckmark: false,
                              selectedColor: AppColors.primaryGreen,
                              backgroundColor: AppColors.surface,
                              side: BorderSide(
                                color: isSelected ? AppColors.primaryGreen : AppColors.borderSubtle,
                              ),
                              shape: const StadiumBorder(),
                              labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: isSelected ? Colors.white : AppColors.textInk,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => setState(
                                () => _selectedCooking = option,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'Deskripsi tambahan',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppColors.textInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Opsional',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Column(
                            children: <Widget>[
                              TextField(
                                controller: _notesController,
                                maxLines: 3,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: AppColors.textInk,
                                  height: 1.45,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: 'Tambahkan detail porsi atau bahan...',
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Divider(
                                height: 1,
                                color: AppColors.borderSubtle,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      _isListening
                                          ? 'Sedang mendengarkan...'
                                          : 'Ketik atau tekan mikrofon untuk mendikte',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: _toggleMic,
                                    customBorder: const CircleBorder(),
                                    child: Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: _isListening
                                            ? AppColors.primaryGreen
                                            : AppColors.lightMintCta.withValues(alpha: 0.45),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.freshMint,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.mic_none_rounded,
                                        color: _isListening ? Colors.white : AppColors.textInk,
                                        size: 22,
                                      ),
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
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                border: Border(
                  top: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: FilledButton(
                    onPressed: _isAnalyzing ? null : () => unawaited(_submitAnalysis()),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: _isAnalyzing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Analisis dengan AI'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanStepIndicator extends StatelessWidget {
  const _ScanStepIndicator();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        _StepNode(
          label: 'Foto',
          isCompleted: true,
          isActive: false,
          child: const Icon(
            Icons.check,
            size: 16,
            color: AppColors.primaryGreen,
          ),
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Divider(
              thickness: 2,
              color: AppColors.freshMint,
            ),
          ),
        ),
        _StepNode(
          label: 'Detail',
          isCompleted: false,
          isActive: true,
          child: Text(
            '2',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Divider(
              thickness: 2,
              color: AppColors.borderSubtle,
            ),
          ),
        ),
        _StepNode(
          label: 'Hasil',
          isCompleted: false,
          isActive: false,
          child: Text(
            '3',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.label,
    required this.isCompleted,
    required this.isActive,
    required this.child,
  });

  final String label;
  final bool isCompleted;
  final bool isActive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.lightMintCta.withValues(alpha: 0.65)
                : isCompleted
                ? AppColors.surface
                : AppColors.borderSubtle.withValues(alpha: 0.5),
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive || isCompleted ? AppColors.freshMint : AppColors.borderStrong,
              width: 1.5,
            ),
          ),
          child: Center(child: child),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: isActive ? AppColors.textInk : AppColors.textMuted,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _DetectedFoodCard extends StatelessWidget {
  const _DetectedFoodCard();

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
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.softMint,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: const Icon(
              Icons.restaurant_rounded,
              color: AppColors.primaryGreen,
              size: 30,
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
                    'Makanan terdeteksi',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Foto siap dianalisis AI',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Atur porsi, cara olah & catatanmu.',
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
