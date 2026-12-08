/// Pasangan token sesi aktif milik akun seporsee.
///
/// Kontrak field selaras dengan `sessionResponseSchema` pada backend
/// (`POST /v1/auth/login`, `POST /v1/auth/email/verify`, `POST /v1/auth/google`,
/// dan `POST /v1/auth/refresh`).
final class AuthSession {
  /// Membuat instans [AuthSession] dari pasangan token aktif.
  const AuthSession({
    required this.accountId,
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    required this.refreshExpiresAt,
  });

  /// Menguraikan respons sesi JSON dari backend menjadi [AuthSession].
  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accountId: json['accountId'] as String,
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      accessExpiresAt: DateTime.parse(json['accessExpiresAt'] as String),
      refreshExpiresAt: DateTime.parse(json['refreshExpiresAt'] as String),
    );
  }

  /// Pengenal unik akun (UUID).
  final String accountId;

  /// Bearer access token berumur singkat (15 menit).
  final String accessToken;

  /// Refresh token sekali pakai untuk rotasi sesi (30 hari).
  final String refreshToken;

  /// Waktu kedaluwarsa access token (UTC).
  final DateTime accessExpiresAt;

  /// Waktu kedaluwarsa refresh token (UTC).
  final DateTime refreshExpiresAt;

  /// Menandakan apakah access token sudah lewat atau mendekati kedaluwarsa (margin 30 detik).
  bool isAccessExpired({DateTime? now}) {
    final current = (now ?? DateTime.now()).toUtc();
    return !accessExpiresAt.toUtc().isAfter(current.add(const Duration(seconds: 30)));
  }

  /// Menandakan apakah refresh token sudah kedaluwarsa.
  bool isRefreshExpired({DateTime? now}) {
    final current = (now ?? DateTime.now()).toUtc();
    return !refreshExpiresAt.toUtc().isAfter(current);
  }

  /// Mengubah [AuthSession] ke peta JSON untuk disimpan di penyimpanan terenkripsi.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'accountId': accountId,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'accessExpiresAt': accessExpiresAt.toUtc().toIso8601String(),
    'refreshExpiresAt': refreshExpiresAt.toUtc().toIso8601String(),
  };
}
