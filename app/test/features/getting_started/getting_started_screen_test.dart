import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seporsee/app/app.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/theme/app_colors.dart';
import 'package:seporsee/core/theme/app_gradients.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/core/widgets/seporsee_brand_mark.dart';
import 'package:seporsee/features/auth/presentation/screens/register_screen.dart';
import 'package:seporsee/features/getting_started/presentation/screens/getting_started_screen.dart';
import 'package:seporsee/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildLocalizedGettingStarted({VoidCallback? onStartPressed}) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: GettingStartedScreen(onStartPressed: onStartPressed),
  );
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('GettingStartedScreen (02-getting-started)', () {
    testWidgets(
      'menampilkan lockup horizontal, judul editorial, ilustrasi hero, dan tombol Mulai Sekarang',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_buildLocalizedGettingStarted());
        await tester.pumpAndSettle();

        expect(find.byType(GettingStartedScreen), findsOneWidget);
        expect(find.byType(SeporseeHorizontalLockup), findsOneWidget);
        expect(find.text('Kenali Setiap\nSajian & Gizinya'), findsOneWidget);
        expect(
          find.text(
            'Pindai hidangan atau label kemasan, pahami kandungan gizinya lewat asisten AI.',
          ),
          findsOneWidget,
        );

        final lockup = tester.widget<SeporseeHorizontalLockup>(
          find.byType(SeporseeHorizontalLockup),
        );
        expect(lockup.iconSize, 28);
        expect(lockup.wordmarkWidth, 92);

        final decoratedGradient = find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient == AppGradients.heroAir,
        );
        expect(decoratedGradient, findsOneWidget);

        final heroImageFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == GettingStartedAssets.heroIllustration &&
              widget.excludeFromSemantics,
        );
        expect(heroImageFinder, findsOneWidget);

        final ctaFinder = find.widgetWithText(OutlinedButton, 'Mulai Sekarang');
        expect(ctaFinder, findsOneWidget);

        final ctaSize = tester.getSize(ctaFinder);
        expect(ctaSize.width, greaterThanOrEqualTo(224));
        expect(ctaSize.height, greaterThanOrEqualTo(54));

        final ctaWidget = tester.widget<OutlinedButton>(ctaFinder);
        expect(
          ctaWidget.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppColors.surface,
        );
      },
    );

    testWidgets(
      'menavigasi ke layar daftar akun (03-daftar-akun) saat tombol Mulai Sekarang ditekan dan mendukung callback kustom',
      (tester) async {
        var callbackCount = 0;

        await tester.pumpWidget(
          _buildLocalizedGettingStarted(onStartPressed: () => callbackCount++),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(OutlinedButton, 'Mulai Sekarang'));
        await tester.pump();
        expect(callbackCount, 1);

        final router = GoRouter(
          initialLocation: AppRoutes.gettingStarted,
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.gettingStarted,
              builder: (context, state) => const GettingStartedScreen(),
            ),
            GoRoute(
              path: AppRoutes.register,
              builder: (context, state) => const RegisterScreen(),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              theme: AppTheme.light,
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GettingStartedScreen), findsOneWidget);
        await tester.tap(find.widgetWithText(OutlinedButton, 'Mulai Sekarang'));
        await tester.pumpAndSettle();

        expect(find.byType(RegisterScreen), findsOneWidget);
      },
    );

    testWidgets(
      'memenuhi semantik aksesibel dan dapat dioperasikan dengan keyboard',
      (tester) async {
        var activated = false;

        await tester.pumpWidget(
          _buildLocalizedGettingStarted(onStartPressed: () => activated = true),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel('seporsee'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();

        expect(activated, isTrue);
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

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(2.0),
              ),
              child: const ProviderScope(
                child: SeporseeApp(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(GettingStartedScreen), findsOneWidget);
          expect(
            find.widgetWithText(OutlinedButton, 'Mulai Sekarang'),
            findsOneWidget,
          );
        }

        tester.view.reset();
      },
    );
  });
}
