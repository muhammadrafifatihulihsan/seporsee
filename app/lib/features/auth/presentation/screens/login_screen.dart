import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/auth_registration.dart';
import '../../domain/validators/auth_form_validator.dart';
import '../providers/auth_providers.dart';
import '../screens/legal_terms_privacy_screen.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_mode_switcher.dart';
import '../widgets/auth_text_field.dart';

/// Layar masuk akun seporsee (`05-login-masuk`) melalui email/kata sandi atau Google.
final class LoginScreen extends ConsumerStatefulWidget {
  /// Membuat widget [LoginScreen].
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

final class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  bool _obscurePassword = true;
  bool _isSubmitting = false;

  EmailValidationError? _emailError;
  PasswordValidationError? _passwordError;
  String? _submissionError;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => unawaited(
        context.push(
          AppRoutes.legalLocation(section: LegalDocumentSection.terms),
        ),
      );
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => unawaited(
        context.push(
          AppRoutes.legalLocation(section: LegalDocumentSection.privacy),
        ),
      );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.gettingStarted);
  }

  void _handleModeChange(AuthMode mode) {
    if (mode == AuthMode.login) {
      return;
    }
    context.go(AppRoutes.register);
  }

  String _routeForOnboardingStep(int step) {
    return switch (step) {
      1 => AppRoutes.onboardingFocus,
      2 => AppRoutes.onboardingAllergies,
      3 => AppRoutes.onboardingStyle,
      _ => AppRoutes.home,
    };
  }

  Future<void> _submitEmailLogin() async {
    if (_isSubmitting) {
      return;
    }

    final emailError = AuthFormValidator.validateEmail(_emailController.text);
    final passwordError = AuthFormValidator.validateLoginPassword(
      _passwordController.text,
    );

    if (emailError != null || passwordError != null) {
      setState(() {
        _emailError = emailError;
        _passwordError = passwordError;
        _submissionError = null;
      });
      return;
    }

    setState(() {
      _emailError = null;
      _passwordError = null;
      _submissionError = null;
      _isSubmitting = true;
    });

    final result = await ref
        .read(authRepositoryProvider)
        .signInWithEmail(
          EmailLoginRequest(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          ),
        );

    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<AuthLoginResult>(:final value):
        setState(() => _isSubmitting = false);
        if (value.requiresEmailOtp) {
          unawaited(
            context.push(AppRoutes.verifyEmailOtpLocation(value.email)),
          );
          return;
        }
        context.go(_routeForOnboardingStep(value.onboardingStep));
      case Failure<AuthLoginResult>(:final exception):
        setState(() {
          _isSubmitting = false;
          _submissionError = exception.message;
        });
    }
  }

  Future<void> _submitGoogleLogin() async {
    if (_isSubmitting) {
      return;
    }

    setState(() {
      _submissionError = null;
      _isSubmitting = true;
    });

    final result = await ref.read(authRepositoryProvider).signInWithGoogle();

    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<AuthLoginResult>(:final value):
        setState(() => _isSubmitting = false);
        context.go(_routeForOnboardingStep(value.onboardingStep));
      case Failure<AuthLoginResult>(:final exception):
        setState(() {
          _isSubmitting = false;
          _submissionError = exception.message;
        });
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final l10n = AppLocalizations.of(context);
    final outcome = await showDialog<_ForgotPasswordOutcome>(
      context: context,
      builder: (dialogContext) {
        return _ForgotPasswordDialog(
          initialEmail: _emailController.text.trim(),
          onSubmit: (email) {
            return ref.read(authRepositoryProvider).requestPasswordReset(email: email);
          },
        );
      },
    );

    if (!mounted || outcome == null) {
      return;
    }

    if (outcome == _ForgotPasswordOutcome.openTokenConfirm) {
      await _showConfirmPasswordResetDialog();
      return;
    }

    if (outcome == _ForgotPasswordOutcome.requested) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.forgotPasswordNeutralFeedback),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Masukkan kode',
              onPressed: () => unawaited(_showConfirmPasswordResetDialog()),
            ),
          ),
        );
    }
  }

  Future<void> _showConfirmPasswordResetDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return _ConfirmPasswordResetDialog(
          onSubmit: (token, newPassword) {
            return ref
                .read(authRepositoryProvider)
                .confirmPasswordReset(token: token, newPassword: newPassword);
          },
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Kata sandi berhasil diperbarui. Silakan masuk dengan sandi baru Anda.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String? _resolveEmailError(AppLocalizations l10n) {
    return switch (_emailError) {
      EmailValidationError.empty => l10n.registerEmailRequired,
      EmailValidationError.invalidFormat => l10n.registerEmailInvalid,
      null => null,
    };
  }

  String? _resolvePasswordError(AppLocalizations l10n) {
    return switch (_passwordError) {
      PasswordValidationError.empty => l10n.registerPasswordRequired,
      PasswordValidationError.tooLong => l10n.registerPasswordTooLong,
      PasswordValidationError.tooShort || null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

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
                    title: l10n.loginTitle,
                    subtitle: l10n.loginSubtitle,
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
                            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                AuthModeSwitcher(
                                  activeMode: AuthMode.login,
                                  registerLabel: l10n.authTabRegister,
                                  loginLabel: l10n.authTabLogin,
                                  onModeSelected: _handleModeChange,
                                ),
                                const SizedBox(height: 20),
                                AuthTextField(
                                  fieldKey: const Key('login_email_field'),
                                  controller: _emailController,
                                  focusNode: _emailFocusNode,
                                  label: l10n.registerEmailLabel,
                                  hintText: l10n.registerEmailHint,
                                  leadingIcon: FlexDuoIconKind.email,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const <String>[
                                    AutofillHints.email,
                                  ],
                                  errorText: _resolveEmailError(l10n),
                                  onChanged: (_) {
                                    if (_emailError != null || _submissionError != null) {
                                      setState(() {
                                        _emailError = null;
                                        _submissionError = null;
                                      });
                                    }
                                  },
                                  onSubmitted: (_) => _passwordFocusNode.requestFocus(),
                                ),
                                const SizedBox(height: 16),
                                AuthTextField(
                                  fieldKey: const Key('login_password_field'),
                                  controller: _passwordController,
                                  focusNode: _passwordFocusNode,
                                  label: l10n.registerPasswordLabel,
                                  hintText: l10n.loginPasswordHint,
                                  leadingIcon: FlexDuoIconKind.lock,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const <String>[
                                    AutofillHints.password,
                                  ],
                                  errorText: _resolvePasswordError(l10n),
                                  suffixIcon: IconButton(
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                    tooltip: _obscurePassword
                                        ? l10n.registerShowPassword
                                        : l10n.registerHidePassword,
                                    icon: FlexDuoIcon(
                                      kind: _obscurePassword
                                          ? FlexDuoIconKind.eye
                                          : FlexDuoIconKind.eyeOff,
                                      size: 24,
                                    ),
                                  ),
                                  onChanged: (_) {
                                    if (_passwordError != null || _submissionError != null) {
                                      setState(() {
                                        _passwordError = null;
                                        _submissionError = null;
                                      });
                                    }
                                  },
                                  onSubmitted: (_) => unawaited(_submitEmailLogin()),
                                ),
                                const SizedBox(height: 4),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    key: const Key('login_forgot_password_button'),
                                    onPressed: _isSubmitting ? null : _showForgotPasswordDialog,
                                    style: const ButtonStyle(
                                      minimumSize: WidgetStatePropertyAll<Size>(
                                        Size(48, 48),
                                      ),
                                      padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                        EdgeInsets.symmetric(horizontal: 6),
                                      ),
                                    ),
                                    child: Text(
                                      l10n.loginForgotPasswordAction,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.legalLinkGreen,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_submissionError != null) ...<Widget>[
                                  const SizedBox(height: 8),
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
                                    onPressed: _isSubmitting ? null : _submitEmailLogin,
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
                                            label: l10n.loginSubmittingStatus,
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
                                            l10n.loginPrimaryCta,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontFamily: AppTypography.fontFamily,
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.surface,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: <Widget>[
                                    const Expanded(
                                      child: Divider(
                                        color: AppColors.dividerSoft,
                                        thickness: 1,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      child: Text(
                                        l10n.registerDividerOr,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.fontFamily,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                    const Expanded(
                                      child: Divider(
                                        color: AppColors.dividerSoft,
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                OutlinedButton(
                                  onPressed: _isSubmitting ? null : _submitGoogleLogin,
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
                                      Size.fromHeight(52),
                                    ),
                                    shape: const WidgetStatePropertyAll<OutlinedBorder>(
                                      StadiumBorder(),
                                    ),
                                    padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                      EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 14,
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
                                          l10n.loginGoogleCta,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontFamily: AppTypography.fontFamily,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textInk,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 48),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      l10n.loginLegalNoticePrefix,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text.rich(
                                      TextSpan(
                                        style: const TextStyle(
                                          fontFamily: AppTypography.fontFamily,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textMuted,
                                          height: 1.5,
                                        ),
                                        children: <InlineSpan>[
                                          TextSpan(
                                            text: l10n.registerTermsLink,
                                            recognizer: _termsRecognizer,
                                            style: const TextStyle(
                                              color: AppColors.legalLinkGreen,
                                              fontWeight: FontWeight.w700,
                                              decoration: TextDecoration.underline,
                                              decorationColor: AppColors.legalLinkGreen,
                                            ),
                                          ),
                                          TextSpan(text: l10n.loginLegalNoticeSeparator),
                                          TextSpan(
                                            text: l10n.registerPrivacyLink,
                                            recognizer: _privacyRecognizer,
                                            style: const TextStyle(
                                              color: AppColors.legalLinkGreen,
                                              fontWeight: FontWeight.w700,
                                              decoration: TextDecoration.underline,
                                              decorationColor: AppColors.legalLinkGreen,
                                            ),
                                          ),
                                        ],
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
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

enum _ForgotPasswordOutcome {
  requested,
  openTokenConfirm,
}

final class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({
    required this.initialEmail,
    required this.onSubmit,
  });

  final String initialEmail;
  final Future<Result<PasswordResetRequestResult>> Function(String email) onSubmit;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

final class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _emailController = TextEditingController(
    text: widget.initialEmail,
  );

  EmailValidationError? _validationError;
  String? _serverError;
  bool _isSending = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSending) {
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
      _isSending = true;
    });

    final result = await widget.onSubmit(candidate);
    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<PasswordResetRequestResult>():
        Navigator.of(context).pop(_ForgotPasswordOutcome.requested);
      case Failure<PasswordResetRequestResult>(:final exception):
        setState(() {
          _isSending = false;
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
      title: Text(l10n.forgotPasswordDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(l10n.forgotPasswordDialogBody),
            const SizedBox(height: 14),
            TextField(
              key: const Key('forgot_password_email_field'),
              controller: _emailController,
              enabled: !_isSending,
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
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('forgot_password_has_token_button'),
                onPressed: _isSending
                    ? null
                    : () => Navigator.of(context).pop(_ForgotPasswordOutcome.openTokenConfirm),
                child: const Text('Sudah punya kode pemulihan?'),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _isSending ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.forgotPasswordCancel),
        ),
        FilledButton(
          key: const Key('forgot_password_submit_button'),
          onPressed: _isSending ? null : _submit,
          child: Text(l10n.forgotPasswordSubmit),
        ),
      ],
    );
  }
}

final class _ConfirmPasswordResetDialog extends StatefulWidget {
  const _ConfirmPasswordResetDialog({required this.onSubmit});

  final Future<Result<void>> Function(String token, String newPassword) onSubmit;

  @override
  State<_ConfirmPasswordResetDialog> createState() => _ConfirmPasswordResetDialogState();
}

final class _ConfirmPasswordResetDialogState extends State<_ConfirmPasswordResetDialog> {
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _tokenController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final token = _tokenController.text.trim();
    final password = _passwordController.text;
    if (token.length < 20) {
      setState(() => _errorMessage = 'Tempel kode pemulihan lengkap dari email Anda.');
      return;
    }
    if (AuthFormValidator.validatePassword(password) != null) {
      setState(() => _errorMessage = 'Kata sandi baru minimal 15 karakter (maksimal 128).');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    final result = await widget.onSubmit(token, password);
    if (!mounted) return;
    switch (result) {
      case Success<void>():
        Navigator.of(context).pop(true);
      case Failure<void>(:final exception):
        setState(() {
          _isSubmitting = false;
          _errorMessage = exception.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Atur Ulang Kata Sandi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text('Tempel kode pemulihan dari email dan masukkan kata sandi baru Anda.'),
            const SizedBox(height: 12),
            TextField(
              key: const Key('confirm_reset_token_field'),
              controller: _tokenController,
              enabled: !_isSubmitting,
              decoration: const InputDecoration(
                labelText: 'Kode pemulihan',
                hintText: 'Tempel kode 43 karakter dari email',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('confirm_reset_password_field'),
              controller: _passwordController,
              enabled: !_isSubmitting,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Kata sandi baru (min. 15 karakter)',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                ),
              ),
            ),
            if (_errorMessage != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('confirm_reset_submit_button'),
          onPressed: _isSubmitting ? null : _submit,
          child: const Text('Simpan sandi baru'),
        ),
      ],
    );
  }
}
