import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../splash/presentation/providers/splash_providers.dart';
import '../../domain/entities/auth_registration.dart';
import '../../domain/validators/auth_form_validator.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_header.dart';
import '../widgets/otp_code_input.dart';

/// Layar verifikasi kode OTP email 6 digit (`04-verifikasi-otp-email`).
final class VerifyEmailOtpScreen extends ConsumerStatefulWidget {
  /// Membuat widget [VerifyEmailOtpScreen] untuk alamat [email] yang sedang diverifikasi.
  const VerifyEmailOtpScreen({
    super.key,
    required this.email,
  });

  /// Alamat email tujuan pengiriman kode OTP 6 digit.
  final String email;

  @override
  ConsumerState<VerifyEmailOtpScreen> createState() => _VerifyEmailOtpScreenState();
}

final class _VerifyEmailOtpScreenState extends ConsumerState<VerifyEmailOtpScreen> {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();

  late String _targetEmail = widget.email.trim();
  Timer? _cooldownTimer;
  int _remainingCooldownSeconds = 0;
  bool _isSubmitting = false;
  bool _isResending = false;
  OtpValidationError? _otpError;
  String? _submissionError;

  @override
  void initState() {
    super.initState();
    final initialSeconds = ref.read(otpResendCooldownSecondsProvider);
    _startCooldown(initialSeconds);
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    final normalizedSeconds = seconds < 0 ? 0 : seconds;
    _remainingCooldownSeconds = normalizedSeconds;
    if (normalizedSeconds == 0) {
      return;
    }

    _cooldownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_remainingCooldownSeconds <= 1) {
          timer.cancel();
          setState(() => _remainingCooldownSeconds = 0);
          return;
        }
        setState(() => _remainingCooldownSeconds -= 1);
      },
    );
  }

  String _formatTimer(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.register);
  }

  Future<void> _submitOtpVerification() async {
    if (_isSubmitting) {
      return;
    }

    final code = _otpController.text;
    final validationError = AuthFormValidator.validateOtp(code);
    if (validationError != null) {
      setState(() {
        _otpError = validationError;
        _submissionError = null;
      });
      return;
    }

    setState(() {
      _otpError = null;
      _submissionError = null;
      _isSubmitting = true;
    });

    final result = await ref
        .read(authRepositoryProvider)
        .verifyEmailOtp(
          email: _targetEmail,
          code: code,
        );

    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<EmailOtpVerificationResult>():
        _cooldownTimer?.cancel();
        setState(() => _isSubmitting = false);
        context.go(AppRoutes.onboardingFocus);
      case Failure<EmailOtpVerificationResult>(:final exception):
        setState(() {
          _isSubmitting = false;
          _submissionError = _formatOtpServerError(exception);
        });
    }
  }

  String _formatOtpServerError(AppException exception) {
    if (exception is ApiException && exception.statusCode == 400) {
      return 'Kode tidak cocok atau sesi verifikasi tidak ditemukan. '
          'Periksa folder Spam, atau jika email ini sudah terdaftar silakan kembali dan pilih Masuk.';
    }
    return exception.message;
  }

  Future<void> _handleResendOtp() async {
    if (_isSubmitting || _isResending || _remainingCooldownSeconds > 0) {
      return;
    }

    setState(() {
      _isResending = true;
      _submissionError = null;
    });

    final result = await ref
        .read(authRepositoryProvider)
        .resendEmailOtp(
          email: _targetEmail,
        );

    if (!mounted) {
      return;
    }

    final l10n = AppLocalizations.of(context);
    switch (result) {
      case Success<EmailOtpDispatchResult>(:final value):
        setState(() {
          _isResending = false;
          _targetEmail = value.email;
        });
        _startCooldown(value.resendCooldownSeconds);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.otpResentFeedback(value.email)),
              behavior: SnackBarBehavior.floating,
            ),
          );
      case Failure<EmailOtpDispatchResult>(:final exception):
        setState(() {
          _isResending = false;
          _submissionError = _formatOtpServerError(exception);
        });
    }
  }

  Future<void> _submitGoogleAlternative() async {
    if (_isSubmitting) {
      return;
    }

    setState(() {
      _submissionError = null;
      _isSubmitting = true;
    });

    final legalDocs = ref.read(currentLegalDocumentsProvider).asData?.value;
    final consent = AuthLegalConsent(
      termsVersion: legalDocs?.terms.version ?? AuthLegalConsent.currentTermsVersion,
      privacyVersion: legalDocs?.privacy.version ?? AuthLegalConsent.currentPrivacyVersion,
      acceptedAt: DateTime.now().toUtc(),
    );

    final result = await ref
        .read(authRepositoryProvider)
        .registerWithGoogle(
          legalConsent: consent,
        );

    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<AuthRegistrationResult>(:final value):
        _cooldownTimer?.cancel();
        setState(() => _isSubmitting = false);
        if (value.onboardingStep == null) ref.invalidate(splashStartupProvider);
        context.go(AppRoutes.forOnboardingStep(value.onboardingStep));
      case Failure<AuthRegistrationResult>(:final exception):
        setState(() {
          _isSubmitting = false;
          _submissionError = exception.message;
        });
    }
  }

  Future<void> _showChangeEmailDialog() async {
    final l10n = AppLocalizations.of(context);
    final updated = await showDialog<EmailOtpDispatchResult>(
      context: context,
      builder: (dialogContext) {
        return _ChangeEmailDialog(
          initialEmail: _targetEmail,
          onSubmit: (newEmail) {
            return ref
                .read(authRepositoryProvider)
                .changePendingEmail(
                  currentEmail: _targetEmail,
                  newEmail: newEmail,
                );
          },
        );
      },
    );

    if (updated == null || !mounted) {
      return;
    }

    setState(() {
      _targetEmail = updated.email;
      _otpError = null;
      _submissionError = null;
    });
    _otpController.clear();
    _startCooldown(updated.resendCooldownSeconds);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.otpEmailChangedFeedback(updated.email)),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String? _resolveOtpError(AppLocalizations l10n) {
    return switch (_otpError) {
      OtpValidationError.empty || OtpValidationError.incomplete => l10n.otpCodeIncompleteError,
      OtpValidationError.invalidFormat => l10n.otpCodeInvalidError,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final inlineOtpError = _resolveOtpError(l10n);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surface,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SingleChildScrollView(
          child: Stack(
            children: <Widget>[
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradients.authHeaderAir,
                  ),
                  child: AuthHeaderBackdropCircles(),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AuthHeader(
                    appName: l10n.appName,
                    backTooltip: l10n.backButtonTooltip,
                    title: l10n.otpTitle,
                    subtitle: l10n.otpSubtitle,
                    onBackPressed: _handleBack,
                  ),
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      border: Border(
                        top: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                _TargetEmailCard(
                                  email: _targetEmail,
                                  changeLabel: l10n.otpChangeEmailAction,
                                  onChangePressed: _isSubmitting ? null : _showChangeEmailDialog,
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  l10n.otpCodeLabel,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textInk,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                OtpCodeInput(
                                  fieldKey: const Key('otp_code_input_field'),
                                  controller: _otpController,
                                  focusNode: _otpFocusNode,
                                  semanticLabel: l10n.otpCodeSemanticLabel,
                                  hasError: inlineOtpError != null || _submissionError != null,
                                  enabled: !_isSubmitting,
                                  onChanged: (_) {
                                    if (_otpError != null || _submissionError != null) {
                                      setState(() {
                                        _otpError = null;
                                        _submissionError = null;
                                      });
                                    }
                                  },
                                ),
                                if (inlineOtpError != null) ...<Widget>[
                                  const SizedBox(height: 8),
                                  Text(
                                    inlineOtpError,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.fontFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ],
                                if (_submissionError != null) ...<Widget>[
                                  const SizedBox(height: 12),
                                  Semantics(
                                    liveRegion: true,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: AppColors.danger.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.danger.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        child: Text(
                                          _submissionError!,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.danger,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                _ResendRow(
                                  prompt: l10n.otpResendPrompt,
                                  countdownText: _isResending
                                      ? l10n.otpResendingStatus
                                      : l10n.otpResendCountdown(
                                          _formatTimer(_remainingCooldownSeconds),
                                        ),
                                  resendActionLabel: l10n.otpResendAction,
                                  canResend:
                                      !_isSubmitting &&
                                      !_isResending &&
                                      _remainingCooldownSeconds == 0,
                                  onResendPressed: _handleResendOtp,
                                ),
                                const SizedBox(height: 24),
                                _OtpNoteBanner(
                                  title: l10n.otpNoteTitle,
                                  body: l10n.otpNoteBody,
                                ),
                                const SizedBox(height: 28),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: _isSubmitting ? null : AppGradients.forestCta,
                                    color: _isSubmitting ? AppColors.borderStrong : null,
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(
                                      color: _isSubmitting
                                          ? AppColors.borderStrong
                                          : AppColors.forestCtaBorder,
                                    ),
                                  ),
                                  child: FilledButton(
                                    onPressed: _isSubmitting ? null : _submitOtpVerification,
                                    style: const ButtonStyle(
                                      backgroundColor: WidgetStatePropertyAll<Color>(
                                        Colors.transparent,
                                      ),
                                      shadowColor: WidgetStatePropertyAll<Color>(
                                        Colors.transparent,
                                      ),
                                      foregroundColor: WidgetStatePropertyAll<Color>(
                                        AppColors.surface,
                                      ),
                                      minimumSize: WidgetStatePropertyAll<Size>(
                                        Size.fromHeight(52),
                                      ),
                                      shape: WidgetStatePropertyAll<OutlinedBorder>(
                                        StadiumBorder(),
                                      ),
                                      padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                        EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 14,
                                        ),
                                      ),
                                    ),
                                    child: _isSubmitting
                                        ? Semantics(
                                            label: l10n.otpVerifyingStatus,
                                            child: const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: AppColors.surface,
                                              ),
                                            ),
                                          )
                                        : Text(
                                            l10n.otpPrimaryCta,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontFamily: AppTypography.fontFamily,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.surface,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                OutlinedButton(
                                  onPressed: _isSubmitting ? null : _submitGoogleAlternative,
                                  style: ButtonStyle(
                                    backgroundColor: const WidgetStatePropertyAll<Color>(
                                      AppColors.surface,
                                    ),
                                    foregroundColor: const WidgetStatePropertyAll<Color>(
                                      AppColors.textInk,
                                    ),
                                    overlayColor: WidgetStateProperty.resolveWith<Color?>(
                                      (states) {
                                        if (states.contains(WidgetState.pressed)) {
                                          return AppColors.softMint;
                                        }
                                        if (states.contains(WidgetState.hovered) ||
                                            states.contains(
                                              WidgetState.focused,
                                            )) {
                                          return AppColors.primaryGreen.withValues(alpha: 0.08);
                                        }
                                        return null;
                                      },
                                    ),
                                    side: WidgetStateProperty.resolveWith<BorderSide>(
                                      (states) {
                                        if (states.contains(WidgetState.focused)) {
                                          return const BorderSide(
                                            color: AppColors.primaryGreen,
                                            width: 2,
                                          );
                                        }
                                        return const BorderSide(
                                          color: AppColors.borderStrong,
                                          width: 1,
                                        );
                                      },
                                    ),
                                    minimumSize: const WidgetStatePropertyAll<Size>(
                                      Size.fromHeight(48),
                                    ),
                                    shape: const WidgetStatePropertyAll<OutlinedBorder>(
                                      StadiumBorder(),
                                    ),
                                    padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                      EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      const GoogleBrandIcon(size: 22),
                                      const SizedBox(width: 12),
                                      Flexible(
                                        child: Text(
                                          l10n.otpGoogleAlternativeCta,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textInk,
                                          ),
                                        ),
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
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _TargetEmailCard extends StatelessWidget {
  const _TargetEmailCard({
    required this.email,
    required this.changeLabel,
    required this.onChangePressed,
  });

  final String email;
  final String changeLabel;
  final VoidCallback? onChangePressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.dividerSoft),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
          child: Row(
            children: <Widget>[
              const FlexDuoIcon(
                kind: FlexDuoIconKind.email,
                size: 24,
                strokeColor: AppColors.legalLinkGreen,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  email,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textInk,
                  ),
                ),
              ),
              TextButton(
                key: const Key('otp_change_email_button'),
                onPressed: onChangePressed,
                style: const ButtonStyle(
                  minimumSize: WidgetStatePropertyAll<Size>(Size(48, 48)),
                  padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                    EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
                child: Text(
                  changeLabel,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.legalLinkGreen,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _ResendRow extends StatelessWidget {
  const _ResendRow({
    required this.prompt,
    required this.countdownText,
    required this.resendActionLabel,
    required this.canResend,
    required this.onResendPressed,
  });

  final String prompt;
  final String countdownText;
  final String resendActionLabel;
  final bool canResend;
  final VoidCallback onResendPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            prompt,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          if (canResend)
            TextButton(
              key: const Key('otp_resend_button'),
              onPressed: onResendPressed,
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll<Size>(Size(48, 48)),
                padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                  EdgeInsets.symmetric(horizontal: 6),
                ),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: Text(
                resendActionLabel,
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.legalLinkGreen,
                ),
              ),
            )
          else
            Text(
              countdownText,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.legalLinkGreen,
              ),
            ),
        ],
      ),
    );
  }
}

final class _OtpNoteBanner extends StatelessWidget {
  const _OtpNoteBanner({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppGradients.softLimeMintCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.otpNoteBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const FlexDuoIcon(
              kind: FlexDuoIconKind.info,
              size: 24,
              strokeColor: AppColors.legalLinkGreen,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _ChangeEmailDialog extends StatefulWidget {
  const _ChangeEmailDialog({
    required this.initialEmail,
    required this.onSubmit,
  });

  final String initialEmail;
  final Future<Result<EmailOtpDispatchResult>> Function(String newEmail) onSubmit;

  @override
  State<_ChangeEmailDialog> createState() => _ChangeEmailDialogState();
}

final class _ChangeEmailDialogState extends State<_ChangeEmailDialog> {
  late final TextEditingController _emailController = TextEditingController(
    text: widget.initialEmail,
  );

  EmailValidationError? _validationError;
  String? _serverError;
  bool _isSaving = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) {
      return;
    }

    final candidate = _emailController.text.trim();
    final validationError = AuthFormValidator.validateEmail(candidate);
    if (validationError != null) {
      setState(() {
        _validationError = validationError;
        _serverError = null;
      });
      return;
    }

    setState(() {
      _validationError = null;
      _serverError = null;
      _isSaving = true;
    });

    final result = await widget.onSubmit(candidate);
    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<EmailOtpDispatchResult>(:final value):
        Navigator.of(context).pop(value);
      case Failure<EmailOtpDispatchResult>(:final exception):
        setState(() {
          _isSaving = false;
          _serverError = exception.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validationText = switch (_validationError) {
      EmailValidationError.empty => l10n.registerEmailRequired,
      EmailValidationError.invalidFormat => l10n.registerEmailInvalid,
      null => null,
    };

    return AlertDialog(
      title: Text(l10n.otpChangeEmailDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(l10n.otpChangeEmailDialogBody),
            const SizedBox(height: 14),
            TextField(
              key: const Key('otp_change_email_field'),
              controller: _emailController,
              enabled: !_isSaving,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const <String>[AutofillHints.email],
              decoration: InputDecoration(
                labelText: l10n.registerEmailLabel,
                hintText: l10n.registerEmailHint,
                errorText: validationText ?? _serverError,
              ),
              onChanged: (_) {
                if (_validationError != null || _serverError != null) {
                  setState(() {
                    _validationError = null;
                    _serverError = null;
                  });
                }
              },
              onSubmitted: (_) => unawaited(_submit()),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.otpChangeEmailCancel),
        ),
        FilledButton(
          key: const Key('otp_change_email_save_button'),
          onPressed: _isSaving ? null : _submit,
          child: Text(l10n.otpChangeEmailSave),
        ),
      ],
    );
  }
}
