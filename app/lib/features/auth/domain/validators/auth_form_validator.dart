/// Jenis kegagalan validasi kolom nama panggilan.
enum NicknameValidationError {
  /// Nama panggilan kosong atau hanya berisi spasi.
  empty,

  /// Panjang nama panggilan kurang dari batas minimum (`2` karakter).
  tooShort,

  /// Panjang nama panggilan melebihi batas maksimum (`60` karakter).
  tooLong,
}

/// Jenis kegagalan validasi kolom alamat email.
enum EmailValidationError {
  /// Alamat email kosong atau hanya berisi spasi.
  empty,

  /// Format alamat email tidak sesuai pola standar atau melebihi 254 karakter.
  invalidFormat,
}

/// Jenis kegagalan validasi kolom kata sandi.
enum PasswordValidationError {
  /// Kata sandi kosong.
  empty,

  /// Panjang kata sandi kurang dari batas minimum kebijakan server (`15` karakter).
  tooShort,

  /// Panjang kata sandi melebihi batas maksimum (`128` karakter).
  tooLong,
}

/// Jenis kegagalan validasi kode OTP email 6 digit.
enum OtpValidationError {
  /// Kode OTP belum diisi sama sekali.
  empty,

  /// Panjang kode OTP kurang atau lebih dari `6` digit.
  incomplete,

  /// Kode OTP mengandung karakter selain angka ASCII `0-9`.
  invalidFormat,
}

/// Validator deterministik untuk masukan formulir pendaftaran akun seporsee.
///
/// Kebijakan kata sandi diselaraskan dengan panduan autentikasi backend
/// (minimal 15 karakter, frasa sandi dengan spasi dan Unicode diperbolehkan).
abstract final class AuthFormValidator {
  /// Panjang minimum nama panggilan setelah trim spasi tepi.
  static const int minNicknameLength = 2;

  /// Panjang maksimum nama panggilan setelah trim spasi tepi.
  static const int maxNicknameLength = 60;

  /// Panjang maksimum alamat email standar RFC 5321.
  static const int maxEmailLength = 254;

  /// Panjang minimum kata sandi sesuai kebijakan autentikasi server.
  static const int minPasswordLength = 15;

  /// Batas atas panjang kata sandi untuk mencegah penyalahgunaan hashing.
  static const int maxPasswordLength = 128;

  /// Jumlah digit wajib pada kode OTP email seporsee.
  static const int otpLength = 6;

  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9.!#$%&*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$',
  );

  static final RegExp _digitsOnlyPattern = RegExp(r'^[0-9]+$');

  static final RegExp _otpPattern = RegExp(r'^[0-9]{6}$');

  /// Memvalidasi [value] untuk kolom nama panggilan.
  static NicknameValidationError? validateNickname(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return NicknameValidationError.empty;
    }
    final length = trimmed.runes.length;
    if (length < minNicknameLength) {
      return NicknameValidationError.tooShort;
    }
    if (length > maxNicknameLength) {
      return NicknameValidationError.tooLong;
    }
    return null;
  }

  /// Memvalidasi [value] untuk kolom alamat email.
  static EmailValidationError? validateEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return EmailValidationError.empty;
    }
    if (trimmed.length > maxEmailLength || !_emailPattern.hasMatch(trimmed)) {
      return EmailValidationError.invalidFormat;
    }
    return null;
  }

  /// Memvalidasi [value] untuk kolom kata sandi tanpa memangkas spasi.
  static PasswordValidationError? validatePassword(String value) {
    if (value.isEmpty) {
      return PasswordValidationError.empty;
    }
    final length = value.runes.length;
    if (length < minPasswordLength) {
      return PasswordValidationError.tooShort;
    }
    if (length > maxPasswordLength) {
      return PasswordValidationError.tooLong;
    }
    return null;
  }

  /// Memvalidasi [value] saat masuk akun tanpa menolak kata sandi lama yang lebih pendek.
  static PasswordValidationError? validateLoginPassword(String value) {
    if (value.isEmpty) {
      return PasswordValidationError.empty;
    }
    if (value.runes.length > maxPasswordLength) {
      return PasswordValidationError.tooLong;
    }
    return null;
  }

  /// Memvalidasi [value] sebagai kode OTP string 6 digit (mempertahankan nol di awal).
  static OtpValidationError? validateOtp(String value) {
    if (value.isEmpty) {
      return OtpValidationError.empty;
    }
    if (!_digitsOnlyPattern.hasMatch(value)) {
      return OtpValidationError.invalidFormat;
    }
    if (value.length != otpLength || !_otpPattern.hasMatch(value)) {
      return OtpValidationError.incomplete;
    }
    return null;
  }
}
