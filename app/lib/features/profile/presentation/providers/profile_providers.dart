import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/widgets/flat_character_avatar.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../data/remote_profile_repository.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Provider untuk instans [ProfileRepository] aktif yang terhubung ke `/v1/me*`.
final Provider<ProfileRepository> profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => RemoteProfileRepository(
    apiClient: ref.watch(apiClientProvider),
    authRepository: ref.watch(authRepositoryProvider),
    legalRepository: ref.watch(legalRepositoryProvider),
    sessionStorage: ref.watch(sessionStorageProvider),
    preferencesStorage: ref.watch(appPreferencesStorageProvider),
    onSessionCleared: () {
      ref.read(authSessionProvider.notifier).syncFromStorage(null);
    },
  ),
);

/// Pengelola state asinkron untuk layar Profil Saya dan penyimpanan onboarding.
final class ProfileController extends AsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() async {
    // Selaraskan siklus hidup profil dengan akun aktif agar re-login tidak menampilkan state lama.
    ref.watch(authSessionProvider.select((session) => session?.accountId));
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
    int? onboardingStep,
  }) async {
    final repository = ref.read(profileRepositoryProvider);
    final error = await _applyMutation(
      () => repository.updatePreferences(
        focuses: focuses,
        explanationStyle: explanationStyle,
        showHomeSummary: showHomeSummary,
        onboardingStep: onboardingStep,
      ),
    );
    if (error == null) {
      ref.invalidate(homeDashboardProvider);
    }
    return error;
  }

  /// Membersihkan cache foto lokal perangkat.
  Future<AppException?> clearLocalPhotoCache() async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(repository.clearLocalPhotoCache);
  }

  /// Menghapus seluruh foto privat aktif pada server (`DELETE /v1/me/media`).
  Future<AppException?> deleteAllServerMedia() async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(repository.deleteAllServerMedia);
  }

  /// Menautkan akun Google ke akun aktif (`POST /v1/auth/google/link`).
  Future<AppException?> linkGoogleAccount() async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(repository.linkGoogleAccount);
  }

  /// Mengakhiri sesi akun aktif pada perangkat.
  Future<AppException?> signOut() async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(repository.signOut);
  }

  /// Memulihkan sesi atau memuat ulang profil akun.
  Future<AppException?> restoreDemoSession() async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(repository.restoreDemoSession);
  }

  /// Menghapus akun dan data setelah frasa konfirmasi (`HAPUS AKUN`) dan sandi diverifikasi.
  Future<AppException?> deleteAccount(
    String confirmationPhrase, {
    String? password,
  }) async {
    final repository = ref.read(profileRepositoryProvider);
    return _applyMutation(
      () => repository.deleteAccount(
        confirmationPhrase: confirmationPhrase,
        password: password,
      ),
    );
  }

  /// Memeriksa status pembersihan penghapusan akun memakai token struk (`GET /v1/me/deletions/status`).
  Future<Result<AccountDeletionReceipt>> checkDeletionStatus(String receiptToken) async {
    final result = await ref.read(profileRepositoryProvider).checkDeletionStatus(receiptToken);
    if (result case Success<AccountDeletionReceipt>(:final value)) {
      final current = state.asData?.value;
      if (current != null) {
        state = AsyncData<UserProfile>(current.copyWith(deletionReceipt: value));
      }
    }
    return result;
  }

  Future<AppException?> _applyMutation(
    Future<Result<UserProfile>> Function() operation,
  ) async {
    final result = await operation();
    return switch (result) {
      Success<UserProfile>(:final value) => () {
        if (ref.mounted) {
          state = AsyncData<UserProfile>(value);
        }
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

/// Pengelola indeks avatar karakter flat lokal agar pengguna dapat mengacak avatarnya.
final class ProfileAvatarIndexNotifier extends Notifier<int?> {
  static const String _prefsKey = 'seporsee.profile.flat_avatar_index';
  final math.Random _random = math.Random();

  @override
  int? build() {
    unawaited(_restoreSavedIndex());
    return null;
  }

  Future<void> _restoreSavedIndex() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_prefsKey);
      if (saved != null && saved >= 0 && saved < FlatCharacterAvatar.characterCount) {
        state = saved;
      }
    } catch (_) {
      // Abaikan bila SharedPreferences tidak tersedia di lingkungan uji.
    }
  }

  /// Mengacak avatar ke karakter flat berbeda dari [currentIndex] dan menyimpannya lokal.
  Future<int> randomize({required int currentIndex}) async {
    final total = FlatCharacterAvatar.characterCount;
    var next = _random.nextInt(total);
    if (next == currentIndex) {
      next = (currentIndex + 1 + _random.nextInt(total - 1)) % total;
    }
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefsKey, next);
    } catch (_) {
      // Tetap perbarui di memori bila penyimpanan lokal gagal.
    }
    return next;
  }
}

/// Provider indeks avatar karakter flat yang dipilih/diacak oleh pengguna.
final NotifierProvider<ProfileAvatarIndexNotifier, int?> profileAvatarIndexProvider =
    NotifierProvider<ProfileAvatarIndexNotifier, int?>(
      ProfileAvatarIndexNotifier.new,
    );
