import 'dart:async';

import 'package:flutter/gestures.dart';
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
import '../../domain/entities/auth_registration.dart';
import '../../domain/validators/auth_form_validator.dart';
import '../providers/auth_providers.dart';
import '../screens/legal_terms_privacy_screen.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_mode_switcher.dart';
import '../widgets/auth_text_field.dart';

/// Layar pendaftaran akun baru (`03-daftar-akun`) dengan email/kata sandi atau Google.
final class RegisterScreen extends ConsumerStatefulWidget {
  /// Membuat widget [RegisterScreen].
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

final class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final TextEditingController _nicknameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final FocusNode _nicknameFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  bool _obscurePassword = true;
  bool _acceptedTerms = false;
  bool _isSubmitting = false;

  NicknameValidationError? _nicknameError;
  EmailValidationError? _emailError;
  PasswordValidationError? _passwordError;
  String? _serverPasswordError;
  bool _showConsentError = false;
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
    _nicknameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nicknameFocusNode.dispose();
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
    if (mode == AuthMode.register) {
      return;
    }

    context.go(AppRoutes.login);
  }

  AuthLegalConsent _buildConsentRecord() {
    final liveLegal = ref.read(currentLegalDocumentsProvider).asData?.value;
    return AuthLegalConsent(
      termsVersion: liveLegal?.terms.version ?? AuthLegalConsent.currentTermsVersion,
      privacyVersion: liveLegal?.privacy.version ?? AuthLegalConsent.currentPrivacyVersion,
      acceptedAt: DateTime.now().toUtc(),
    );
  }

  Future<void> _submitEmailRegistration() async {
    if (_isSubmitting) {
      return;
    }

    final nicknameError = AuthFormValidator.validateNickname(_nicknameController.text);
    final emailError = AuthFormValidator.validateEmail(_emailController.text);
    final passwordError = AuthFormValidator.validatePassword(_passwordController.text);
    final consentInvalid = !_acceptedTerms;

    if (nicknameError != null || emailError != null || passwordError != null || consentInvalid) {
      setState(() {
        _nicknameError = nicknameError;
        _emailError = emailError;
        _passwordError = passwordError;
        _showConsentError = consentInvalid;
        _submissionError = null;
      });
      return;
    }

    setState(() {
      _nicknameError = null;
      _emailError = null;
      _passwordError = null;
      _serverPasswordError = null;
      _showConsentError = false;
      _submissionError = null;
      _isSubmitting = true;
    });

    final result = await ref
        .read(authRepositoryProvider)
        .registerWithEmail(
          EmailRegistrationRequest(
            nickname: _nicknameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            legalConsent: _buildConsentRecord(),
          ),
        );

    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<AuthRegistrationResult>(:final value):
        setState(() => _isSubmitting = false);
        if (value.requiresEmailOtp) {
          unawaited(
            context.push(AppRoutes.verifyEmailOtpLocation(value.email)),
          );
          return;
        }
        context.go(AppRoutes.onboardingFocus);
      case Failure<AuthRegistrationResult>(:final exception):
        final isWeakPassword = exception is ApiException && exception.isWeakPassword;
        setState(() {
          _isSubmitting = false;
          _serverPasswordError = isWeakPassword ? exception.message : null;
          _submissionError = isWeakPassword ? null : exception.message;
        });
    }
  }

  Future<void> _submitGoogleRegistration() async {
    if (_isSubmitting) {
      return;
    }

    if (!_acceptedTerms) {
      setState(() {
        _showConsentError = true;
        _submissionError = null;
      });
      return;
    }

    setState(() {
      _showConsentError = false;
      _submissionError = null;
      _isSubmitting = true;
    });

    final result = await ref
        .read(authRepositoryProvider)
        .registerWithGoogle(
          legalConsent: _buildConsentRecord(),
        );

    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<AuthRegistrationResult>():
        setState(() => _isSubmitting = false);
        context.go(AppRoutes.onboardingFocus);
      case Failure<AuthRegistrationResult>(:final exception):
        final isWeakPassword = exception is ApiException && exception.isWeakPassword;
        setState(() {
          _isSubmitting = false;
          _serverPasswordError = isWeakPassword ? exception.message : null;
          _submissionError = isWeakPassword ? null : exception.message;
        });
    }
  }

  String? _resolveNicknameError(AppLocalizations l10n) {
    return switch (_nicknameError) {
      NicknameValidationError.empty => l10n.registerNicknameRequired,
      NicknameValidationError.tooShort => l10n.registerNicknameTooShort,
      NicknameValidationError.tooLong => l10n.registerNicknameTooLong,
      null => null,
    };
  }

  String? _resolveEmailError(AppLocalizations l10n) {
    return switch (_emailError) {
      EmailValidationError.empty => l10n.registerEmailRequired,
      EmailValidationError.invalidFormat => l10n.registerEmailInvalid,
      null => null,
    };
  }

  String? _resolvePasswordError(AppLocalizations l10n) {
    if (_serverPasswordError != null) {
      return _serverPasswordError;
    }
    return switch (_passwordError) {
      PasswordValidationError.empty => l10n.registerPasswordRequired,
      PasswordValidationError.tooShort => l10n.registerPasswordTooShort,
      PasswordValidationError.tooLong => l10n.registerPasswordTooLong,
      null => null,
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
        body: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: constraints.maxWidth,
                  minHeight: constraints.maxHeight,
                ),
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
                          title: l10n.registerTitle,
                          subtitle: l10n.registerSubtitle,
                          compact: true,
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
                                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      AuthModeSwitcher(
                                        activeMode: AuthMode.register,
                                        registerLabel: l10n.authTabRegister,
                                        loginLabel: l10n.authTabLogin,
                                        onModeSelected: _handleModeChange,
                                      ),
                                      const SizedBox(height: 14),
                                      AuthTextField(
                                        fieldKey: const Key('register_nickname_field'),
                                        controller: _nicknameController,
                                        focusNode: _nicknameFocusNode,
                                        label: l10n.registerNicknameLabel,
                                        hintText: l10n.registerNicknameHint,
                                        leadingIcon: FlexDuoIconKind.profile,
                                        compact: true,
                                        textCapitalization: TextCapitalization.words,
                                        autofillHints: const <String>[
                                          AutofillHints.name,
                                        ],
                                        errorText: _resolveNicknameError(l10n),
                                        onChanged: (_) {
                                          if (_nicknameError != null || _submissionError != null) {
                                            setState(() {
                                              _nicknameError = null;
                                              _submissionError = null;
                                            });
                                          }
                                        },
                                        onSubmitted: (_) => _emailFocusNode.requestFocus(),
                                      ),
                                      const SizedBox(height: 10),
                                      AuthTextField(
                                        fieldKey: const Key('register_email_field'),
                                        controller: _emailController,
                                        focusNode: _emailFocusNode,
                                        label: l10n.registerEmailLabel,
                                        hintText: l10n.registerEmailHint,
                                        leadingIcon: FlexDuoIconKind.email,
                                        compact: true,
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
                                      const SizedBox(height: 10),
                                      AuthTextField(
                                        fieldKey: const Key('register_password_field'),
                                        controller: _passwordController,
                                        focusNode: _passwordFocusNode,
                                        label: l10n.registerPasswordLabel,
                                        hintText: l10n.registerPasswordHint,
                                        leadingIcon: FlexDuoIconKind.lock,
                                        compact: true,
                                        obscureText: _obscurePassword,
                                        textInputAction: TextInputAction.done,
                                        autofillHints: const <String>[
                                          AutofillHints.newPassword,
                                        ],
                                        helperText: l10n.registerPasswordHelper,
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
                                            size: 22,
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
                                        onSubmitted: (_) => unawaited(_submitEmailRegistration()),
                                      ),
                                      const SizedBox(height: 10),
                                      _ConsentSection(
                                        accepted: _acceptedTerms,
                                        showError: _showConsentError,
                                        errorText: l10n.registerConsentRequired,
                                        prefixText: l10n.registerConsentPrefix,
                                        termsText: l10n.registerTermsLink,
                                        middleText: l10n.registerConsentMiddle,
                                        privacyText: l10n.registerPrivacyLink,
                                        termsRecognizer: _termsRecognizer,
                                        privacyRecognizer: _privacyRecognizer,
                                        onToggle: () {
                                          setState(() {
                                            _acceptedTerms = !_acceptedTerms;
                                            _showConsentError = false;
                                            _submissionError = null;
                                          });
                                        },
                                      ),
                                      if (_submissionError != null) ...<Widget>[
                                        const SizedBox(height: 10),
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
                                      const SizedBox(height: 12),
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: _isSubmitting ? null : AppGradients.forestCta,
                                          color: _isSubmitting ? AppColors.borderStrong : null,
                                          borderRadius: BorderRadius.circular(24),
                                          border: Border.all(
                                            color: _isSubmitting
                                                ? AppColors.borderStrong
                                                : AppColors.forestCtaBorder,
                                          ),
                                        ),
                                        child: FilledButton(
                                          onPressed: _isSubmitting
                                              ? null
                                              : _submitEmailRegistration,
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
                                              Size.fromHeight(48),
                                            ),
                                            shape: WidgetStatePropertyAll<OutlinedBorder>(
                                              StadiumBorder(),
                                            ),
                                            padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
                                              EdgeInsets.symmetric(
                                                horizontal: 24,
                                                vertical: 12,
                                              ),
                                            ),
                                          ),
                                          child: _isSubmitting
                                              ? Semantics(
                                                  label: l10n.registerSubmittingStatus,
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
                                                  l10n.registerPrimaryCta,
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
                                      const SizedBox(height: 12),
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
                                      const SizedBox(height: 12),
                                      OutlinedButton(
                                        onPressed: _isSubmitting ? null : _submitGoogleRegistration,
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
                                                return AppColors.primaryGreen.withValues(
                                                  alpha: 0.08,
                                                );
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
                                            const GoogleBrandIcon(size: 21),
                                            const SizedBox(width: 12),
                                            Flexible(
                                              child: Text(
                                                l10n.registerGoogleCta,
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
            );
          },
        ),
      ),
    );
  }
}

final class _ConsentSection extends StatelessWidget {
  const _ConsentSection({
    required this.accepted,
    required this.showError,
    required this.errorText,
    required this.prefixText,
    required this.termsText,
    required this.middleText,
    required this.privacyText,
    required this.termsRecognizer,
    required this.privacyRecognizer,
    required this.onToggle,
  });

  final bool accepted;
  final bool showError;
  final String errorText;
  final String prefixText;
  final String termsText;
  final String middleText;
  final String privacyText;
  final TapGestureRecognizer termsRecognizer;
  final TapGestureRecognizer privacyRecognizer;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              checked: accepted,
              label: '$prefixText$termsText$middleText$privacyText',
              child: InkResponse(
                onTap: onToggle,
                radius: 24,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 2, 12, 14),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: accepted ? AppColors.deepForest : AppColors.canvas,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: accepted
                            ? AppColors.deepForest
                            : (showError ? AppColors.danger : AppColors.borderStrong),
                        width: 1.4,
                      ),
                    ),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: accepted
                          ? const Icon(
                              Icons.check,
                              size: 15,
                              color: AppColors.surface,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textInk,
                      height: 1.5,
                    ),
                    children: <InlineSpan>[
                      TextSpan(text: prefixText),
                      TextSpan(
                        text: termsText,
                        recognizer: termsRecognizer,
                        style: const TextStyle(
                          color: AppColors.legalLinkGreen,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.legalLinkGreen,
                        ),
                      ),
                      TextSpan(text: middleText),
                      TextSpan(
                        text: privacyText,
                        recognizer: privacyRecognizer,
                        style: const TextStyle(
                          color: AppColors.legalLinkGreen,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.legalLinkGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (showError) ...<Widget>[
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Text(
              errorText,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
