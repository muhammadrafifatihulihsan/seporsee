import 'app_exception.dart';

/// Wadah tipe aman untuk merepresentasikan hasil operasi sukses atau gagal.
///
/// Memaksa pemanggil menangani kasus [Success] maupun [Failure] secara eksplisit
/// melalui pencocokan pola Dart tanpa melempar pengecualian tak terkontrol.
sealed class Result<T> {
  /// Konstruktor dasar bagi varian hasil operasi.
  const Result();

  /// Apakah operasi ini berakhir dengan status berhasil.
  bool get isSuccess => this is Success<T>;

  /// Apakah operasi ini berakhir dengan kegagalan.
  bool get isFailure => this is Failure<T>;

  /// Nilai keluaran apabila hasil berjenis [Success], atau `null` bila gagal.
  T? get valueOrNull => switch (this) {
    Success<T>(:final value) => value,
    Failure<T>() => null,
  };

  /// Informasi galat apabila hasil berjenis [Failure], atau `null` bila berhasil.
  AppException? get errorOrNull => switch (this) {
    Success<T>() => null,
    Failure<T>(:final exception) => exception,
  };
}

/// Varian [Result] yang menandakan operasi berhasil dengan [value].
final class Success<T> extends Result<T> {
  /// Membuat hasil berhasil yang membawa [value].
  const Success(this.value);

  /// Data yang dihasilkan oleh operasi yang berhasil.
  final T value;
}

/// Varian [Result] yang menandakan operasi gagal dengan [exception].
final class Failure<T> extends Result<T> {
  /// Membuat hasil gagal yang membungkus [exception].
  const Failure(this.exception);

  /// Pengecualian terstruktur yang menjelaskan penyebab kegagalan.
  final AppException exception;
}
