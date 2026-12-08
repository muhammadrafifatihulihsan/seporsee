import '../../../../core/error/result.dart';
import '../entities/user_profile.dart';

/// Kontrak repositori domain untuk pengelolaan profil, preferensi, dan akun pengguna.
abstract interface class ProfileRepository {
  /// Memuat data [UserProfile] terkini.
  Future<Result<UserProfile>> getProfile();

  /// Memperbarui nama tampilan pada kartu identitas pengguna.
  Future<Result<UserProfile>> updateIdentity({
    required String displayName,
  });

  /// Memperbarui status serta daftar alergi makanan pengguna.
  Future<Result<UserProfile>> updateAllergies({
    required AllergySelectionStatus status,
    required List<String> allergies,
  });

  /// Memperbarui pilihan fokus gizi, gaya penjelasan AI, dan visibilitas ringkasan.
  Future<Result<UserProfile>> updatePreferences({
    required List<NutritionFocus> focuses,
    required ExplanationStyle explanationStyle,
    required bool showHomeSummary,
  });

  /// Menghapus salinan cache foto lokal di perangkat tanpa menghapus data gizi.
  Future<Result<UserProfile>> clearLocalPhotoCache();

  /// Mengakhiri sesi pengguna aktif pada perangkat ini.
  Future<Result<UserProfile>> signOut();

  /// Memulihkan sesi contoh lokal setelah pengguna keluar atau mencoba alur hapus.
  Future<Result<UserProfile>> restoreDemoSession();

  /// Mengonfirmasi penghapusan akun dan data setelah frasa verifikasi sesuai.
  Future<Result<UserProfile>> deleteAccount({
    required String confirmationPhrase,
  });
}
