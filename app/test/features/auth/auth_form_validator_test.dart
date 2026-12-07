import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/features/auth/domain/validators/auth_form_validator.dart';

void main() {
  group('AuthFormValidator', () {
    test('memvalidasi nama panggilan untuk kosong, terlalu pendek, terlalu panjang, dan valid', () {
      expect(AuthFormValidator.validateNickname(''), NicknameValidationError.empty);
      expect(AuthFormValidator.validateNickname('   '), NicknameValidationError.empty);
      expect(AuthFormValidator.validateNickname('A'), NicknameValidationError.tooShort);
      expect(AuthFormValidator.validateNickname(' R '), NicknameValidationError.tooShort);
      expect(AuthFormValidator.validateNickname('An'), isNull);
      expect(AuthFormValidator.validateNickname('  Nadia Putri  '), isNull);
      expect(
        AuthFormValidator.validateNickname('a' * 61),
        NicknameValidationError.tooLong,
      );
      expect(AuthFormValidator.validateNickname('a' * 60), isNull);
    });

    test(
      'memvalidasi alamat email untuk kosong, format tidak valid, terlalu panjang, dan valid',
      () {
        expect(AuthFormValidator.validateEmail(''), EmailValidationError.empty);
        expect(AuthFormValidator.validateEmail('   '), EmailValidationError.empty);
        expect(
          AuthFormValidator.validateEmail('tanpa-at.com'),
          EmailValidationError.invalidFormat,
        );
        expect(
          AuthFormValidator.validateEmail('user@domain'),
          EmailValidationError.invalidFormat,
        );
        expect(
          AuthFormValidator.validateEmail('${'a' * 250}@b.com'),
          EmailValidationError.invalidFormat,
        );
        expect(AuthFormValidator.validateEmail('  nadia@example.com  '), isNull);
      },
    );

    test(
      'memvalidasi kata sandi minimal 15 karakter dan mendukung frasa sandi spasi serta Unicode',
      () {
        expect(AuthFormValidator.validatePassword(''), PasswordValidationError.empty);
        expect(
          AuthFormValidator.validatePassword('               '),
          isNull,
        );
        expect(
          AuthFormValidator.validatePassword('12345678901234'),
          PasswordValidationError.tooShort,
        );
        expect(
          AuthFormValidator.validatePassword('123456789012345'),
          isNull,
        );
        expect(
          AuthFormValidator.validatePassword(
            'sayur bayam tempe kukus setiap pagi bersama keluarga tercinta 2026',
          ),
          isNull,
        );
        expect(
          AuthFormValidator.validatePassword('kata sandi aman dengan émoji 🥗'),
          isNull,
        );
        expect(
          AuthFormValidator.validatePassword('a' * 129),
          PasswordValidationError.tooLong,
        );
      },
    );

    test(
      'memvalidasi kata sandi masuk tanpa menolak kata sandi lama di bawah 15 karakter',
      () {
        expect(
          AuthFormValidator.validateLoginPassword(''),
          PasswordValidationError.empty,
        );
        expect(AuthFormValidator.validateLoginPassword('rahasia1'), isNull);
        expect(
          AuthFormValidator.validateLoginPassword('sayur bayam tempe émoji 🥗'),
          isNull,
        );
        expect(
          AuthFormValidator.validateLoginPassword('a' * 129),
          PasswordValidationError.tooLong,
        );
      },
    );

    test(
      'memvalidasi kode OTP 6 digit angka termasuk angka nol di awal',
      () {
        expect(AuthFormValidator.validateOtp(''), OtpValidationError.empty);
        expect(
          AuthFormValidator.validateOtp('12ab56'),
          OtpValidationError.invalidFormat,
        );
        expect(
          AuthFormValidator.validateOtp('123 45'),
          OtpValidationError.invalidFormat,
        );
        expect(
          AuthFormValidator.validateOtp('12345'),
          OtpValidationError.incomplete,
        );
        expect(
          AuthFormValidator.validateOtp('1234567'),
          OtpValidationError.incomplete,
        );
        expect(AuthFormValidator.validateOtp('004821'), isNull);
        expect(AuthFormValidator.validateOtp('000000'), isNull);
      },
    );
  });
}
