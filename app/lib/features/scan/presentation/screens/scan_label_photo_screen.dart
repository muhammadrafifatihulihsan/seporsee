import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/app_exception.dart';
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

const _nutrients = {
  'energyKcal': ('Energi', 'kkal'),
  'carbohydrateG': ('Karbohidrat', 'g'),
  'fatG': ('Lemak total', 'g'),
  'saturatedFatG': ('Lemak jenuh', 'g'),
  'proteinG': ('Protein', 'g'),
  'fibreG': ('Serat', 'g'),
  'sugarG': ('Gula', 'g'),
  'sodiumMg': ('Natrium', 'mg'),
  'saltG': ('Garam', 'g'),
};
const _basisLabels = {'serving': 'Per sajian', '100g': 'Per 100 g', '100ml': 'Per 100 ml'};
const _categoryLabels = {
  'drink': 'Minuman',
  'snack': 'Camilan',
  'meal': 'Makanan siap santap',
  'other': 'Produk lainnya',
};
final _labelDecimal = RegExp(r'^(0|[1-9][0-9]{0,3})(\.[0-9]{1,3})?$');
final _number = NumberFormat.decimalPatternDigits(locale: 'id_ID', decimalDigits: 3)
  ..minimumFractionDigits = 0;

String _display(String number) => _number.format(double.parse(number));

InputDecoration _labelInputDecoration({
  required String labelText,
  String? hintText,
  String? suffixText,
}) {
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    suffixText: suffixText,
    filled: true,
    fillColor: AppColors.canvas,
    labelStyle: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      color: AppColors.textMuted,
    ),
    hintStyle: const TextStyle(
      fontSize: 13.5,
      color: AppColors.textMuted,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.danger),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
    ),
  );
}

/// Layar pemeriksaan foto dan hasil analisis label gizi kemasan.
///
/// Selaras dengan alur pindai hidangan:
/// - Tahap persiapan (`analysis == null`): stepper 3 langkah, pratinjau foto kemasan,
///   dan formulir porsi serta kategori bergaya Warm Lime-Mint.
/// - Tahap hasil (`analysis != null`): hierarki 4 tingkat yang seragam dengan
///   `ScanEstimationResultScreen` (kartu hero energi & nutrisi -> spotlight Ringkasan
///   -> kartu Saran -> Catatan perhitungan).
class ScanLabelPhotoScreen extends ConsumerStatefulWidget {
  /// Membuka foto label yang lolos pemeriksaan lokal.
  const ScanLabelPhotoScreen({required this.photo, super.key});

  /// Foto terstandar hasil kamera atau galeri.
  final ScanCapturedPhoto photo;

  @override
  ConsumerState<ScanLabelPhotoScreen> createState() => _ScanLabelPhotoScreenState();
}

class _ScanLabelPhotoScreenState extends ConsumerState<ScanLabelPhotoScreen> {
  final _portionForm = GlobalKey<FormState>();
  final _servings = TextEditingController(text: '1');
  final _description = TextEditingController();
  String? _category;
  LabelPhotoAnalysis? _analysis;
  LabelScanInput? _edited;
  String? _mediaId;
  String? _error;
  bool _busy = false;
  bool _submitting = false;

  bool _isListening = false;
  bool _startingDictation = false;
  bool _finishingDictation = false;
  final _speech = SpeechToText();
  Timer? _dictationTimeout;
  Stopwatch? _dictationClock;
  var _typedBeforeDictation = '';
  var _hasDictationResult = false;

  @override
  void dispose() {
    _dictationTimeout?.cancel();
    if (_speech.statusListener == _onDictationStatus) _speech.statusListener = null;
    if (_speech.errorListener == _onDictationError) _speech.errorListener = null;
    if (_isListening || _startingDictation) {
      unawaited(
        _speech.cancel().catchError((Object error) {
          debugPrint('[scan.label.dictation] event=cancel_failed errorType=${error.runtimeType}');
        }),
      );
    }
    _servings.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _toggleMic() async {
    if (_startingDictation || _finishingDictation || _busy) return;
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
    _typedBeforeDictation = _description.text.trimRight();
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
          final combined = _typedBeforeDictation.isEmpty ? words : '$_typedBeforeDictation $words';
          final bounded = combined.length > 300 ? combined.substring(0, 300) : combined;
          _description.value = TextEditingValue(
            text: bounded,
            selection: TextSelection.collapsed(offset: bounded.length),
          );
          if (result.finalResult) _finishDictation('final');
        },
      );
      if (!mounted) {
        await _speech.cancel();
      } else if (_isListening) {
        debugPrint('[scan.label.dictation] event=started locale=id_ID');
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
      '[scan.label.dictation] event=$event code=$safeCode hasResult=$_hasDictationResult '
      'durationMs=${_dictationClock?.elapsedMilliseconds ?? 0}',
    );
    setState(() {
      _isListening = false;
      _startingDictation = false;
      _finishingDictation = false;
    });
    if (!_hasDictationResult) {
      showSeporseeToast(
        context,
        event == 'unavailable'
            ? 'Dikte belum tersedia. Periksa izin mikrofon atau ketik deskripsinya.'
            : 'Suara belum terbaca. Coba lagi atau ketik deskripsinya.',
      );
    }
  }

  void _stepServings(double delta) {
    if (_busy) return;
    final current = double.tryParse(_servings.text.trim().replaceAll(',', '.')) ?? 1.0;
    final next = (current + delta).clamp(0.5, 99.0);
    final formatted = next == next.roundToDouble()
        ? next.toInt().toString()
        : next.toStringAsFixed(1);
    setState(() {
      _servings.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }

  Future<void> _analyze() async {
    if (_busy ||
        _isListening ||
        _startingDictation ||
        _portionForm.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(scanRepositoryProvider);
    final clock = Stopwatch()..start();

    void fail(String stage, AppException error) {
      final requestId = error is ApiException ? error.requestId : null;
      debugPrint(
        '[scan.label] event=failed stage=$stage requestId=$requestId '
        'type=${error.runtimeType} durationMs=${clock.elapsedMilliseconds}',
      );
      setState(() {
        _busy = false;
        _error = stage == 'upload'
            ? 'Foto belum terkirim. Coba lagi saat koneksi sudah stabil.'
            : 'Analisis label belum selesai. Coba lagi dengan foto yang sama.';
        if (stage == 'vision' && error is ApiException && error.statusCode == 404) {
          _mediaId = null;
        }
      });
    }

    if (_mediaId == null) {
      final upload = await repo.uploadScanDraftMedia(
        bytes: widget.photo.bytes,
        contentType: widget.photo.contentType,
      );
      if (!mounted) return;
      switch (upload) {
        case Success<UploadedMediaResult>(:final value):
          _mediaId = value.mediaId;
        case Failure<UploadedMediaResult>(:final exception):
          fail('upload', exception);
          return;
      }
    }
    final result = await repo.analyzeLabelPhoto(_mediaId!);
    if (!mounted) return;
    switch (result) {
      case Success<LabelPhotoAnalysis>(:final value):
        debugPrint(
          '[scan.label] event=completed nutrients=${value.nutrients.length} '
          'hasIngredients=${value.ingredients != null} durationMs=${clock.elapsedMilliseconds}',
        );
        setState(() {
          _analysis = value;
          _busy = false;
        });
      case Failure<LabelPhotoAnalysis>(:final exception):
        fail('vision', exception);
    }
  }

  Future<void> _review() async {
    final edited = await showModalBottomSheet<LabelScanInput>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _LabelReviewForm(
        analysis: _analysis!,
        edited: _edited,
        startingServings: _servings.text.trim().replaceAll(',', '.'),
        category: _category,
        description: _description.text.trim(),
      ),
    );
    if (edited != null && mounted) setState(() => _edited = edited);
  }

  Future<void> _confirm({required bool askAssistant}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_edited == null) await _review();
      if (!mounted || _edited == null) return;
      final workflow = ref.read(scanWorkflowProvider.notifier);
      if (askAssistant) {
        setState(() => _submitting = true);
        final result = await workflow.submitAndConfirmLabel(_edited!);
        if (!mounted) return;
        switch (result) {
          case Success<LabelScanSnapshot>(:final value):
            context.go(
              Uri(
                path: AppRoutes.assistant,
                queryParameters: {
                  'scanId': value.scanId,
                  'scanRevision': '${value.revision}',
                  'title': value.productName,
                },
              ).toString(),
            );
          case Failure<LabelScanSnapshot>(:final exception):
            showSeporseeToast(context, exception.message);
        }
        return;
      }
      final mealType = await showDialog<JournalMealType>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Pilih waktu makan'),
          contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: [
            for (final type in JournalMealType.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: () => Navigator.pop(dialogContext, type),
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
                      children: [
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
      if (!mounted || mealType == null) return;
      setState(() => _submitting = true);
      final result = await workflow.saveActiveLabelToJournal(label: _edited!, mealType: mealType);
      if (!mounted) return;
      switch (result) {
        case Success<JournalEntry>(:final value):
          showSeporseeToast(context, '${value.title} ditambahkan ke Jurnal.');
          context.go(AppRoutes.history);
        case Failure<JournalEntry>(:final exception):
          showSeporseeToast(context, exception.message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _submitting = false;
        });
      }
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.scan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final analysis = _analysis;
    final values = _edited?.nutrients ?? analysis?.nutrients ?? const <String, String>{};
    final basis = _edited?.basis ?? analysis?.basis;
    final name = _edited?.productName ?? analysis?.productName ?? 'Produk kemasan';
    final serving = _edited?.servingAmount ?? analysis?.servingAmount;
    final unit = _edited?.servingUnit ?? analysis?.servingUnit;
    final pack = _edited == null ? analysis?.packageServings : _edited!.packageServings;
    final servingKnown = serving != null && unit != null;
    final category = _edited == null ? _category ?? analysis?.category : _edited!.category;
    final description = _edited == null ? _description.text.trim() : _edited!.description ?? '';
    final servings = _edited?.consumedServings ?? _servings.text.trim().replaceAll(',', '.');
    final servingWeight = double.tryParse(serving ?? '');
    final selectedServings = double.tryParse(servings);
    final perServingFactor = switch (basis) {
      'serving' => 1.0,
      '100g' || '100ml' when servingWeight != null && basis == '100$unit' => servingWeight / 100,
      _ => null,
    };
    final portion = selectedServings != null && perServingFactor != null
        ? values.map(
            (key, value) =>
                MapEntry(key, '${double.parse(value) * selectedServings * perServingFactor}'),
          )
        : const <String, String>{};
    final dashboard = analysis != null && ref.watch(authSessionProvider) != null
        ? ref.watch(homeDashboardProvider).asData?.value
        : null;
    final energy = double.tryParse(values['energyKcal'] ?? '');
    final packCount = double.tryParse(pack ?? '');
    final packEnergy = switch (basis) {
      'serving' when energy != null && packCount != null => energy * packCount,
      '100g' || '100ml'
          when energy != null && packCount != null && serving != null && basis == '100$unit' =>
        energy * packCount * double.parse(serving) / 100,
      _ => null,
    };
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: analysis != null,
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
          onPressed: _handleBack,
        ),
        titleSpacing: 0,
        title: Text(
          'Label gizi kemasan',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 19.5,
            color: AppColors.textInk,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.25,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: analysis == null
                ? OutlinedButton(
                    onPressed: _busy ? null : _handleBack,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textInk,
                      side: const BorderSide(color: AppColors.borderStrong),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      minimumSize: const Size(44, 44),
                    ),
                    child: const Text(
                      'Foto ulang',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  )
                : OutlinedButton.icon(
                    onPressed: _busy ? null : () => unawaited(_review()),
                    icon: SeporseeIcons.edit(size: 16),
                    label: const Text(
                      'Koreksi',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textInk,
                      side: const BorderSide(color: AppColors.borderStrong),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      minimumSize: const Size(44, 44),
                    ),
                  ),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth > 492
                ? (constraints.maxWidth - 460) / 2
                : 16.0;
            if (analysis == null) {
              return Form(
                key: _portionForm,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    6,
                    horizontalPadding,
                    24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _buildPrepStageChildren(context, name: name),
                  ),
                ),
              );
            }
            return ListView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                6,
                horizontalPadding,
                SeporseeBottomNavBar.scrollBottomPadding(context),
              ),
              children: _buildResultStageChildren(
                context,
                analysis: analysis,
                name: name,
                values: values,
                portion: portion,
                basis: basis,
                serving: serving,
                unit: unit,
                pack: pack,
                servingKnown: servingKnown,
                category: category,
                description: description,
                servings: servings,
                servingWeight: servingWeight,
                selectedServings: selectedServings,
                packEnergy: packEnergy,
                dashboard: dashboard,
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: analysis == null
          ? _buildPrepBottomCta(context)
          : SeporseeBottomNavBar(
              activeTab: SeporseeNavTab.scan,
              onTabSelected: (tab) => context.go(switch (tab) {
                SeporseeNavTab.home => AppRoutes.home,
                SeporseeNavTab.assistant => AppRoutes.assistant,
                SeporseeNavTab.scan => AppRoutes.scan,
                SeporseeNavTab.history => AppRoutes.history,
                SeporseeNavTab.profile => AppRoutes.profile,
              }),
            ),
    );
  }

  Widget _buildPrepBottomCta(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_busy) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: const LinearProgressIndicator(
                    minHeight: 4,
                    color: AppColors.primaryGreen,
                    backgroundColor: AppColors.splashTrack,
                    semanticsLabel: 'Sedang menganalisis label',
                  ),
                ),
                const SizedBox(height: 10),
              ],
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: (_busy || _isListening || _startingDictation)
                      ? null
                      : AppGradients.forestCta,
                  color: (_busy || _isListening || _startingDictation)
                      ? AppColors.borderStrong
                      : null,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: FilledButton(
                  onPressed: (_busy || _isListening || _startingDictation) ? null : _analyze,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                  child: Text(
                    _busy
                        ? 'Membaca label…'
                        : _error == null
                        ? 'Analisis label'
                        : 'Coba lagi',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildPrepStageChildren(BuildContext context, {required String name}) {
    final textTheme = Theme.of(context).textTheme;
    final currentServings = _servings.text.trim().replaceAll(',', '.');
    final currentNumericServings = double.tryParse(currentServings) ?? 1.0;

    return [
      const _LabelStepIndicator(isResultStage: false),
      const SizedBox(height: 14),
      // Kartu pratinjau foto kemasan bergaya Warm Lime-Mint
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: AppGradients.softLimeMintCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.softCardBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.softCardDivider),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Image.memory(
                  widget.photo.bytes,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.softCardDivider),
                    ),
                    child: const Text(
                      'Label terdeteksi di foto',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.actionGreen,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Atur jumlah sajian dan info produk sebelum label dibaca.',
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12.4,
                      color: AppColors.textMuted,
                      height: 1.38,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      // Bagian 1: Jumlah sajian dengan stepper +/- dan tombol cepat (selaras dengan Ukuran porsi)
      Row(
        children: [
          Expanded(
            child: Text(
              'Jumlah sajian',
              style: textTheme.titleMedium?.copyWith(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textInk,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Yang dikonsumsi',
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ServingStepButton(
                  key: const Key('scan_label_servings_minus'),
                  icon: Icons.remove_rounded,
                  tooltip: 'Kurangi 0,5 sajian',
                  enabled: !_busy && currentNumericServings > 0.5,
                  onTap: () => _stepServings(-0.5),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    enabled: !_busy,
                    controller: _servings,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textInk,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                    decoration: _labelInputDecoration(
                      labelText: 'Jumlah sajian',
                      hintText: '1',
                      suffixText: 'sajian',
                    ),
                    validator: (raw) {
                      final text = raw?.trim().replaceAll(',', '.') ?? '';
                      return _labelDecimal.hasMatch(text) && double.parse(text) > 0
                          ? null
                          : 'Isi jumlah sajian, misalnya 1 atau 0,5.';
                    },
                  ),
                ),
                const SizedBox(width: 10),
                _ServingStepButton(
                  key: const Key('scan_label_servings_plus'),
                  icon: Icons.add_rounded,
                  tooltip: 'Tambah 0,5 sajian',
                  enabled: !_busy && currentNumericServings < 99,
                  onTap: () => _stepServings(0.5),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                const presets = <(String, String)>[
                  ('0.5', '0,5 sajian'),
                  ('1', '1 sajian'),
                  ('1.5', '1,5 sajian'),
                  ('2', '2 sajian'),
                ];
                final useFourCols = constraints.maxWidth >= 290;
                if (useFourCols) {
                  return Row(
                    children: [
                      for (var i = 0; i < presets.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: _ServingPresetTile(
                            label: presets[i].$2,
                            selected: currentServings == presets[i].$1,
                            enabled: !_busy,
                            onTap: () => setState(() {
                              _servings.value = TextEditingValue(
                                text: presets[i].$1,
                                selection: TextSelection.collapsed(offset: presets[i].$1.length),
                              );
                            }),
                          ),
                        ),
                      ],
                    ],
                  );
                }
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in presets)
                      _ServingPresetTile(
                        label: preset.$2,
                        selected: currentServings == preset.$1,
                        enabled: !_busy,
                        onTap: () => setState(() {
                          _servings.value = TextEditingValue(
                            text: preset.$1,
                            selection: TextSelection.collapsed(offset: preset.$1.length),
                          );
                        }),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      // Bagian 2: Pilih Kategori Produk secara visual (grid 2x2 satu ketuk)
      Row(
        children: [
          Expanded(
            child: Text(
              'Kategori produk',
              style: textTheme.titleMedium?.copyWith(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textInk,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Opsional',
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          const items = <(String, String, ScanNutritionIconKind)>[
            ('drink', 'Minuman', ScanNutritionIconKind.drink),
            ('snack', 'Camilan', ScanNutritionIconKind.snack),
            ('meal', 'Makanan siap santap', ScanNutritionIconKind.summary),
            ('other', 'Produk lainnya', ScanNutritionIconKind.ingredients),
          ];
          final twoCols = constraints.maxWidth >= 280 && textScale <= 1.3;
          final tiles = [
            for (final item in items)
              _LabelCategoryTile(
                label: item.$2,
                iconKind: item.$3,
                selected: _category == item.$1,
                enabled: !_busy,
                onTap: () => setState(() {
                  _category = _category == item.$1 ? null : item.$1;
                }),
              ),
          ];

          if (!twoCols) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  tiles[i],
                ],
              ],
            );
          }

          return Column(
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: tiles[0]),
                    const SizedBox(width: 8),
                    Expanded(child: tiles[1]),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: tiles[2]),
                    const SizedBox(width: 8),
                    Expanded(child: tiles[3]),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 18),
      // Bagian 3: Deskripsi tambahan dengan dikte suara (STT) identik dengan Detail makanan
      Row(
        children: [
          Expanded(
            child: Text(
              'Deskripsi tambahan',
              style: textTheme.titleMedium?.copyWith(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textInk,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Opsional',
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isListening ? AppColors.primaryGreen : AppColors.borderSubtle,
            width: _isListening ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            TextFormField(
              enabled: !_busy,
              controller: _description,
              readOnly: _isListening,
              maxLength: 300,
              maxLines: 3,
              style: textTheme.bodyLarge?.copyWith(
                fontSize: 14.5,
                color: AppColors.textInk,
                height: 1.45,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                counterStyle: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                hintText: 'Contoh: diminum separuh botol, tanpa es atau gula tambahan...',
                hintStyle: TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: AppColors.borderSubtle),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _finishingDictation
                        ? 'Menyelesaikan dikte...'
                        : _isListening
                        ? 'Sedang mendengarkan...'
                        : 'Ketik atau tekan mikrofon untuk mendikte',
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: _isListening ? AppColors.actionGreen : AppColors.textMuted,
                      fontWeight: _isListening ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: _isListening ? 'Hentikan dikte suara' : 'Mulai dikte suara',
                  child: InkWell(
                    key: const Key('scan_label_mic_button'),
                    onTap: _busy ? null : () => unawaited(_toggleMic()),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: _isListening ? AppGradients.forestCta : AppGradients.lightMintCta,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.freshMint),
                      ),
                      child: Center(
                        child: SeporseeIcons.mic(
                          size: 22,
                          strokeColor: _isListening ? Colors.white : AppColors.textInk,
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
      if (_error != null) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.dangerSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.dangerBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: ScanNutritionIcon(
                  kind: ScanNutritionIconKind.allergen,
                  size: 18,
                  strokeColor: AppColors.danger,
                  fillColor: Color(0xFFFECACA),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _error!,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.dangerInk,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildResultStageChildren(
    BuildContext context, {
    required LabelPhotoAnalysis analysis,
    required String name,
    required Map<String, String> values,
    required Map<String, String> portion,
    required String? basis,
    required String? serving,
    required String? unit,
    required String? pack,
    required bool servingKnown,
    required String? category,
    required String description,
    required String servings,
    required double? servingWeight,
    required double? selectedServings,
    required double? packEnergy,
    required HomeDashboardData? dashboard,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final basisLabel = _basisLabels[basis] ?? 'Dasar takaran belum terbaca';
    final usePortion = portion.isNotEmpty;
    final activeMap = usePortion ? portion : values;

    double? parseNum(Map<String, String> source, String key) {
      final parsed = double.tryParse(source[key] ?? '');
      return parsed != null && parsed.isFinite && parsed >= 0 ? parsed : null;
    }

    String formatActive(String key, String unitLabel) {
      final numVal = parseNum(activeMap, key);
      return numVal == null ? 'Tidak tercatat' : '${_number.format(numVal)} $unitLabel';
    }

    String? printedReference(String key, String unitLabel) {
      if (!usePortion) return null;
      final printed = parseNum(values, key);
      final consumed = parseNum(portion, key);
      if (printed == null || consumed == null) return null;
      if ((printed - consumed).abs() < 0.001) return null;
      return '$basisLabel: ${_number.format(printed)} $unitLabel';
    }

    final energyValue = parseNum(activeMap, 'energyKcal');
    final carbs = parseNum(activeMap, 'carbohydrateG');
    final protein = parseNum(activeMap, 'proteinG');
    final fat = parseNum(activeMap, 'fatG');
    final hasCompleteMacroShare =
        carbs != null && protein != null && fat != null && (carbs + protein + fat) > 0;

    final servingWeightText = servingWeight != null && unit != null && selectedServings != null
        ? '${_number.format(servingWeight * selectedServings)} $unit'
        : null;
    final portionSubtitleParts = <String>[
      'Porsimu · ${_display(servings)} sajian',
      ?servingWeightText,
      if (servingKnown) 'Takaran saji ${_display(serving!)} $unit',
      if (pack != null) '${_display(pack)} sajian/kemasan',
    ];

    final summaryBody = switch (portion['energyKcal']) {
      final kcal? =>
        '$name menyumbang sekitar ${_number.format(double.parse(kcal))} kkal untuk ${_display(servings)} sajian yang kamu pilih.',
      _ when values['energyKcal'] != null =>
        'Label $name mencantumkan ${_display(values['energyKcal']!)} kkal ($basisLabel). Periksa takaran saji agar porsimu tercatat sesuai.',
      _ when analysis.ingredients != null =>
        'Dari foto $name, kamu dapat memeriksa daftar bahan kemasan di bagian komposisi serta melengkapi angka gizi jika diperlukan.',
      _ => 'Cek takaran dan tabel nilai gizi pada kemasan $name sebelum menyimpan porsimu.',
    };

    // Zat gizi tambahan selain 3 makronutrisi utama.
    final companionSpecs = <(String, String, String, ScanNutritionIconKind, Color, Color, Color)>[
      (
        'sugarG',
        'Gula',
        'g',
        ScanNutritionIconKind.sugar,
        const Color(0xFFFEF5E4),
        const Color(0xFF9A5B13),
        const Color(0xFFF6D58E),
      ),
      (
        'fibreG',
        'Serat',
        'g',
        ScanNutritionIconKind.fiber,
        AppColors.softMint,
        AppColors.actionGreen,
        AppColors.flexDuoFill,
      ),
      (
        'sodiumMg',
        'Natrium',
        'mg',
        ScanNutritionIconKind.sodium,
        AppColors.mintControlFill,
        AppColors.botanicalDepth,
        AppColors.dividerSoft,
      ),
      (
        'saturatedFatG',
        'Lemak jenuh',
        'g',
        ScanNutritionIconKind.fat,
        const Color(0xFFFEF5E4),
        const Color(0xFF9A5B13),
        const Color(0xFFF6D58E),
      ),
      (
        'saltG',
        'Garam',
        'g',
        ScanNutritionIconKind.sodium,
        AppColors.mintControlFill,
        AppColors.botanicalDepth,
        AppColors.dividerSoft,
      ),
    ];

    // Selalu tampilkan Serat & Natrium bila ada data gizi; tampilkan Gula, Lemak jenuh, Garam bila terbaca.
    final visibleCompanions = [
      for (final spec in companionSpecs)
        if (parseNum(activeMap, spec.$1) != null || spec.$1 == 'fibreG' || spec.$1 == 'sodiumMg')
          spec,
    ];

    return [
      // Identitas produk & porsi (selaras dengan _MealIdentityHeader)
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              widget.photo.bytes,
              width: 58,
              height: 58,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: textTheme.headlineMedium?.copyWith(
                    fontSize: 22,
                    color: AppColors.textInk,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  portionSubtitleParts.take(2).join(' · '),
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                if (portionSubtitleParts.length > 2) ...[
                  const SizedBox(height: 2),
                  Text(
                    portionSubtitleParts.skip(2).join(' · '),
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                if (_categoryLabels[category] case final categoryLabel?) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.mintControlFill,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Text(
                      categoryLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textInk,
                      ),
                    ),
                  ),
                ],
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),

      // TIER 1A: Hero Energi Kemasan (Botanical Forest, seragam dengan makanan)
      _LabelEnergyHeroCard(
        eyebrow: usePortion ? 'Energi porsi ini' : 'Informasi nilai gizi',
        basisLabel: basisLabel,
        energyDisplay: energyValue != null
            ? '${_number.format(energyValue)} kkal'
            : values.isEmpty
            ? 'Angka gizi belum terbaca.'
            : 'Tidak tercatat',
        hasNumericEnergy: energyValue != null,
        printedEnergyNote: printedReference('energyKcal', 'kkal'),
        packEnergyNote: packEnergy != null
            ? 'Energi satu kemasan sekitar ${_number.format(packEnergy)} kkal.'
            : null,
        macroShare: hasCompleteMacroShare
            ? _LabelMacroShare.fromGrams(carbs: carbs, protein: protein, fat: fat)
            : null,
      ),

      if (values.isNotEmpty) ...[
        const SizedBox(height: 10),
        // TIER 1B: Trio Makronutrisi Utama (Karbohidrat, Protein, Lemak total)
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final macroCards = <Widget>[
              _LabelMacroCard(
                iconKind: ScanNutritionIconKind.carbohydrate,
                label: 'Karbohidrat',
                value: formatActive('carbohydrateG', 'g'),
                recorded: carbs != null,
                referenceNote: printedReference('carbohydrateG', 'g'),
                iconBg: AppColors.limeMist,
                iconStroke: AppColors.primaryGreen,
                iconFill: AppColors.freshLime,
                accentColor: const Color(0xFF9AC95B),
              ),
              _LabelMacroCard(
                iconKind: ScanNutritionIconKind.protein,
                label: 'Protein',
                value: formatActive('proteinG', 'g'),
                recorded: protein != null,
                referenceNote: printedReference('proteinG', 'g'),
                iconBg: AppColors.softMint,
                iconStroke: AppColors.actionGreen,
                iconFill: AppColors.lightMintCtaStart,
                accentColor: AppColors.freshMint,
              ),
              _LabelMacroCard(
                iconKind: ScanNutritionIconKind.fat,
                label: 'Lemak total',
                value: formatActive('fatG', 'g'),
                recorded: fat != null,
                referenceNote: printedReference('fatG', 'g'),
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
                  children: [
                    Expanded(child: macroCards[0]),
                    const SizedBox(width: 8),
                    Expanded(child: macroCards[1]),
                    const SizedBox(width: 8),
                    Expanded(child: macroCards[2]),
                  ],
                ),
              );
            }

            final twoCols = constraints.maxWidth >= 260 && textScale <= 1.45;
            final cardWidth = twoCols ? (constraints.maxWidth - 10) / 2 : constraints.maxWidth;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final card in macroCards) SizedBox(width: cardWidth, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        // TIER 1C: Kartu Zat Gizi Pendamping (Gula, Serat, Natrium, Lemak jenuh, Garam)
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final twoCols = constraints.maxWidth >= 304 && textScale <= 1.25;
            final cards = <Widget>[
              for (final spec in visibleCompanions)
                _LabelCompanionCard(
                  iconKind: spec.$4,
                  label: spec.$2,
                  value: formatActive(spec.$1, spec.$3),
                  recorded: parseNum(activeMap, spec.$1) != null,
                  referenceNote: printedReference(spec.$1, spec.$3),
                  iconBg: spec.$5,
                  iconStroke: spec.$6,
                  iconFill: spec.$7,
                ),
            ];

            if (!twoCols) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    cards[i],
                  ],
                ],
              );
            }

            // Susun berpasangan; jika jumlah ganjil, kartu terakhir merentang penuh agar tidak yatim.
            final rows = <Widget>[];
            for (var i = 0; i < cards.length; i += 2) {
              if (i > 0) rows.add(const SizedBox(height: 10));
              if (i + 1 < cards.length) {
                rows.add(
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: cards[i]),
                        const SizedBox(width: 10),
                        Expanded(child: cards[i + 1]),
                      ],
                    ),
                  ),
                );
              } else {
                rows.add(cards[i]);
              }
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
          },
        ),
      ],

      if (analysis.ingredients case final ingredients?) ...[
        const SizedBox(height: 12),
        Container(
          key: const Key('scan_label_ingredients_card'),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.mintControlFill,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: ScanNutritionIcon(
                        kind: ScanNutritionIconKind.ingredients,
                        size: 18,
                        strokeColor: AppColors.botanicalDepth,
                        fillColor: AppColors.dividerSoft,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Komposisi yang terbaca',
                        style: textTheme.titleSmall?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textInk,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                ingredients,
                style: textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textMuted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],

      const SizedBox(height: 18),
      // TIER 2: Spotlight Ringkasan
      ScanResultInsight.summary(summaryBody),
      const SizedBox(height: 12),
      // TIER 3: Saran
      ScanResultInsight.advice(dailyNutritionAdvice(dashboard, portion, DateTime.now())),
      const SizedBox(height: 12),
      // TIER 4: Catatan Perhitungan
      const ScanResultInsight.calculation(
        'Angka dari label disesuaikan dengan jumlah sajian yang kamu pilih. Cek satuan dan jumlahnya di kemasan sebelum menyimpan.',
      ),

      const SizedBox(height: 20),
      // Footer Aksi (selaras dengan ScanEstimationResultScreen)
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: _busy ? null : AppGradients.forestCta,
          color: _busy ? AppColors.borderStrong : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: FilledButton.icon(
          onPressed: _busy ? null : () => unawaited(_confirm(askAssistant: true)),
          icon: SeporseeIcons.assistant(size: 19, strokeColor: Colors.white),
          label: const Text('Konfirmasi dan Tanya AI'),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _busy ? null : () => unawaited(_confirm(askAssistant: false)),
        icon: _submitting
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
        label: const Text('Tambahkan ke Jurnal'),
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primaryGreen,
          side: const BorderSide(color: AppColors.primaryGreen, width: 1.4),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _busy ? null : () => unawaited(_review()),
        icon: SeporseeIcons.edit(size: 17),
        label: const Text('Periksa atau koreksi angka'),
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.mintControlFill,
          foregroundColor: AppColors.textInk,
          side: const BorderSide(color: AppColors.borderStrong),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    ];
  }
}

class _LabelStepIndicator extends StatelessWidget {
  const _LabelStepIndicator({required this.isResultStage});

  final bool isResultStage;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _LabelStepNode(
          label: 'Foto',
          isCompleted: true,
          isActive: false,
          child: Icon(Icons.check, size: 15, color: AppColors.primaryGreen),
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Divider(thickness: 2, color: AppColors.freshMint),
          ),
        ),
        _LabelStepNode(
          label: 'Detail',
          isCompleted: isResultStage,
          isActive: !isResultStage,
          child: isResultStage
              ? const Icon(Icons.check, size: 15, color: AppColors.primaryGreen)
              : const Text(
                  '2',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textInk,
                  ),
                ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Divider(
              thickness: 2,
              color: isResultStage ? AppColors.freshMint : AppColors.borderSubtle,
            ),
          ),
        ),
        _LabelStepNode(
          label: 'Hasil',
          isCompleted: false,
          isActive: isResultStage,
          child: Text(
            '3',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isResultStage ? AppColors.textInk : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _LabelStepNode extends StatelessWidget {
  const _LabelStepNode({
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
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isCompleted
                ? AppColors.softMint
                : isActive
                ? AppColors.limeMist
                : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: isCompleted || isActive
                  ? AppColors.freshMint
                  : AppColors.stepperInactiveBorder,
              width: isActive ? 1.8 : 1.3,
            ),
          ),
          child: child,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
            color: isActive || isCompleted ? AppColors.textInk : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

final class _LabelMacroShare {
  const _LabelMacroShare({
    required this.carbPercent,
    required this.proteinPercent,
    required this.fatPercent,
  });

  factory _LabelMacroShare.fromGrams({
    required double carbs,
    required double protein,
    required double fat,
  }) {
    final total = carbs + protein + fat;
    final carbPct = ((carbs / total) * 100).round().clamp(0, 100);
    final proteinPct = ((protein / total) * 100).round().clamp(0, 100 - carbPct);
    final fatPct = (100 - carbPct - proteinPct).clamp(0, 100);
    return _LabelMacroShare(
      carbPercent: carbPct,
      proteinPercent: proteinPct,
      fatPercent: fatPct,
    );
  }

  final int carbPercent;
  final int proteinPercent;
  final int fatPercent;
}

class _LabelEnergyHeroCard extends StatelessWidget {
  const _LabelEnergyHeroCard({
    required this.eyebrow,
    required this.basisLabel,
    required this.energyDisplay,
    required this.hasNumericEnergy,
    this.printedEnergyNote,
    this.packEnergyNote,
    this.macroShare,
  });

  final String eyebrow;
  final String basisLabel;
  final String energyDisplay;
  final bool hasNumericEnergy;
  final String? printedEnergyNote;
  final String? packEnergyNote;
  final _LabelMacroShare? macroShare;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      key: const Key('scan_label_energy_hero'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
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
              stops: [0.0, 0.55, 1.0],
              colors: [
                AppColors.botanicalHeroMid,
                AppColors.botanicalDepth,
                AppColors.primaryDark,
              ],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _LabelHeroContourPainter()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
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
                            eyebrow,
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFEBF8C6),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                          ),
                          child: Text(
                            basisLabel,
                            style: const TextStyle(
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
                      energyDisplay,
                      style: textTheme.headlineMedium?.copyWith(
                        fontSize: hasNumericEnergy ? 33 : 21,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: hasNumericEnergy ? -0.9 : -0.25,
                        height: 1.15,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (printedEnergyNote != null || packEnergyNote != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (printedEnergyNote case final note?)
                              Text(
                                note,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFEAF7F0),
                                ),
                              ),
                            if (packEnergyNote case final note?) ...[
                              if (printedEnergyNote != null) const SizedBox(height: 3),
                              Text(
                                note,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFEAF7F0),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (macroShare case final share?) ...[
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: SizedBox(
                          height: 6,
                          child: Row(
                            children: [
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
                        children: [
                          _LabelHeroDot(
                            color: AppColors.freshLime,
                            text: 'Karbo ${share.carbPercent}%',
                          ),
                          _LabelHeroDot(
                            color: AppColors.lightMintCtaStart,
                            text: 'Protein ${share.proteinPercent}%',
                          ),
                          _LabelHeroDot(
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

class _LabelHeroDot extends StatelessWidget {
  const _LabelHeroDot({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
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

final class _LabelHeroContourPainter extends CustomPainter {
  const _LabelHeroContourPainter();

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

class _LabelMacroCard extends StatelessWidget {
  const _LabelMacroCard({
    required this.iconKind,
    required this.label,
    required this.value,
    required this.recorded,
    required this.iconBg,
    required this.iconStroke,
    required this.iconFill,
    required this.accentColor,
    this.referenceNote,
  });

  final ScanNutritionIconKind iconKind;
  final String label;
  final String value;
  final bool recorded;
  final Color iconBg;
  final Color iconStroke;
  final Color iconFill;
  final Color accentColor;
  final String? referenceNote;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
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
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                      fontFeatures: const [FontFeature.tabularFigures()],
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
              if (referenceNote case final note?) ...[
                const SizedBox(height: 3),
                Text(
                  note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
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

class _LabelCompanionCard extends StatelessWidget {
  const _LabelCompanionCard({
    required this.iconKind,
    required this.label,
    required this.value,
    required this.recorded,
    required this.iconBg,
    required this.iconStroke,
    required this.iconFill,
    this.referenceNote,
  });

  final ScanNutritionIconKind iconKind;
  final String label;
  final String value;
  final bool recorded;
  final Color iconBg;
  final Color iconStroke;
  final Color iconFill;
  final String? referenceNote;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              children: [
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
                          fontFeatures: const [FontFeature.tabularFigures()],
                        )
                      : textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                ),
                if (referenceNote case final note?) ...[
                  const SizedBox(height: 3),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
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

class _LabelReviewForm extends StatefulWidget {
  const _LabelReviewForm({
    required this.analysis,
    required this.edited,
    required this.startingServings,
    required this.category,
    required this.description,
  });

  final LabelPhotoAnalysis analysis;
  final LabelScanInput? edited;
  final String startingServings;
  final String? category;
  final String description;

  @override
  State<_LabelReviewForm> createState() => _LabelReviewFormState();
}

class _LabelReviewFormState extends State<_LabelReviewForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.edited?.productName ?? widget.analysis.productName,
  );
  late final _serving = TextEditingController(
    text: widget.edited?.servingAmount ?? widget.analysis.servingAmount,
  );
  late final _pack = TextEditingController(
    text: widget.edited?.packageServings ?? widget.analysis.packageServings,
  );
  late final _consumed = TextEditingController(
    text: widget.edited?.consumedServings ?? widget.startingServings,
  );
  late final _description = TextEditingController(
    text: widget.edited == null ? widget.description : widget.edited!.description,
  );
  late String? _category = widget.edited == null
      ? widget.category ?? widget.analysis.category
      : widget.edited!.category;
  late final _amounts = {
    for (final key in _nutrients.keys)
      key: TextEditingController(
        text: (widget.edited?.nutrients ?? widget.analysis.nutrients)[key],
      ),
  };
  late String? _basis = widget.edited?.basis ?? widget.analysis.basis;
  late String? _unit = widget.edited?.servingUnit ?? widget.analysis.servingUnit;
  String? _error;

  String _value(TextEditingController controller) => controller.text.trim().replaceAll(',', '.');

  @override
  void dispose() {
    for (final controller in [
      _name,
      _serving,
      _pack,
      _consumed,
      _description,
      ..._amounts.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_form.currentState?.validate() != true) return;
    final values = {
      for (final entry in _amounts.entries)
        if (_value(entry.value).isNotEmpty) entry.key: _value(entry.value),
    };
    final basis = _basis;
    final unit = _unit;
    if (basis == null || unit == null) return;
    if (basis != 'serving' && basis != '100$unit') {
      setState(() => _error = 'Satuan takaran saji harus sesuai dengan dasar angka di label.');
      return;
    }
    if (values.isEmpty) {
      setState(() => _error = 'Isi setidaknya satu angka gizi yang bisa kamu baca di kemasan.');
      return;
    }
    Navigator.pop(
      context,
      LabelScanInput(
        productName: _name.text.trim().isEmpty ? 'Produk kemasan' : _name.text.trim(),
        category: _category,
        description: _description.text.trim().isEmpty ? null : _description.text.trim(),
        basis: basis,
        servingAmount: _value(_serving),
        servingUnit: unit,
        packageServings: _value(_pack).isEmpty ? null : _value(_pack),
        consumedServings: _value(_consumed),
        nutrients: values,
      ),
    );
  }

  Widget _numberField(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool positive = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      decoration: _labelInputDecoration(labelText: label),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (_) {
        final value = _value(controller);
        if (value.isEmpty && !required) return null;
        if (!_labelDecimal.hasMatch(value) || (positive && double.parse(value) <= 0)) {
          return 'Masukkan angka yang sesuai dengan label.';
        }
        return null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .9,
        child: Form(
          key: _form,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            children: [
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
                'Periksa label dan porsi',
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textInk,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Biarkan kolom kosong jika angkanya tidak terbaca.',
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Informasi produk & takaran',
                style: textTheme.labelLarge?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.actionGreen,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _name,
                maxLength: 120,
                decoration: _labelInputDecoration(labelText: 'Nama produk'),
              ),
              const SizedBox(height: 8),
              _CategoryField(initial: _category, onChanged: (value) => _category = value),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLength: 300,
                maxLines: 2,
                decoration: _labelInputDecoration(labelText: 'Deskripsi tambahan (opsional)'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _basis,
                decoration: _labelInputDecoration(labelText: 'Dasar angka di label'),
                items: [
                  for (final entry in _basisLabels.entries)
                    DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                ],
                onChanged: (value) => _basis = value,
                validator: (value) => value == null ? 'Pilih dasar angka pada label.' : null,
              ),
              const SizedBox(height: 12),
              _numberField(_serving, 'Takaran 1 sajian', required: true, positive: true),
              DropdownButtonFormField<String>(
                initialValue: _unit,
                decoration: _labelInputDecoration(labelText: 'Satuan takaran saji'),
                items: const [
                  DropdownMenuItem(value: 'g', child: Text('Gram (g)')),
                  DropdownMenuItem(value: 'ml', child: Text('Mililiter (ml)')),
                ],
                onChanged: (value) => _unit = value,
                validator: (value) => value == null ? 'Pilih satuan takaran saji.' : null,
              ),
              const SizedBox(height: 12),
              _numberField(_pack, 'Sajian per kemasan', positive: true),
              _numberField(_consumed, 'Jumlah sajian yang dimakan', required: true, positive: true),
              const SizedBox(height: 8),
              Text(
                'Angka nilai gizi pada kemasan',
                style: textTheme.labelLarge?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.actionGreen,
                ),
              ),
              const SizedBox(height: 10),
              for (final entry in _nutrients.entries)
                _numberField(_amounts[entry.key]!, '${entry.value.$1} (${entry.value.$2})'),
              if (_error != null) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.dangerBorder),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dangerInk,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppGradients.forestCta,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Simpan koreksi'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServingStepButton extends StatelessWidget {
  const _ServingStepButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? AppColors.mintControlFill : AppColors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: enabled ? AppColors.borderStrong : AppColors.borderSubtle,
          ),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 48,
            height: 52,
            child: Icon(
              icon,
              size: 22,
              color: enabled ? AppColors.primaryGreen : AppColors.otpDotMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _ServingPresetTile extends StatelessWidget {
  const _ServingPresetTile({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : AppColors.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.2,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textInk,
          ),
        ),
      ),
    );
  }
}

class _LabelCategoryTile extends StatelessWidget {
  const _LabelCategoryTile({
    required this.label,
    required this.iconKind,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final ScanNutritionIconKind iconKind;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.softMint : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.borderSubtle,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryGreen : AppColors.limeMist,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: ScanNutritionIcon(
                  kind: iconKind,
                  size: 18,
                  strokeColor: selected ? Colors.white : AppColors.actionGreen,
                  fillColor: selected
                      ? AppColors.freshLime.withValues(alpha: 0.45)
                      : AppColors.flexDuoFill,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.8,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? AppColors.wordmarkForest : AppColors.textInk,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({this.initial, this.onChanged});

  final String? initial;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: _categoryLabels.containsKey(initial) ? initial : '',
    isExpanded: true,
    decoration: _labelInputDecoration(labelText: 'Kategori produk'),
    items: [
      const DropdownMenuItem(value: '', child: Text('Belum dipilih')),
      for (final entry in _categoryLabels.entries)
        DropdownMenuItem(value: entry.key, child: Text(entry.value)),
    ],
    onChanged: onChanged == null ? null : (value) => onChanged!(value == '' ? null : value),
  );
}
