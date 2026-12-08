import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/auth_registration.dart';

/// Kolom masukan kode OTP 6 digit bergaya kartu individual untuk layar verifikasi email.
final class OtpCodeInput extends StatefulWidget {
  /// Membuat widget [OtpCodeInput] yang terikat pada [controller] dan [focusNode].
  const OtpCodeInput({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.focusNode,
    required this.semanticLabel,
    this.onChanged,
    this.onCompleted,
    this.hasError = false,
    this.enabled = true,
  });

  /// Key opsional yang diteruskan ke [TextField] dasar untuk kebutuhan pengujian.
  final Key? fieldKey;

  /// Pengendali teks yang menyimpan rangkaian digit OTP secara penuh.
  final TextEditingController controller;

  /// Simpul fokus untuk mengaktifkan papan ketik angka dan sorotan kotak aktif.
  final FocusNode focusNode;

  /// Label aksesibilitas pembaca layar untuk bidang masukan 6 digit.
  final String semanticLabel;

  /// Panggilan balik setiap kali nilai kode berubah.
  final ValueChanged<String>? onChanged;

  /// Panggilan balik ketika tepat 6 digit telah terisi penuh.
  final ValueChanged<String>? onCompleted;

  /// Menandakan apakah batas kotak perlu menampilkan status galat.
  final bool hasError;

  /// Menandakan apakah kolom masukan aktif menerima ketikan.
  final bool enabled;

  @override
  State<OtpCodeInput> createState() => _OtpCodeInputState();
}

final class _OtpCodeInputState extends State<OtpCodeInput> {
  String _lastText = '';

  @override
  void initState() {
    super.initState();
    _lastText = widget.controller.text;
    widget.controller.addListener(_handleControllerChanged);
    widget.focusNode.addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(covariant OtpCodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      _lastText = widget.controller.text;
      widget.controller.addListener(_handleControllerChanged);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_handleFocusChanged);
      widget.focusNode.addListener(_handleFocusChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    widget.focusNode.removeListener(_handleFocusChanged);
    super.dispose();
  }

  void _handleControllerChanged() {
    final currentText = widget.controller.text;
    if (currentText == _lastText) {
      return;
    }
    final previousLength = _lastText.length;
    _lastText = currentText;

    setState(() {});
    widget.onChanged?.call(currentText);
    if (currentText.length == OtpChallengePolicy.codeLength &&
        previousLength != OtpChallengePolicy.codeLength) {
      widget.onCompleted?.call(currentText);
    }
  }

  void _handleFocusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.text;
    final isFocused = widget.focusNode.hasFocus;

    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = constraints.maxWidth < 310 ? 6.0 : 8.0;

        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            IgnorePointer(
              child: ExcludeSemantics(
                child: Row(
                  children: List<Widget>.generate(
                    OtpChallengePolicy.codeLength,
                    (index) {
                      final isFilled = index < code.length;
                      final isActiveCell = isFocused && index == code.length;

                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index == OtpChallengePolicy.codeLength - 1 ? 0 : gap,
                          ),
                          child: _OtpDigitBox(
                            digit: isFilled ? code[index] : null,
                            isFilled: isFilled,
                            isActive: isActiveCell,
                            hasError: widget.hasError,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Semantics(
                label: widget.semanticLabel,
                textField: true,
                child: TextField(
                  key: widget.fieldKey,
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  enabled: widget.enabled,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.oneTimeCode],
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(
                      OtpChallengePolicy.codeLength,
                    ),
                  ],
                  showCursor: false,
                  cursorWidth: 0,
                  cursorColor: Colors.transparent,
                  style: const TextStyle(
                    color: Colors.transparent,
                    fontSize: 1,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    counterText: '',
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

final class _OtpDigitBox extends StatelessWidget {
  const _OtpDigitBox({
    required this.digit,
    required this.isFilled,
    required this.isActive,
    required this.hasError,
  });

  final String? digit;
  final bool isFilled;
  final bool isActive;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor;
    final Color borderColor;
    final double borderWidth;

    if (isFilled) {
      backgroundColor = AppColors.limeMist;
      borderColor = hasError ? AppColors.danger : AppColors.freshMint;
      borderWidth = hasError ? 1.8 : 1.4;
    } else if (isActive) {
      backgroundColor = AppColors.surface;
      borderColor = hasError ? AppColors.danger : AppColors.legalLinkGreen;
      borderWidth = 2;
    } else {
      backgroundColor = AppColors.canvas;
      borderColor = hasError ? AppColors.danger : AppColors.borderStrong;
      borderWidth = 1.2;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: borderColor,
          width: borderWidth,
        ),
      ),
      child: SizedBox(
        height: 58,
        child: Center(
          child: switch ((digit, isActive)) {
            (final String value, _) => FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textInk,
                ),
              ),
            ),
            (null, true) => DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.legalLinkGreen,
                borderRadius: BorderRadius.circular(2),
              ),
              child: const SizedBox(
                width: 2.2,
                height: 22,
              ),
            ),
            (null, false) => const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.otpDotMuted,
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 6,
                height: 6,
              ),
            ),
          },
        ),
      ),
    );
  }
}
