import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/flex_duo_icons.dart';

/// Kolom masukan teks bergaya kartu Alabaster lembut dengan ikon Flex Duo.
final class AuthTextField extends StatelessWidget {
  /// Membuat widget [AuthTextField] dengan label, ikon awal, dan dukungan validasi.
  const AuthTextField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hintText,
    required this.leadingIcon,
    this.helperText,
    this.errorText,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.suffixIcon,
    this.compact = false,
    this.onChanged,
    this.onSubmitted,
  });

  /// Kunci opsional untuk [TextField] bagian dalam.
  final Key? fieldKey;

  /// Kontroler nilai teks masukan.
  final TextEditingController controller;

  /// Node fokus untuk pengelolaan urutan Tab dan papan ketik.
  final FocusNode focusNode;

  /// Label terlihat di atas kolom masukan.
  final String label;

  /// Petunjuk singkat ketika kolom masih kosong.
  final String hintText;

  /// Ikon Flex Duo di sisi kiri kolom masukan.
  final FlexDuoIconKind leadingIcon;

  /// Keterangan kebijakan tambahan di bawah kolom masukan.
  final String? helperText;

  /// Pesan kesalahan validasi di dekat kolom masukan terkait.
  final String? errorText;

  /// Menyembunyikan karakter masukan ketika aktif (untuk kata sandi).
  final bool obscureText;

  /// Jenis papan ketik perangkat yang dibuka saat fokus.
  final TextInputType keyboardType;

  /// Aksi tombol selesai/berikutnya pada papan ketik.
  final TextInputAction textInputAction;

  /// Petunjuk pengisian otomatis sistem operasi.
  final Iterable<String>? autofillHints;

  /// Aturan kapitalisasi huruf otomatis.
  final TextCapitalization textCapitalization;

  /// Widget aksi opsional di sisi kanan dalam kolom (misal tombol lihat sandi).
  final Widget? suffixIcon;

  /// Mode padat untuk menjaga seluruh formulir daftar tetap muat dalam satu layar.
  final bool compact;

  /// Callback ketika nilai teks berubah.
  final ValueChanged<String>? onChanged;

  /// Callback ketika pengguna menekan tombol aksi pada papan ketik.
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null && errorText!.isNotEmpty;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: hasError ? AppColors.danger : AppColors.borderStrong,
        width: 1,
      ),
    );

    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: hasError ? AppColors.danger : AppColors.primaryGreen,
        width: 1.5,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textInk,
            ),
          ),
        ),
        SizedBox(height: compact ? 5 : 8),
        TextField(
          key: fieldKey,
          controller: controller,
          focusNode: focusNode,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          textCapitalization: textCapitalization,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textInk,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted.withValues(alpha: 0.72),
            ),
            filled: true,
            fillColor: AppColors.canvas,
            isDense: true,
            constraints: BoxConstraints(minHeight: compact ? 46 : 50),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: compact ? 12 : 14,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 14, right: 10),
              child: Center(
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: FlexDuoIcon(
                  kind: leadingIcon,
                  size: 22,
                ),
              ),
            ),
            prefixIconConstraints: BoxConstraints(
              minWidth: 46,
              minHeight: compact ? 44 : 48,
            ),
            suffixIcon: suffixIcon,
            border: border,
            enabledBorder: border,
            focusedBorder: focusedBorder,
            errorBorder: border,
            focusedErrorBorder: focusedBorder,
          ),
        ),
        if (hasError) ...<Widget>[
          SizedBox(height: compact ? 4 : 6),
          Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Text(
              errorText!,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.danger,
              ),
            ),
          ),
        ] else if (helperText != null && helperText!.isNotEmpty) ...<Widget>[
          SizedBox(height: compact ? 4 : 6),
          Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Text(
              helperText!,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
