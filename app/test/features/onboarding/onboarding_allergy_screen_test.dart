import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/home/presentation/screens/home_screen.dart';
import 'package:seporsee/features/onboarding/domain/entities/onboarding_preferences.dart';
import 'package:seporsee/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:seporsee/features/onboarding/presentation/screens/onboarding_allergy_screen.dart';
import 'package:seporsee/features/onboarding/presentation/screens/onboarding_focus_screen.dart';
import 'package:seporsee/features/onboarding/presentation/screens/onboarding_style_screen.dart';
import 'package:seporsee/l10n/generated/app_localizations.dart';

Widget _buildRouterApp({required GoRouter router}) {
  return ProviderScope(
    child: MaterialApp.router(
      theme: AppTheme.light,
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    ),
  );
}

GoRouter _createTestRouter({
  String initialLocation = AppRoutes.onboardingAllergies,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.onboardingFocus,
        builder: (context, state) => const OnboardingFocusScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingAllergies,
        builder: (context, state) => const OnboardingAllergyScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingStyle,
        builder: (context, state) => const OnboardingStyleScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
}

void main() {
  group('OnboardingAllergyScreen (08-onboarding-2-alergi)', () {
    testWidgets(
      'menampilkan struktur desain 08-onboarding-2-alergi tanpa alergi kustom palsu di awal',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingAllergyScreen), findsOneWidget);
        expect(find.text('Kembali'), findsOneWidget);
        expect(find.text('Lewati'), findsOneWidget);
        expect(find.text('Apakah kamu punya\nalergi makanan?'), findsOneWidget);
        expect(find.text('Pilih bahan yang perlu dihindari'), findsOneWidget);
        expect(find.text('Tidak ada'), findsOneWidget);
        for (final preset in OnboardingPresetAllergens.presets) {
          expect(find.text(preset), findsOneWidget);
        }
        expect(find.text('+ Lainnya'), findsOneWidget);
        expect(find.text('Tetap cek bahan secara langsung'), findsOneWidget);
        expect(find.text('Lanjut'), findsOneWidget);

        // Pastikan masukan kustom & contoh mockup Wijen/Seledri tidak otomatis muncul.
        expect(find.text('Wijen'), findsNothing);
        expect(find.text('Seledri'), findsNothing);

        final container = ProviderScope.containerOf(
          tester.element(find.byType(OnboardingAllergyScreen)),
        );
        final draft = container.read(onboardingDraftProvider);
        expect(draft.allergyStatus, OnboardingAllergyStatus.unanswered);
        expect(draft.allAllergies, isEmpty);
      },
    );

    testWidgets(
      'membedakan status Tidak ada, preset alergi, dan input alergi kustom + Lainnya',
      (tester) async {
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(
          tester.element(find.byType(OnboardingAllergyScreen)),
        );

        await tester.tap(find.text('Kacang tanah'));
        await tester.pump();
        expect(
          container.read(onboardingDraftProvider).allergyStatus,
          OnboardingAllergyStatus.hasAllergies,
        );
        expect(
          container.read(onboardingDraftProvider).selectedPresetAllergies,
          <String>['Kacang tanah'],
        );

        // Memilih Tidak ada membersihkan pilihan alergi sebelumnya.
        await tester.tap(find.byKey(const Key('allergy_chip_none')));
        await tester.pump();
        expect(
          container.read(onboardingDraftProvider).allergyStatus,
          OnboardingAllergyStatus.noneReported,
        );
        expect(container.read(onboardingDraftProvider).allAllergies, isEmpty);

        // Buka input + Lainnya, validasi kosong, tambah Wijen & Seledri, lalu hapus.
        await tester.ensureVisible(find.byKey(const Key('allergy_chip_other')));
        await tester.tap(find.byKey(const Key('allergy_chip_other')));
        await tester.pumpAndSettle();

        final addButton = find.byKey(const Key('allergy_custom_add_button'));
        await tester.ensureVisible(addButton);
        await tester.tap(addButton);
        await tester.pump();
        expect(
          find.text('Masukkan nama bahan alergi terlebih dahulu.'),
          findsOneWidget,
        );

        final customField = find.byKey(const Key('allergy_custom_input_field'));
        await tester.enterText(customField, 'Wijen');
        await tester.tap(addButton);
        await tester.pump();

        await tester.enterText(customField, 'wijen');
        await tester.tap(addButton);
        await tester.pump();
        expect(
          find.text('Bahan alergi tersebut sudah ada di daftar.'),
          findsOneWidget,
        );

        await tester.enterText(customField, 'Seledri');
        await tester.tap(addButton);
        await tester.pump();

        expect(find.text('Wijen'), findsOneWidget);
        expect(find.text('Seledri'), findsOneWidget);
        expect(
          container.read(onboardingDraftProvider).allergyStatus,
          OnboardingAllergyStatus.hasAllergies,
        );
        expect(
          container.read(onboardingDraftProvider).customAllergies,
          <String>['Wijen', 'Seledri'],
        );

        await tester.tap(find.byTooltip('Hapus Wijen'));
        await tester.pump();
        expect(find.text('Wijen'), findsNothing);
        expect(
          container.read(onboardingDraftProvider).customAllergies,
          <String>['Seledri'],
        );
      },
    );

    testWidgets(
      'alur lengkap onboarding 07 -> 08 -> 09 (OnboardingStyleScreen) -> 10 (HomeScreen) tersambung penuh',
      (tester) async {
        final router = _createTestRouter(
          initialLocation: AppRoutes.onboardingFocus,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingFocusScreen), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('onboarding_focus_next_button')),
        );
        await tester.tap(find.byKey(const Key('onboarding_focus_next_button')));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingAllergyScreen), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('onboarding_allergy_next_button')),
        );
        await tester.tap(
          find.byKey(const Key('onboarding_allergy_next_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingStyleScreen), findsOneWidget);

        // Tombol Kembali dari 09 mengembalikan ke 08-onboarding-2-alergi.
        await tester.tap(find.text('Kembali'));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingAllergyScreen), findsOneWidget);

        // Tombol Lewati dari 08 mengarah ke 09, lalu CTA selesai mengarah ke Beranda (10).
        await tester.tap(find.byKey(const Key('onboarding_allergy_skip_button')));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingStyleScreen), findsOneWidget);

        final finishButton = find.widgetWithText(
          FilledButton,
          'Mulai Gunakan seporsee',
        );
        await tester.ensureVisible(finishButton);
        await tester.tap(finishButton);
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tetap responsif tanpa overflow pada ukuran ringkas, lanskap, desktop, dan teks 2x',
      (tester) async {
        final viewports = <Size>[
          const Size(390, 844),
          const Size(360, 560),
          const Size(844, 390),
          const Size(1280, 800),
        ];

        for (final size in viewports) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final router = _createTestRouter();

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(2.0),
              ),
              child: _buildRouterApp(router: router),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(OnboardingAllergyScreen), findsOneWidget);

          router.dispose();
        }

        tester.view.reset();
      },
    );
  });
}
