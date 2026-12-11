import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/flat_food_illustration.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../core/widgets/seporsee_feedback.dart';
import '../../../../core/widgets/seporsee_icons.dart';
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
  bool _startingDictation = false;
  bool _finishingDictation = false;
  final _speech = SpeechToText();
  Timer? _dictationTimeout;
  Stopwatch? _dictationClock;
  var _typedBeforeDictation = '';
  var _hasDictationResult = false;

  final TextEditingController _gramsController = TextEditingController(text: '250');

  late final TextEditingController _notesController = TextEditingController(
    text: 'Nasi setengah porsi, ayam paha goreng tepung, tumis kangkung sedikit minyak + sambal 1 sdm.',
  );

  bool _didInitSessionNotes = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitSessionNotes) {
      _didInitSessionNotes = true;
      try {
        final container = ProviderScope.containerOf(context, listen: false);
        if (container.read(authSessionProvider) != null) {
          _notesController.clear();
        }
      } catch (_) {
        // Biarkan catatan pratinjau pada pengujian widget tanpa ProviderScope.
      }
    }
  }

  @override
  void dispose() {
    _dictationTimeout?.cancel();
    if (_speech.statusListener == _onDictationStatus) _speech.statusListener = null;
    if (_speech.errorListener == _onDictationError) _speech.errorListener = null;
    if (_isListening || _startingDictation) {
      unawaited(
        _speech.cancel().catchError((Object error) {
          debugPrint('[scan.dictation] event=cancel_failed errorType=${error.runtimeType}');
        }),
      );
    }
    _gramsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitAnalysis() async {
    if (_isAnalyzing || _isListening || _startingDictation) return;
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
    showSeporseeToast(context, message);
  }

  Future<void> _toggleMic() async {
    if (_startingDictation || _finishingDictation || _isAnalyzing) return;
    if (_isListening) {
      setState(() => _finishingDictation = true);
      _dictationTimeout = Timer(const Duration(seconds: 3), () => _finishDictation('timeout'));
      try {
        await _speech.stop();
      } catch (error) {
        _finishDictation('stop_failed', errorCode: error.runtimeType.toString());
      }
      return;
    }

    setState(() => _startingDictation = true);
    _dictationClock = Stopwatch()..start();
    _typedBeforeDictation = _notesController.text.trimRight();
    _hasDictationResult = false;
    try {
      final ready = await _speech.initialize(finalTimeout: const Duration(seconds: 2));
      if (!mounted) return;
      if (!ready) {
        _finishDictation('unavailable');
        return;
      }
      _speech.statusListener = _onDictationStatus;
      _speech.errorListener = _onDictationError;
      setState(() => _isListening = true);
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: 'id_ID',
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(seconds: 30),
        ),
        onResult: (result) {
          if (!mounted || !_isListening) return;
          final words = result.recognizedWords.trim();
          if (words.isEmpty) return;
          _hasDictationResult = true;
          final text = _typedBeforeDictation.isEmpty ? words : '$_typedBeforeDictation $words';
          _notesController.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
          if (result.finalResult) _finishDictation('final');
        },
      );
      if (!mounted) {
        await _speech.cancel();
      } else if (_isListening) {
        debugPrint('[scan.dictation] event=started locale=id_ID');
      }
    } catch (error) {
      _finishDictation('start_failed', errorCode: error.runtimeType.toString());
    } finally {
      if (mounted && _startingDictation) setState(() => _startingDictation = false);
    }
  }

  void _onDictationStatus(String status) {
    if (status == SpeechToText.doneStatus) _finishDictation('done');
  }

  void _onDictationError(SpeechRecognitionError error) {
    if (error.permanent) _finishDictation('recognizer_error', errorCode: error.errorMsg);
  }

  void _finishDictation(String event, {String? errorCode}) {
    if (!mounted || (!_isListening && !_startingDictation)) return;
    _dictationTimeout?.cancel();
    final safeCode = errorCode != null && RegExp(r'^[a-zA-Z0-9_]{1,64}$').hasMatch(errorCode)
        ? errorCode
        : 'none';
    debugPrint(
      '[scan.dictation] event=$event code=$safeCode hasResult=$_hasDictationResult '
      'durationMs=${_dictationClock?.elapsedMilliseconds ?? 0}',
    );
    setState(() {
      _isListening = false;
      _startingDictation = false;
      _finishingDictation = false;
    });
    if (!_hasDictationResult) {
      _showFeedback(
        event == 'unavailable'
            ? 'Dikte belum tersedia. Periksa izin mikrofon atau ketik deskripsinya.'
            : 'Suara belum terbaca. Coba lagi atau ketik deskripsinya.',
      );
    }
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
          'Detail makanan',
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
              onPressed: () {
                try {
                  final container = ProviderScope.containerOf(context, listen: false);
                  if (container.read(authSessionProvider) != null && context.canPop()) {
                    context.pop();
                    return;
                  }
                } catch (_) {}
                _showFeedback('Membuka kamera untuk foto ulang');
              },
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
                        Builder(
                          builder: (context) {
                            ScanCapturedPhoto? capturedPhoto;
                            try {
                              final container = ProviderScope.containerOf(context, listen: false);
                              capturedPhoto = container.read(scanWorkflowProvider).capturedPhoto;
                            } catch (_) {}
                            return _DetectedFoodCard(capturedPhoto: capturedPhoto);
                          },
                        ),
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
                                readOnly: _isListening,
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
                                      _finishingDictation
                                          ? 'Menyelesaikan dikte...'
                                          : _isListening
                                          ? 'Sedang mendengarkan...'
                                          : 'Ketik atau tekan mikrofon untuk mendikte',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    key: const Key('scan_portion_mic_button'),
                                    onTap: () => unawaited(_toggleMic()),
                                    customBorder: const CircleBorder(),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        gradient: _isListening
                                            ? AppGradients.forestCta
                                            : AppGradients.lightMintCta,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.freshMint,
                                        ),
                                      ),
                                      child: Center(
                                        child: SeporseeIcons.mic(
                                          size: 22,
                                          strokeColor: _isListening
                                              ? Colors.white
                                              : AppColors.textInk,
                                        ),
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
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: _isAnalyzing ? null : AppGradients.forestCta,
                      color: _isAnalyzing ? AppColors.borderStrong : null,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: FilledButton(
                      onPressed: _isAnalyzing || _isListening || _startingDictation
                          ? null
                          : () => unawaited(_submitAnalysis()),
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
  const _DetectedFoodCard({this.capturedPhoto});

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
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.softMint,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: capturedPhoto != null
                ? Image.memory(
                    capturedPhoto!.bytes,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                  )
                : const FlatFoodIllustration(
                    title: 'Hidangan Utama',
                    variant: FlatFoodVariant.bentoPlate,
                    size: 64,
                    borderRadius: 14,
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
