import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../data/in_memory_profile_repository.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Provider untuk instans [ProfileRepository] aktif.
final Provider<ProfileRepository> profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => InMemoryProfileRepository(),
);

/// Pengelola state asinkron untuk layar Profil Saya.
final class ProfileController extends AsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() async {
    final repository = ref.watch(profileRepositoryProvider);
    final result = await repository.getProfile();
    return switch (result) {
      Success<UserProfile>(:final value) => value,
      Failure<UserProfile>(:final exception) => throw exception,
    };
  }

  /// Memperbarui nama tampilan pengguna dan mengembalikan pesan galat bila gagal.
  Future<AppException?> updateDisplayName(String displayName) async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(() => repository.updateIdentity(displayName: displayName));
  }

  /// Memperbarui status dan daftar alergi makanan pengguna.
  Future<AppException?> updateAllergies({
    required AllergySelectionStatus status,
    required List<String> allergies,
  }) async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(
      () => repository.updateAllergies(
        status: status,
        allergies: allergies,
      ),
    );
  }

  /// Memperbarui fokus gizi, gaya penjelasan AI, dan visibilitas ringkasan Beranda.
  Future<AppException?> updatePreferences({
    required List<NutritionFocus> focuses,
    required ExplanationStyle explanationStyle,
    required bool showHomeSummary,
  }) async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(
      () => repository.updatePreferences(
        focuses: focuses,
        explanationStyle: explanationStyle,
        showHomeSummary: showHomeSummary,
      ),
    );
  }

  /// Membersihkan cache foto lokal perangkat.
  Future<AppException?> clearLocalPhotoCache() async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(repository.clearLocalPhotoCache);
  }

  /// Mengakhiri sesi akun aktif pada perangkat.
  Future<AppException?> signOut() async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(repository.signOut);
  }

  /// Memulihkan sesi contoh lokal untuk meninjau ulang layar Profil.
  Future<AppException?> restoreDemoSession() async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(repository.restoreDemoSession);
  }

  /// Menghapus akun dan data setelah frasa konfirmasi diverifikasi.
  Future<AppException?> deleteAccount(String confirmationPhrase) async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(
      () => repository.deleteAccount(confirmationPhrase: confirmationPhrase),
    );
  }

  Future<AppException?> _applyMutation(
    Future<Result<UserProfile>> Function() operation,
  ) async {
    final result = await operation();
    return switch (result) {
      Success<UserProfile>(:final value) => () {
        state = AsyncData<UserProfile>(value);
        return null;
      }(),
      Failure<UserProfile>(:final exception) => exception,
    };
  }
}

/// Provider utama untuk membaca dan memperbarui state [UserProfile].
final AsyncNotifierProvider<ProfileController, UserProfile> profileControllerProvider =
    AsyncNotifierProvider<ProfileController, UserProfile>(
      ProfileController.new,
    );
