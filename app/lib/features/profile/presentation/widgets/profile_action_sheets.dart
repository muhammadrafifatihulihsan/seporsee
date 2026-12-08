import 'package:flutter/material.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/user_profile.dart';

/// Membuka lembar modal untuk mengubah nama panggilan pengguna.
Future<void> showEditProfileSheet({
  required BuildContext context,
  required UserProfile profile,
  required Future<AppException?> Function(String displayName) onSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _EditProfileSheet(
      initialName: profile.displayName,
      email: profile.email,
      onSave: onSave,
    ),
  );
}

/// Membuka lembar modal untuk mengelola daftar alergi makanan pengguna.
Future<void> showManageAllergiesSheet({
  required BuildContext context,
  required UserProfile profile,
  required Future<AppException?> Function({
    required AllergySelectionStatus status,
    required List<String> allergies,
  })
  onSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _ManageAllergiesSheet(
      initialStatus: profile.allergyStatus,
      initialAllergies: profile.allergies,
      onSave: onSave,
    ),
  );
}

/// Membuka lembar modal untuk mengubah fokus gizi, gaya penjelasan AI, dan ringkasan Beranda.
Future<void> showEditPreferencesSheet({
  required BuildContext context,
  required UserProfile profile,
  required Future<AppException?> Function({
    required List<NutritionFocus> focuses,
    required ExplanationStyle explanationStyle,
    required bool showHomeSummary,
  })
  onSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _EditPreferencesSheet(
      initialFocuses: profile.focuses,
      initialStyle: profile.explanationStyle,
      initialShowHomeSummary: profile.showHomeSummary,
      onSave: onSave,
    ),
  );
}

/// Membuka lembar dokumen Syarat & Ketentuan serta Kebijakan Privasi (Desain 06).
Future<void> showLegalDocumentsSheet({
  required BuildContext context,
  required String effectiveDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _LegalDocumentsSheet(effectiveDate: effectiveDate),
  );
}

/// Membuka lembar pengelolaan foto dan data tersimpan sesuai kebijakan retensi 10 hari.
Future<void> showManageStorageSheet({
  required BuildContext context,
  required UserProfile profile,
  required Future<AppException?> Function() onClearCache,
  Future<AppException?> Function()? onDeleteServerMedia,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _ManageStorageSheet(
      profile: profile,
      onClearCache: onClearCache,
      onDeleteServerMedia: onDeleteServerMedia,
    ),
  );
}

/// Menampilkan dialog konfirmasi keluar dari akun pada perangkat ini.
Future<bool> showSignOutConfirmDialog({
  required BuildContext context,
  required Future<AppException?> Function() onConfirm,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => _ConfirmActionDialog(
      title: 'Keluar dari akun?',
      description:
          'Sesi aktif di perangkat ini akan diakhiri dan salinan data lokal disembunyikan '
          'dari akun lain. Anda tetap dapat masuk kembali kapan saja.',
      confirmLabel: 'Keluar',
      isDestructive: false,
      onConfirm: onConfirm,
    ),
  );
  return confirmed ?? false;
}

/// Menjalankan alur dua langkah untuk meninjau dampak dan mengonfirmasi hapus akun.
Future<bool> showDeleteAccountFlow({
  required BuildContext context,
  required Future<AppException?> Function(String confirmationPhrase, {String? password})
  onConfirmDelete,
  bool requiresPassword = false,
}) async {
  final proceedToFinalStep = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Tinjau penghapusan akun & data'),
      content: const SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Tindakan ini bersifat permanen. Setelah konfirmasi akhir, data berikut akan dihapus:',
            ),
            SizedBox(height: 12),
            Text('• Identitas akun dan preferensi profil Anda'),
            SizedBox(height: 4),
            Text('• Daftar alergi makanan dan riwayat jurnal tersimpan'),
            SizedBox(height: 4),
            Text('• Foto pindai di server maupun cache privat perangkat'),
            SizedBox(height: 12),
            Text(
              'Jika Anda membatalkan sebelum langkah akhir, seluruh akun dan data tetap aman.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.dangerSoft,
            foregroundColor: AppColors.dangerInk,
          ),
          child: const Text('Lanjutkan'),
        ),
      ],
    ),
  );

  if (proceedToFinalStep != true || !context.mounted) {
    return false;
  }

  final deleted = await showDialog<bool>(
    context: context,
    builder: (context) => _FinalDeleteAccountDialog(
      requiresPassword: requiresPassword,
      onConfirmDelete: onConfirmDelete,
    ),
  );
  return deleted ?? false;
}

final class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.initialName,
    required this.email,
    required this.onSave,
  });

  final String initialName;
  final String email;
  final Future<AppException?> Function(String displayName) onSave;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

final class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameController;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final error = await widget.onSave(_nameController.text);
    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _isSaving = false;
        _errorMessage = error.message;
      });
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Edit Profil',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Email akun (${widget.email}) bersifat tetap untuk sesi saat ini.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              enabled: !_isSaving,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Nama panggilan',
                hintText: 'Masukkan nama panggilan',
                errorText: _errorMessage,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _isSaving ? null : _submit,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final class _ManageAllergiesSheet extends StatefulWidget {
  const _ManageAllergiesSheet({
    required this.initialStatus,
    required this.initialAllergies,
    required this.onSave,
  });

  final AllergySelectionStatus initialStatus;
  final List<String> initialAllergies;
  final Future<AppException?> Function({
    required AllergySelectionStatus status,
    required List<String> allergies,
  })
  onSave;

  @override
  State<_ManageAllergiesSheet> createState() => _ManageAllergiesSheetState();
}

final class _ManageAllergiesSheetState extends State<_ManageAllergiesSheet> {
  final TextEditingController _customController = TextEditingController();
  late bool _noneReported;
  late List<String> _selectedAllergies;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _noneReported = widget.initialStatus == AllergySelectionStatus.noneReported;
    _selectedAllergies = List<String>.from(widget.initialAllergies);
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  bool _containsCaseInsensitive(String value) {
    final target = value.toLowerCase();
    return _selectedAllergies.any((item) => item.toLowerCase() == target);
  }

  void _toggleNoneReported() {
    setState(() {
      _noneReported = !_noneReported;
      if (_noneReported) {
        _selectedAllergies.clear();
      }
      _errorMessage = null;
    });
  }

  void _toggleAllergen(String allergen) {
    setState(() {
      _noneReported = false;
      final lower = allergen.toLowerCase();
      final existingIndex = _selectedAllergies.indexWhere(
        (item) => item.toLowerCase() == lower,
      );
      if (existingIndex >= 0) {
        _selectedAllergies.removeAt(existingIndex);
      } else {
        _selectedAllergies.add(allergen);
      }
      _errorMessage = null;
    });
  }

  void _addCustomAllergen() {
    final value = _customController.text.trim();
    if (value.isEmpty) {
      return;
    }
    if (value.length > 40) {
      setState(() {
        _errorMessage = 'Nama bahan alergi maksimal 40 karakter.';
      });
      return;
    }
    setState(() {
      _noneReported = false;
      if (!_containsCaseInsensitive(value)) {
        _selectedAllergies.add(value);
      }
      _customController.clear();
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (_isSaving) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final status = _noneReported
        ? AllergySelectionStatus.noneReported
        : (_selectedAllergies.isEmpty
              ? AllergySelectionStatus.unanswered
              : AllergySelectionStatus.hasAllergies);

    final error = await widget.onSave(
      status: status,
      allergies: _selectedAllergies,
    );
    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _isSaving = false;
        _errorMessage = error.message;
      });
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final customAllergies = _selectedAllergies
        .where(
          (item) => !UserProfile.standardAllergenOptions.any(
            (std) => std.toLowerCase() == item.toLowerCase(),
          ),
        )
        .toList(growable: false);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Kelola Alergi Makanan',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Asisten AI akan memberi tanda jika ada bahan pemicu saat memberi saran makanan.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      FilterChip(
                        label: const Text('Tidak ada'),
                        selected: _noneReported,
                        onSelected: _isSaving ? null : (_) => _toggleNoneReported(),
                      ),
                      for (final option in UserProfile.standardAllergenOptions)
                        FilterChip(
                          label: Text(option),
                          selected: !_noneReported && _containsCaseInsensitive(option),
                          onSelected: _isSaving ? null : (_) => _toggleAllergen(option),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _customController,
                          enabled: !_isSaving,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _addCustomAllergen(),
                          decoration: InputDecoration(
                            labelText: 'Tambah alergi lainnya',
                            hintText: 'Ketik bahan alergi...',
                            errorText: _errorMessage,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 56,
                        child: OutlinedButton(
                          onPressed: _isSaving ? null : _addCustomAllergen,
                          child: const Text('+ Tambah'),
                        ),
                      ),
                    ],
                  ),
                  if (customAllergies.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final custom in customAllergies)
                          InputChip(
                            label: Text(custom),
                            backgroundColor: AppColors.dangerSoft,
                            labelStyle: const TextStyle(
                              color: AppColors.dangerInk,
                              fontWeight: FontWeight.w600,
                            ),
                            onDeleted: _isSaving ? null : () => _toggleAllergen(custom),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.limeMist,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Text(
                      'Tetap cek bahan secara langsung: foto tidak selalu mendeteksi bumbu '
                      'atau bahan tersembunyi di dalam makanan.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _EditPreferencesSheet extends StatefulWidget {
  const _EditPreferencesSheet({
    required this.initialFocuses,
    required this.initialStyle,
    required this.initialShowHomeSummary,
    required this.onSave,
  });

  final List<NutritionFocus> initialFocuses;
  final ExplanationStyle initialStyle;
  final bool initialShowHomeSummary;
  final Future<AppException?> Function({
    required List<NutritionFocus> focuses,
    required ExplanationStyle explanationStyle,
    required bool showHomeSummary,
  })
  onSave;

  @override
  State<_EditPreferencesSheet> createState() => _EditPreferencesSheetState();
}

final class _EditPreferencesSheetState extends State<_EditPreferencesSheet> {
  late List<NutritionFocus> _focuses;
  late ExplanationStyle _style;
  late bool _showHomeSummary;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _focuses = List<NutritionFocus>.from(widget.initialFocuses);
    _style = widget.initialStyle;
    _showHomeSummary = widget.initialShowHomeSummary;
  }

  void _toggleFocus(NutritionFocus focus) {
    setState(() {
      if (_focuses.contains(focus)) {
        _focuses.remove(focus);
      } else {
        _focuses.add(focus);
      }
    });
  }

  Future<void> _submit() async {
    if (_isSaving) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final error = await widget.onSave(
      focuses: _focuses,
      explanationStyle: _style,
      showHomeSummary: _showHomeSummary,
    );
    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _isSaving = false;
        _errorMessage = error.message;
      });
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Ubah Preferensi Saya', style: textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Pilih satu atau lebih fokus agar beranda dan jawaban Asisten AI langsung relevan.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('Fokus gizi', style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final focus in NutritionFocus.values)
                    CheckboxListTile(
                      value: _focuses.contains(focus),
                      onChanged: _isSaving ? null : (_) => _toggleFocus(focus),
                      contentPadding: EdgeInsets.zero,
                      title: Text(focus.title),
                      subtitle: Text(focus.subtitle),
                    ),
                  const Divider(height: 24),
                  Text('Gaya penjelasan Asisten AI', style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  RadioGroup<ExplanationStyle>(
                    groupValue: _style,
                    onChanged: (value) {
                      if (!_isSaving && value != null) {
                        setState(() => _style = value);
                      }
                    },
                    child: Column(
                      children: <Widget>[
                        for (final style in const <ExplanationStyle>[
                          ExplanationStyle.concise,
                          ExplanationStyle.detailed,
                        ])
                          RadioListTile<ExplanationStyle>(
                            value: style,
                            enabled: !_isSaving,
                            contentPadding: EdgeInsets.zero,
                            title: Text(style.title),
                            subtitle: Text(style.subtitle),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 24),
                  SwitchListTile(
                    value: _showHomeSummary,
                    onChanged: _isSaving
                        ? null
                        : (value) => setState(() => _showHomeSummary = value),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Aktifkan ringkasan di Beranda'),
                    subtitle: const Text(
                      'Tampilkan perkiraan kalori harian tanpa target ketat. '
                      'Riwayat jurnal tetap tersimpan saat dimatikan.',
                    ),
                  ),
                  if (_errorMessage != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _LegalDocumentsSheet extends StatelessWidget {
  const _LegalDocumentsSheet({required this.effectiveDate});

  final String effectiveDate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Ketentuan & Privasi', style: textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        'Berlaku sejak $effectiveDate',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                Text('Syarat & Ketentuan', style: textTheme.titleMedium),
                const SizedBox(height: 10),
                const _LegalSectionTile(
                  number: '01',
                  title: 'Edukasi gizi, bukan saran medis',
                  body:
                      'Informasi dari pindai dan Asisten AI bersifat edukatif, bukan diagnosis '
                      'medis maupun saran dokter.',
                ),
                const _LegalSectionTile(
                  number: '02',
                  title: 'Estimasi foto & periksa ulang label',
                  body:
                      'Nilai gizi dari foto adalah perkiraan. Periksa kembali porsi dan hasil '
                      'baca label kemasan sebelum disimpan.',
                ),
                const _LegalSectionTile(
                  number: '03',
                  title: 'Batas alergi & penggunaan akun',
                  body:
                      'Foto tidak menjamin bebas alergen tersembunyi. Jaga kerahasiaan akun '
                      'serta gunakan layanan dengan bijak.',
                ),
                const SizedBox(height: 20),
                Text('Kebijakan Privasi', style: textTheme.titleMedium),
                const SizedBox(height: 10),
                const _LegalSectionTile(
                  number: '01',
                  title: 'Data yang kami kumpulkan',
                  body:
                      'Nama, email, foto makanan yang dipindai, riwayat makan, serta preferensi '
                      '& daftar alergi yang kamu pilih sendiri.',
                ),
                const _LegalSectionTile(
                  number: '02',
                  title: 'Cara data dipakai & dilindungi',
                  body:
                      'Data dipakai untuk menampilkan hasil pindai & saran AI. Audio hanya '
                      'diproses sementara dan tidak disimpan.',
                ),
                const _LegalSectionTile(
                  number: '03',
                  title: 'Hak akses, ubah & hapus penuh',
                  body:
                      'Kamu berhak melihat, mengubah, atau menghapus foto, riwayat, alergi, '
                      'dan seluruh akun kapan saja di Profil.',
                ),
                const SizedBox(height: 12),
                Text(
                  'Penggunaan layanan tunduk pada hukum Indonesia.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _LegalSectionTile extends StatelessWidget {
  const _LegalSectionTile({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.softMint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              number,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.actionGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(body, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _ManageStorageSheet extends StatefulWidget {
  const _ManageStorageSheet({
    required this.profile,
    required this.onClearCache,
    this.onDeleteServerMedia,
  });

  final UserProfile profile;
  final Future<AppException?> Function() onClearCache;
  final Future<AppException?> Function()? onDeleteServerMedia;

  @override
  State<_ManageStorageSheet> createState() => _ManageStorageSheetState();
}

final class _ManageStorageSheetState extends State<_ManageStorageSheet> {
  bool _isClearing = false;
  String? _statusMessage;

  Future<void> _handleClearCache() async {
    if (_isClearing) {
      return;
    }
    setState(() {
      _isClearing = true;
      _statusMessage = null;
    });
    final error = await widget.onClearCache();
    if (!mounted) {
      return;
    }
    if (error != null) {
      setState(() {
        _isClearing = false;
        _statusMessage = error.message;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _handleDeleteServerMedia() async {
    final handler = widget.onDeleteServerMedia;
    if (_isClearing || handler == null) {
      return;
    }
    setState(() {
      _isClearing = true;
      _statusMessage = null;
    });
    final error = await handler();
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isClearing = false;
        _statusMessage = error.message;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasLocalPhotos = widget.profile.localPhotoCacheCount > 0;
    final summary = widget.profile.dataSummary;
    final hasServerPhotos = (summary?.activeMediaCount ?? 0) > 0;
    final formattedMb = widget.profile.localPhotoCacheMb.toStringAsFixed(1).replaceAll('.', ',');

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Kelola foto & data tersimpan', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Foto jurnal pada server otomatis berakhir ${widget.profile.serverRetentionDays} '
            'hari setelah disimpan. Catatan gizi dan hasil analisis tetap tersedia selama '
            'tidak dihapus.',
            style: textTheme.bodyMedium,
          ),
          if (summary != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Ringkasan data akun di server', style: textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(
                    '${summary.journalEntryCount} entri jurnal · '
                    '${summary.activeMediaCount} foto aktif · '
                    '${summary.conversationCount} percakapan AI',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.limeMist,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Salinan foto privat di perangkat', style: textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  hasLocalPhotos
                      ? '${widget.profile.localPhotoCacheCount} foto tersimpan ($formattedMb MB)'
                      : 'Tidak ada cache foto lokal tersimpan.',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          if (_statusMessage != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _statusMessage!,
              style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
            ),
          ],
          const SizedBox(height: 18),
          if (hasServerPhotos && widget.onDeleteServerMedia != null) ...<Widget>[
            OutlinedButton(
              onPressed: _isClearing ? null : _handleDeleteServerMedia,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.dangerInk,
                side: const BorderSide(color: AppColors.dangerSoft),
              ),
              child: const Text('Hapus semua foto di server'),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: _isClearing ? null : () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ),
              if (hasLocalPhotos) ...<Widget>[
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _isClearing ? null : _handleClearCache,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.dangerSoft,
                      foregroundColor: AppColors.dangerInk,
                    ),
                    child: const Text('Hapus Cache Foto'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

final class _ConfirmActionDialog extends StatefulWidget {
  const _ConfirmActionDialog({
    required this.title,
    required this.description,
    required this.confirmLabel,
    required this.isDestructive,
    required this.onConfirm,
  });

  final String title;
  final String description;
  final String confirmLabel;
  final bool isDestructive;
  final Future<AppException?> Function() onConfirm;

  @override
  State<_ConfirmActionDialog> createState() => _ConfirmActionDialogState();
}

final class _ConfirmActionDialogState extends State<_ConfirmActionDialog> {
  bool _isSubmitting = false;
  String? _errorMessage;

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final error = await widget.onConfirm();
    if (!mounted) {
      return;
    }
    if (error != null) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = error.message;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(widget.description),
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: const TextStyle(color: AppColors.danger, fontSize: 13),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          autofocus: true,
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          style: widget.isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: AppColors.surface,
                )
              : null,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

final class _FinalDeleteAccountDialog extends StatefulWidget {
  const _FinalDeleteAccountDialog({
    required this.onConfirmDelete,
    this.requiresPassword = false,
  });

  final Future<AppException?> Function(String confirmationPhrase, {String? password})
  onConfirmDelete;
  final bool requiresPassword;

  @override
  State<_FinalDeleteAccountDialog> createState() => _FinalDeleteAccountDialogState();
}

final class _FinalDeleteAccountDialogState extends State<_FinalDeleteAccountDialog> {
  final TextEditingController _phraseController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _phraseController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final error = await widget.onConfirmDelete(
      _phraseController.text,
      password: widget.requiresPassword ? _passwordController.text : null,
    );
    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = error.message;
      });
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Konfirmasi akhir hapus akun'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Ketik HAPUS AKUN di bawah ini untuk memverifikasi penghapusan permanen akun dan '
              'seluruh data Anda.',
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('delete_account_phrase_field'),
              controller: _phraseController,
              enabled: !_isSubmitting,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Konfirmasi penghapusan',
                hintText: 'Ketik HAPUS AKUN',
                errorText: widget.requiresPassword ? null : _errorMessage,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (widget.requiresPassword) ...<Widget>[
              const SizedBox(height: 12),
              TextField(
                key: const Key('delete_account_password_field'),
                controller: _passwordController,
                enabled: !_isSubmitting,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Kata sandi akun',
                  hintText: 'Masukkan kata sandi saat ini',
                  errorText: _errorMessage,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          autofocus: true,
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.surface,
          ),
          child: const Text('Hapus Akun'),
        ),
      ],
    );
  }
}
