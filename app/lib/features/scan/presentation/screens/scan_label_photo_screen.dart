import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_feedback.dart';
import '../../../history/domain/entities/journal_entry.dart';
import '../../domain/entities/scan_models.dart';
import '../providers/scan_providers.dart';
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
final _number = NumberFormat.decimalPatternDigits(locale: 'id_ID', decimalDigits: 3)
  ..minimumFractionDigits = 0;
String _display(String number) => _number.format(double.parse(number));

/// Reviews a real packaged-product photo before explicitly sending it for analysis.
class ScanLabelPhotoScreen extends ConsumerStatefulWidget {
  /// Opens a label photo that passed the local check.
  const ScanLabelPhotoScreen({required this.photo, super.key});

  /// Normalized photo selected from the camera or gallery.
  final ScanCapturedPhoto photo;

  @override
  ConsumerState<ScanLabelPhotoScreen> createState() => _ScanLabelPhotoScreenState();
}

class _ScanLabelPhotoScreenState extends ConsumerState<ScanLabelPhotoScreen> {
  LabelPhotoAnalysis? _analysis;
  LabelScanInput? _edited;
  String? _mediaId;
  String? _error;
  bool _busy = false;

  Future<void> _analyze() async {
    if (_busy) return;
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
      builder: (_) => _LabelReviewForm(analysis: _analysis!, edited: _edited),
    );
    if (edited != null && mounted) setState(() => _edited = edited);
  }

  Future<void> _confirm({required bool askAssistant}) async {
    if (_busy) return;
    if (_edited == null) await _review();
    if (!mounted || _edited == null) return;
    setState(() => _busy = true);
    try {
      final workflow = ref.read(scanWorkflowProvider.notifier);
      if (askAssistant) {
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
          children: [
            for (final type in JournalMealType.values)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, type),
                child: Text(type.label),
              ),
          ],
        ),
      );
      if (!mounted || mealType == null) return;
      final result = await workflow.saveActiveLabelToJournal(label: _edited!, mealType: mealType);
      if (!mounted) return;
      showSeporseeToast(context, switch (result) {
        Success<JournalEntry>(:final value) => '${value.title} ditambahkan ke Jurnal.',
        Failure<JournalEntry>(:final exception) => exception.message,
      });
    } finally {
      if (mounted) setState(() => _busy = false);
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
    final energy = double.tryParse(values['energyKcal'] ?? '');
    final packCount = double.tryParse(pack ?? '');
    final packEnergy = switch (basis) {
      'serving' when energy != null && packCount != null => energy * packCount,
      '100g' || '100ml'
          when energy != null && packCount != null && serving != null && basis == '100$unit' =>
        energy * packCount * double.parse(serving) / 100,
      _ => null,
    };
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: AppBar(title: const Text('Label gizi kemasan')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, SeporseeBottomNavBar.scrollBottomPadding(context)),
        children: [
          Card(
            color: AppColors.surface,
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(widget.photo.bytes, width: 56, height: 56, fit: BoxFit.cover),
              ),
              title: Text(name),
              subtitle: Text(
                analysis == null
                    ? 'Label terdeteksi di foto'
                    : [
                        if (servingKnown) 'Takaran saji ${_display(serving)} $unit',
                        if (pack != null) '${_display(pack)} sajian per kemasan',
                        if (!servingKnown) 'Takaran saji belum terbaca',
                      ].join('\n'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (analysis == null) ...[
            const Text(
              'Kirim foto ini untuk membaca komposisi dan angka gizi yang terlihat pada label.',
            ),
            if (_error != null) Text(_error!, style: theme.bodyMedium),
            const SizedBox(height: 12),
            if (_busy) const LinearProgressIndicator(semanticsLabel: 'Sedang menganalisis label'),
            FilledButton(
              onPressed: _busy ? null : _analyze,
              child: Text(
                _busy
                    ? 'Membaca label…'
                    : _error == null
                    ? 'Analisis label'
                    : 'Coba lagi',
              ),
            ),
          ] else ...[
            Card(
              color: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Informasi nilai gizi', style: theme.titleMedium),
                    Text(_basisLabels[basis] ?? 'Dasar takaran belum terbaca'),
                    if (values.isEmpty) const Text('Angka gizi belum terbaca.'),
                    for (final entry in _nutrients.entries)
                      if (values[entry.key] case final amount?)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(entry.value.$1),
                          trailing: Text('${_display(amount)} ${entry.value.$2}'),
                        ),
                    if (packEnergy != null)
                      Text('Energi satu kemasan sekitar ${_number.format(packEnergy)} kkal.'),
                    if (analysis.ingredients case final ingredients?) ...[
                      const SizedBox(height: 8),
                      Text('Komposisi yang terbaca', style: theme.titleSmall),
                      Text(ingredients),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ScanResultInsight(
              summary: values.isNotEmpty
                  ? 'Sudah ada angka gizi yang bisa kamu cek. Lihat juga takarannya supaya sesuai dengan porsi yang kamu makan.'
                  : analysis.ingredients != null
                  ? 'Komposisinya sudah terbaca. Kamu bisa pakai daftar ini untuk mengenali bahan di produkmu.'
                  : 'Teks labelnya belum cukup jelas untuk dibaca.',
              suggestion: values.isNotEmpty
                  ? 'Cocokkan angkanya dengan kemasan, lalu isi jumlah sajian yang benar-benar kamu makan.'
                  : 'Coba foto tabel nilai gizi dari dekat supaya angka dan satuannya terlihat.',
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _busy ? null : _review,
              child: const Text('Periksa atau koreksi angka'),
            ),
            FilledButton(
              onPressed: _busy ? null : () => _confirm(askAssistant: false),
              child: const Text('Tambahkan ke Jurnal'),
            ),
            TextButton(
              onPressed: _busy ? null : () => _confirm(askAssistant: true),
              child: const Text('Konfirmasi dan Tanya AI'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SeporseeBottomNavBar(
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
}

class _LabelReviewForm extends StatefulWidget {
  const _LabelReviewForm({required this.analysis, required this.edited});

  final LabelPhotoAnalysis analysis;
  final LabelScanInput? edited;

  @override
  State<_LabelReviewForm> createState() => _LabelReviewFormState();
}

class _LabelReviewFormState extends State<_LabelReviewForm> {
  final _form = GlobalKey<FormState>();
  final _decimal = RegExp(r'^(0|[1-9][0-9]{0,3})(\.[0-9]{1,3})?$');
  late final _name = TextEditingController(
    text: widget.edited?.productName ?? widget.analysis.productName,
  );
  late final _serving = TextEditingController(
    text: widget.edited?.servingAmount ?? widget.analysis.servingAmount,
  );
  late final _pack = TextEditingController(
    text: widget.edited?.packageServings ?? widget.analysis.packageServings,
  );
  late final _consumed = TextEditingController(text: widget.edited?.consumedServings ?? '1');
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
    for (final controller in [_name, _serving, _pack, _consumed, ..._amounts.values]) {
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
  }) => TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    validator: (_) {
      final value = _value(controller);
      if (value.isEmpty && !required) return null;
      if (!_decimal.hasMatch(value) || (positive && double.parse(value) <= 0)) {
        return 'Masukkan angka yang sesuai dengan label.';
      }
      return null;
    },
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .9,
        child: Form(
          key: _form,
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
            children: [
              Text('Periksa label dan porsi', style: Theme.of(context).textTheme.titleLarge),
              const Text('Biarkan kolom kosong jika angkanya tidak terbaca.'),
              TextFormField(
                controller: _name,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Nama produk'),
              ),
              DropdownButtonFormField<String>(
                initialValue: _basis,
                decoration: const InputDecoration(labelText: 'Dasar angka di label'),
                items: [
                  for (final entry in _basisLabels.entries)
                    DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                ],
                onChanged: (value) => _basis = value,
                validator: (value) => value == null ? 'Pilih dasar angka pada label.' : null,
              ),
              _numberField(_serving, 'Takaran 1 sajian', required: true, positive: true),
              DropdownButtonFormField<String>(
                initialValue: _unit,
                decoration: const InputDecoration(labelText: 'Satuan takaran saji'),
                items: const [
                  DropdownMenuItem(value: 'g', child: Text('Gram (g)')),
                  DropdownMenuItem(value: 'ml', child: Text('Mililiter (ml)')),
                ],
                onChanged: (value) => _unit = value,
                validator: (value) => value == null ? 'Pilih satuan takaran saji.' : null,
              ),
              _numberField(_pack, 'Sajian per kemasan', positive: true),
              _numberField(_consumed, 'Jumlah sajian yang dimakan', required: true, positive: true),
              for (final entry in _nutrients.entries)
                _numberField(_amounts[entry.key]!, '${entry.value.$1} (${entry.value.$2})'),
              const SizedBox(height: 12),
              if (_error != null) Text(_error!),
              FilledButton(onPressed: _save, child: const Text('Simpan koreksi')),
            ],
          ),
        ),
      ),
    );
  }
}
