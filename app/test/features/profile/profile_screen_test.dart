import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/app/app.dart';
import 'package:seporsee/core/error/app_exception.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/core/widgets/flat_character_avatar.dart';
import 'package:seporsee/core/widgets/seporsee_bottom_nav_bar.dart';
import 'package:seporsee/features/profile/data/in_memory_profile_repository.dart';
import 'package:seporsee/features/profile/domain/entities/user_profile.dart';
import 'package:seporsee/features/profile/domain/repositories/profile_repository.dart';
import 'package:seporsee/features/profile/presentation/providers/profile_providers.dart';
import 'package:seporsee/features/profile/presentation/screens/profile_screen.dart';
import 'package:seporsee/features/splash/domain/entities/splash_startup_outcome.dart';
import 'package:seporsee/features/splash/domain/repositories/splash_startup_repository.dart';
import 'package:seporsee/features/splash/presentation/providers/splash_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _DirectHomeSplashRepository implements SplashStartupRepository {
  const _DirectHomeSplashRepository();

  @override
  Future<SplashStartupOutcome> resolveStartup() async {
    return const SplashStartupReady(destination: SplashDestination.home);
  }
}

final class _FailingProfileRepository implements ProfileRepository {
  @override
  Future<Result<UserProfile>> clearLocalPhotoCache() async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> deleteAccount({
    required String confirmationPhrase,
    String? password,
  }) async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<AccountDeletionReceipt>> checkDeletionStatus(String receiptToken) async {
    return const Failure<AccountDeletionReceipt>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> deleteAllServerMedia() async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> linkGoogleAccount() async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> saveOnboardingProgress({
    List<NutritionFocus>? focuses,
    AllergySelectionStatus? allergyStatus,
    List<String>? allergies,
    ExplanationStyle? explanationStyle,
    bool? showHomeSummary,
    required int onboardingStep,
  }) async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> getProfile() async {
    return const Failure<UserProfile>(
      NetworkException(message: 'Gagal memuat profil uji.'),
    );
  }

  @override
  Future<Result<UserProfile>> restoreDemoSession() async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> signOut() async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> updateAllergies({
    required AllergySelectionStatus status,
    required List<String> allergies,
  }) async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> updateIdentity({required String displayName}) async {
    return const Failure<UserProfile>(NetworkException());
  }

  @override
  Future<Result<UserProfile>> updatePreferences({
    required List<NutritionFocus> focuses,
    required ExplanationStyle explanationStyle,
    required bool showHomeSummary,
    int? onboardingStep,
  }) async {
    return const Failure<UserProfile>(NetworkException());
  }
}

Widget _buildProfileHarness({
  ProfileRepository? repository,
  double textScale = 1.0,
}) {
  return ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(repository ?? InMemoryProfileRepository()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: const ProfileScreen(),
    ),
  );
}

void main() {
  group('InMemoryProfileRepository', () {
    test('menyediakan data contoh Desain 17 secara deterministik', () async {
      final repository = InMemoryProfileRepository();
      final result = await repository.getProfile();

      expect(result, isA<Success<UserProfile>>());
      final profile = result.valueOrNull!;
      expect(profile.displayName, 'Rafi Pradipta');
      expect(profile.email, 'rafi@seporsee.id');
      expect(profile.allergies, <String>['Kacang tanah', 'Udang & kerang', 'Wijen']);
      expect(profile.primaryFocusSummary, 'Gizi harian');
      expect(profile.explanationStyle, ExplanationStyle.concise);
      expect(profile.showHomeSummary, isTrue);
    });

    test('memvalidasi panjang nama dan memangkas spasi berlebih', () async {
      final repository = InMemoryProfileRepository();
      final tooShort = await repository.updateIdentity(displayName: ' A ');
      expect(tooShort.errorOrNull, isA<ValidationException>());

      final updated = await repository.updateIdentity(displayName: '  Melia Putri  ');
      expect(updated.valueOrNull?.displayName, 'Melia Putri');
    });

    test('membedakan status Tidak ada, belum diisi, dan daftar alergi unik', () async {
      final repository = InMemoryProfileRepository();

      final noneResult = await repository.updateAllergies(
        status: AllergySelectionStatus.noneReported,
        allergies: const <String>['Kacang tanah'],
      );
      expect(noneResult.valueOrNull?.allergyStatus, AllergySelectionStatus.noneReported);
      expect(noneResult.valueOrNull?.allergies, isEmpty);

      final unansweredResult = await repository.updateAllergies(
        status: AllergySelectionStatus.hasAllergies,
        allergies: const <String>[],
      );
      expect(unansweredResult.valueOrNull?.allergyStatus, AllergySelectionStatus.unanswered);

      final customResult = await repository.updateAllergies(
        status: AllergySelectionStatus.hasAllergies,
        allergies: const <String>['Wijen', 'wijen', 'Seledri'],
      );
      expect(customResult.valueOrNull?.allergyStatus, AllergySelectionStatus.hasAllergies);
      expect(customResult.valueOrNull?.allergies, <String>['Wijen', 'Seledri']);
    });

    test('menolak konfirmasi hapus akun yang salah dan menghapus saat cocok', () async {
      final repository = InMemoryProfileRepository();

      final wrong = await repository.deleteAccount(confirmationPhrase: 'SALAH');
      expect(wrong.errorOrNull, isA<ValidationException>());

      final deleted = await repository.deleteAccount(confirmationPhrase: 'hapus');
      expect(deleted.valueOrNull?.sessionStatus, ProfileSessionStatus.deleted);
      expect(deleted.valueOrNull?.localPhotoCacheCount, 0);
    });
  });

  group('ProfileScreen (Desain 17)', () {
    testWidgets('merender seluruh elemen Desain 17 pada ukuran 390x844 tanpa overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildProfileHarness());
      await tester.pumpAndSettle();

      expect(find.text('Profil Saya'), findsOneWidget);
      expect(find.text('Rafi Pradipta'), findsOneWidget);
      expect(find.text('rafi@seporsee.id'), findsOneWidget);
      expect(find.text('Alergi makanan'), findsOneWidget);
      expect(find.text('Kelola'), findsOneWidget);
      expect(find.text('Kacang tanah'), findsOneWidget);
      expect(find.text('Udang & kerang'), findsOneWidget);
      expect(find.text('Wijen'), findsOneWidget);
      expect(find.text('Preferensi saya'), findsOneWidget);
      expect(find.text('Ubah'), findsOneWidget);
      expect(find.text('Fokus utama'), findsOneWidget);
      expect(find.text('Gizi harian'), findsOneWidget);
      expect(find.text('Penjelasan AI'), findsOneWidget);
      expect(find.text('Ringkas & mudah'), findsOneWidget);
      expect(find.text('Syarat & Ketentuan dan Privasi'), findsOneWidget);
      expect(find.text('Kelola foto & data tersimpan'), findsOneWidget);
      expect(find.text('Tautkan akun Google'), findsOneWidget);
      expect(find.text('Keluar dari akun'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hapus Akun & Data'),
        200,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Hapus Akun & Data'), findsOneWidget);
      expect(find.byType(SeporseeBottomNavBar), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tetap terbaca tanpa overflow pada skala teks besar 1.6x', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildProfileHarness(textScale: 1.6));
      await tester.pumpAndSettle();

      expect(find.text('Profil Saya'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('memvalidasi dan memperbarui nama panggilan melalui sheet Edit Profil', (
      tester,
    ) async {
      await tester.pumpWidget(_buildProfileHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Edit profil'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'A');
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Nama panggilan minimal terdiri dari 2 karakter.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Melia Putri');
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Melia Putri'), findsOneWidget);
    });

    testWidgets('mengelola alergi Tidak ada dan menambah alergi kustom', (tester) async {
      await tester.pumpWidget(_buildProfileHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kelola'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilterChip, 'Tidak ada'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Tidak ada alergi dilaporkan'), findsOneWidget);

      await tester.tap(find.text('Kelola'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Seledri');
      await tester.tap(find.widgetWithText(OutlinedButton, '+ Tambah'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Seledri'), findsOneWidget);
    });

    testWidgets('memperbarui fokus ganda, gaya penjelasan AI, dan toggle ringkasan', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildProfileHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bandingkan olahan & label kemasan'));
      await tester.scrollUntilVisible(
        find.text('Detail & lengkap'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Detail & lengkap'));
      await tester.scrollUntilVisible(
        find.text('Aktifkan ringkasan di Beranda'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Aktifkan ringkasan di Beranda'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Gizi harian (+1)'), findsOneWidget);
      expect(find.text('Detail & lengkap'), findsOneWidget);
    });

    testWidgets('membuka dokumen hukum dan membersihkan cache foto lokal', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildProfileHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Syarat & Ketentuan dan Privasi'));
      await tester.pumpAndSettle();

      expect(find.text('Ketentuan & Privasi'), findsOneWidget);
      expect(find.text('Berlaku sejak 5 Desember 2026'), findsOneWidget);
      expect(find.text('Edukasi gizi, bukan saran medis'), findsOneWidget);

      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kelola foto & data tersimpan'));
      await tester.pumpAndSettle();

      expect(find.text('4 foto tersimpan (3,2 MB)'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus Cache Foto'));
      await tester.pumpAndSettle();

      ScaffoldMessenger.of(tester.element(find.byType(ProfileScreen))).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Kelola foto & data tersimpan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kelola foto & data tersimpan'));
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada cache foto lokal tersimpan.'), findsOneWidget);
    });

    testWidgets('mengonfirmasi keluar akun dan alur dua langkah hapus akun', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildProfileHarness());
      await tester.pumpAndSettle();

      // Uji batal pada dialog keluar akun
      await tester.ensureVisible(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Rafi Pradipta'), findsOneWidget);

      // Uji batal pada langkah tinjau dampak hapus akun
      await tester.scrollUntilVisible(
        find.text('Hapus Akun & Data'),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.tap(find.text('Hapus Akun & Data'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Rafi Pradipta'), findsOneWidget);

      // Uji konfirmasi akhir hapus akun dengan frasa HAPUS
      await tester.tap(find.text('Hapus Akun & Data'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Lanjutkan'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus Akun'));
      await tester.pumpAndSettle();
      expect(
        find.text('Ketik HAPUS AKUN untuk mengonfirmasi penghapusan akun dan data.'),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('delete_account_phrase_field')), 'HAPUS AKUN');
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus Akun'));
      await tester.pumpAndSettle();

      expect(find.text('Akun & data telah dihapus'), findsOneWidget);

      // Pulihkan sesi demo lalu uji keluar akun
      await tester.tap(find.widgetWithText(FilledButton, 'Pulihkan Sesi Demo'));
      await tester.pumpAndSettle();
      expect(find.text('Rafi Pradipta'), findsOneWidget);

      await tester.ensureVisible(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();
      expect(find.text('Anda telah keluar dari akun'), findsOneWidget);
    });

    testWidgets('menampilkan kondisi galat dan tombol muat ulang saat repositori gagal', (
      tester,
    ) async {
      await tester.pumpWidget(_buildProfileHarness(repository: _FailingProfileRepository()));
      await tester.pumpAndSettle();

      expect(find.text('Profil tidak dapat dimuat'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Muat ulang'), findsOneWidget);
    });

    testWidgets('menampilkan avatar karakter flat dan mengacak karakter saat ditekan', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(_buildProfileHarness());
      await tester.pumpAndSettle();

      expect(find.byType(FlatCharacterAvatar), findsOneWidget);

      await tester.tap(find.byKey(const Key('profile_avatar_randomize_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Avatar diganti ke '), findsOneWidget);
    });

    testWidgets('memenuhi pedoman ukuran target sentuh dan label semantik Android', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(_buildProfileHarness());
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semanticsHandle.dispose();
      }
    });
  });

  group('Navigasi rute Profil Saya dari SeporseeApp', () {
    testWidgets('dapat membuka /profile dari Beranda dan kembali ke Beranda', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            splashStartupRepositoryProvider.overrideWithValue(
              const _DirectHomeSplashRepository(),
            ),
            profileRepositoryProvider.overrideWithValue(InMemoryProfileRepository()),
          ],
          child: const SeporseeApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Profil'));
      await tester.pumpAndSettle();

      expect(find.text('Profil Saya'), findsOneWidget);
      expect(find.text('Rafi Pradipta'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Beranda'));
      await tester.pumpAndSettle();

      expect(find.text('Ringkasan gizi hari ini'), findsOneWidget);
    });
  });
}
