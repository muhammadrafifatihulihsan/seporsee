import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/auth/presentation/screens/legal_terms_privacy_screen.dart';
import 'package:seporsee/features/auth/presentation/screens/register_screen.dart';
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
  String initialLocation = AppRoutes.legal,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.legal,
        builder: (context, state) {
          return LegalTermsPrivacyScreen(
            initialSection: LegalDocumentSection.fromQuery(
              state.uri.queryParameters['section'],
            ),
          );
        },
      ),
    ],
  );
}

void main() {
  group('LegalTermsPrivacyScreen (06-syarat-ketentuan-dan-privasi)', () {
    testWidgets(
      'menampilkan struktur desain 06-syarat-ketentuan-dan-privasi secara lengkap',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = _createTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        expect(find.byType(LegalTermsPrivacyScreen), findsOneWidget);
        expect(find.text('Kembali'), findsOneWidget);
        expect(find.text('Ketentuan & Privasi'), findsOneWidget);
        expect(find.text('Berlaku sejak 5 Desember 2026'), findsOneWidget);

        // Pastikan header rata kiri pada margin 24px (tidak menyusut ke tengah layar).
        expect(tester.getTopLeft(find.text('Ketentuan & Privasi')).dx, closeTo(24.0, 2.0));
        expect(
          tester.getTopLeft(find.text('Berlaku sejak 5 Desember 2026')).dx,
          closeTo(24.0, 2.0),
        );

        expect(find.text('Syarat & Ketentuan'), findsOneWidget);
        expect(find.text('Edukasi gizi, bukan saran medis'), findsOneWidget);
        expect(find.text('Estimasi foto & periksa ulang label'), findsOneWidget);
        expect(find.text('Batas alergi & penggunaan akun'), findsOneWidget);

        expect(find.text('Kebijakan Privasi'), findsOneWidget);
        expect(find.text('Data yang kami kumpulkan'), findsOneWidget);
        expect(find.text('Cara data dipakai & dilindungi'), findsOneWidget);
        expect(find.text('Hak akses, ubah & hapus penuh'), findsOneWidget);

        expect(
          find.text('Penggunaan layanan tunduk pada hukum Indonesia.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'tombol Kembali menutup halaman ke rute sebelumnya atau fallback ke RegisterScreen',
      (tester) async {
        final directRouter = _createTestRouter(
          initialLocation: AppRoutes.legal,
        );
        addTearDown(directRouter.dispose);

        await tester.pumpWidget(_buildRouterApp(router: directRouter));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('legal_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(find.byType(LegalTermsPrivacyScreen), findsNothing);
      },
    );

    testWidgets(
      'parameter section=privacy menyorot Kebijakan Privasi dengan aman',
      (tester) async {
        tester.view.physicalSize = const Size(390, 620);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = _createTestRouter(
          initialLocation: AppRoutes.legalLocation(
            section: LegalDocumentSection.privacy,
          ),
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        final screen = tester.widget<LegalTermsPrivacyScreen>(
          find.byType(LegalTermsPrivacyScreen),
        );
        expect(screen.initialSection, LegalDocumentSection.privacy);
        expect(tester.takeException(), isNull);
        expect(find.text('Kebijakan Privasi'), findsOneWidget);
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
          expect(find.byType(LegalTermsPrivacyScreen), findsOneWidget);

          router.dispose();
        }

        tester.view.reset();
      },
    );
  });
}
