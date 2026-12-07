import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/onboarding/domain/entities/onboarding_preferences.dart';
import 'package:seporsee/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:seporsee/features/onboarding/presentation/screens/onboarding_allergy_screen.dart';
import 'package:seporsee/features/onboarding/presentation/screens/onboarding_focus_screen.dart';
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
  String initialLocation = AppRoutes.onboardingFocus,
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
    ],
  );
}

void main() {
  group('OnboardingFocusScreen (07-onboarding-1-fokus)', () {
    testWidgets(
      'menampilkan struktur desain 07-onboarding-1-fokus tanpa pilihan pra-pilih palsu',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingFocusScreen), findsOneWidget);
        expect(find.text('Langkah 1 dari 3'), findsOneWidget);
        expect(find.text('Lewati'), findsOneWidget);
        expect(find.text('Fokus'), findsOneWidget);
        expect(find.text('Alergi'), findsOneWidget);
        expect(find.text('Gaya'), findsOneWidget);
        expect(find.text('Apa fokus gizimu\nsaat ini?'), findsOneWidget);
        expect(find.text('Kenali kandungan gizi harian'), findsOneWidget);
        expect(find.text('Bandingkan olahan & label kemasan'), findsOneWidget);
        expect(find.text('Pelajari makanan lokal Indonesia'), findsOneWidget);
        expect(find.text('Catat kebiasaan makan harian'), findsOneWidget);
        expect(find.text('Lanjut'), findsOneWidget);

        final container = ProviderScope.containerOf(
          tester.element(find.byType(OnboardingFocusScreen)),
        );
        expect(container.read(onboardingDraftProvider).selectedFocuses, isEmpty);
      },
    );

    testWidgets(
      'mendukung pemilihan multi-fokus dan bernavigasi ke 08-onboarding-2-alergi lewat Lanjut serta Lewati',
      (tester) async {
        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        final dailyCard = find.byKey(
          const Key('onboarding_focus_option_dailyNutrition'),
        );
        final localCard = find.byKey(
          const Key('onboarding_focus_option_localIndonesianFood'),
        );

        await tester.ensureVisible(dailyCard);
        await tester.tap(dailyCard);
        await tester.pump();

        await tester.ensureVisible(localCard);
        await tester.tap(localCard);
        await tester.pump();

        final container = ProviderScope.containerOf(
          tester.element(find.byType(OnboardingFocusScreen)),
        );
        expect(
          container.read(onboardingDraftProvider).selectedFocuses,
          equals(<OnboardingFocusOption>{
            OnboardingFocusOption.dailyNutrition,
            OnboardingFocusOption.localIndonesianFood,
          }),
        );

        // Bisa batal pilih salah satu lalu pilih kembali.
        await tester.ensureVisible(dailyCard);
        await tester.tap(dailyCard);
        await tester.pump();
        expect(
          container.read(onboardingDraftProvider).selectedFocuses,
          equals(<OnboardingFocusOption>{
            OnboardingFocusOption.localIndonesianFood,
          }),
        );

        final nextButton = find.byKey(const Key('onboarding_focus_next_button'));
        await tester.ensureVisible(nextButton);
        await tester.tap(nextButton);
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingAllergyScreen), findsOneWidget);
        expect(find.byType(OnboardingFocusScreen), findsNothing);

        // Kembali ke langkah 1 mempertahankan fokus yang sudah dipilih.
        await tester.tap(find.byKey(const Key('onboarding_allergy_back_button')));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingFocusScreen), findsOneWidget);
        expect(
          container.read(onboardingDraftProvider).selectedFocuses,
          equals(<OnboardingFocusOption>{
            OnboardingFocusOption.localIndonesianFood,
          }),
        );

        // Tombol Lewati juga mengarah ke 08-onboarding-2-alergi.
        await tester.tap(find.byKey(const Key('onboarding_focus_skip_button')));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingAllergyScreen), findsOneWidget);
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
          expect(find.byType(OnboardingFocusScreen), findsOneWidget);

          router.dispose();
        }

        tester.view.reset();
      },
    );
  });
}

