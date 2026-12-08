import '../../../../core/error/result.dart';
import '../entities/user_profile.dart';

/// Kontrak repositori domain untuk pengelolaan profil, preferensi, dan akun pengguna.
abstract interface class ProfileRepository {
  /// Memuat data [UserProfile] terkini (`GET /v1/me` + `GET /v1/me/data-summary`).
  Future<Result<UserProfile>> getProfile();

  /// Memperbarui nama tampilan pada kartu identitas pengguna (`PATCH /v1/me/profile`).
  Future<Result<UserProfile>> updateIdentity({
    required String displayName,
  });

  /// Memperbarui status serta daftar alergi makanan pengguna (`PATCH /v1/me/preferences`).
  Future<Result<UserProfile>> updateAllergies({
    required AllergySelectionStatus status,
    required List<String> allergies,
  });

  /// Memperbarui pilihan fokus gizi, gaya penjelasan AI, dan visibilitas ringkasan.
  Future<Result<UserProfile>> updatePreferences({
    required List<NutritionFocus> focuses,
    required ExplanationStyle explanationStyle,
    required bool showHomeSummary,
    int? onboardingStep,
  });

  /// Menyimpan progres parsial tahap onboarding (`PATCH /v1/me/preferences`).
  Future<Result<UserProfile>> saveOnboardingProgress({
    List<NutritionFocus>? focuses,
    AllergySelectionStatus? allergyStatus,
    List<String>? allergies,
    ExplanationStyle? explanationStyle,
    bool? showHomeSummary,
    required int onboardingStep,
  });

  /// Menghapus salinan cache foto lokal (dan media server bila aktif) tanpa menghapus data gizi.
  Future<Result<UserProfile>> clearLocalPhotoCache();

  /// Menghapus seluruh foto privat aktif di server (`DELETE /v1/me/media`).
  Future<Result<UserProfile>> deleteAllServerMedia();

  /// Menautkan akun Google ke akun aktif (`POST /v1/auth/google/link`).
  Future<Result<UserProfile>> linkGoogleAccount();

  /// Mengakhiri sesi pengguna aktif pada perangkat ini (`POST /v1/auth/logout`).
  Future<Result<UserProfile>> signOut();

  /// Memulihkan sesi contoh lokal setelah pengguna keluar atau mencoba alur hapus.
  Future<Result<UserProfile>> restoreDemoSession();

  /// Mengonfirmasi penghapusan akun permanen (`POST /v1/me/deletions`).
  Future<Result<UserProfile>> deleteAccount({
    required String confirmationPhrase,
    String? password,
  });

  /// Memeriksa status pembersihan penghapusan akun memakai token struk (`GET /v1/me/deletions/status`).
  Future<Result<AccountDeletionReceipt>> checkDeletionStatus(String receiptToken);
}
