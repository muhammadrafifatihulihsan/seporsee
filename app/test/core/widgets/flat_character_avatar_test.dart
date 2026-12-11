import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/core/widgets/flat_character_avatar.dart';
import 'package:seporsee/core/widgets/flat_food_illustration.dart';
import 'package:seporsee/core/widgets/seporsee_bottom_nav_bar.dart';
import 'package:seporsee/core/widgets/seporsee_skeleton.dart';
import 'package:seporsee/core/widgets/seporsee_top_app_bar.dart';
import 'package:seporsee/features/scan/presentation/widgets/scan_gate_dialog.dart';

void main() {
  group('FlatCharacterAvatar', () {
    test('memilih indeks deterministik dalam rentang 0..7 untuk setiap seed', () {
      final first = FlatCharacterAvatar.indexForSeed('rafi@seporsee.id');
      final again = FlatCharacterAvatar.indexForSeed('  RAFI@SEPORSEE.ID ');
      expect(first, equals(again));
      expect(first, inInclusiveRange(0, FlatCharacterAvatar.characterCount - 1));
    });

    testWidgets('merender seluruh 8 variasi karakter flat tanpa galat', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (var i = 0; i < FlatCharacterAvatar.characterCount; i++)
                  FlatCharacterAvatar(
                    seed: 'user-$i',
                    characterIndex: i,
                    size: 56,
                  ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(FlatCharacterAvatar), findsNWidgets(FlatCharacterAvatar.characterCount));
      expect(tester.takeException(), isNull);
    });
  });

  group('SeporseeBottomNavBar', () {
    testWidgets('merender seluruh 5 state aktif tanpa overflow pada layar 360dp', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final tab in SeporseeNavTab.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              bottomNavigationBar: SeporseeBottomNavBar(
                activeTab: tab,
                onTabSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        // Tab samping non-aktif hanya menampilkan ikon, sedangkan tab aktif menampilkan teks
        // dengan ukuran konsisten (`11.5px`) tanpa menyusut.
        for (final sideTab in const <SeporseeNavTab>[
          SeporseeNavTab.home,
          SeporseeNavTab.assistant,
          SeporseeNavTab.history,
          SeporseeNavTab.profile,
        ]) {
          if (tab == sideTab) {
            final textWidget = tester.widget<Text>(find.text(sideTab.label));
            expect(textWidget.style?.fontSize, equals(11.5));
          } else {
            expect(find.text(sideTab.label), findsNothing);
          }
        }
      }
    });
  });

  group('SeporseeTopAppBar, Skeletons & ScanGateDialog', () {
    testWidgets('merender seluruh skeleton loading tanpa galat', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              appBar: SeporseeTopAppBar(),
              body: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    HomeSkeletonView(),
                    AssistantSkeletonView(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(SeporseeTopAppBar), findsOneWidget);
      expect(find.byType(HomeSkeletonView), findsOneWidget);
      expect(find.byType(AssistantSkeletonView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('menampilkan popup peringatan ML Kit untuk foto non-makanan dan non-label', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: <Widget>[
                  ElevatedButton(
                    onPressed: () => showScanGateRejectionDialog(
                      context,
                      kind: ScanGateRejectionKind.notFood,
                      detectedLabels: const <String>['Laptop', 'Desk'],
                    ),
                    child: const Text('Uji Non-Makanan'),
                  ),
                  ElevatedButton(
                    onPressed: () => showScanGateRejectionDialog(
                      context,
                      kind: ScanGateRejectionKind.notNutritionLabel,
                    ),
                    child: const Text('Uji Non-Label'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Uji Non-Makanan'));
      await tester.pumpAndSettle();
      expect(find.text('Foto belum terbaca'), findsOneWidget);
      expect(find.text('Terdeteksi di foto: Laptop, Desk'), findsOneWidget);
      await tester.tap(find.byKey(const Key('scan_gate_retake_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('scan_gate_rejection_dialog')), findsNothing);

      await tester.tap(find.text('Uji Non-Label'));
      await tester.pumpAndSettle();
      expect(find.text('Tulisan kemasan belum terbaca'), findsOneWidget);
      await tester.tap(find.byKey(const Key('scan_gate_retake_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('scan_gate_rejection_dialog')), findsNothing);
    });
  });

  group('FlatFoodIllustration', () {
    test('memilih variasi ilustrasi cerdas berdasarkan kata kunci makanan', () {
      expect(
        FlatFoodIllustration.resolveVariant(title: 'Nasi Ayam Goreng & Tumis'),
        equals(FlatFoodVariant.riceBowl),
      );
      expect(
        FlatFoodIllustration.resolveVariant(title: 'Susu Kedelai Rendah Gula'),
        equals(FlatFoodVariant.beverageGlass),
      );
      expect(
        FlatFoodIllustration.resolveVariant(title: 'Biskuit Gandum Oat'),
        equals(FlatFoodVariant.snackPack),
      );
      expect(
        FlatFoodIllustration.resolveVariant(title: 'Tempe Goreng & Salad'),
        equals(FlatFoodVariant.saladPlate),
      );
      expect(
        FlatFoodIllustration.resolveVariant(title: 'Soto Ayam Kuah Bening'),
        equals(FlatFoodVariant.soupBowl),
      );
    });

    testWidgets('merender seluruh 6 variasi ilustrasi makanan flat tanpa galat', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final variant in FlatFoodVariant.values)
                  FlatFoodIllustration(
                    title: variant.label,
                    variant: variant,
                    size: 56,
                  ),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(FlatFoodIllustration), findsNWidgets(FlatFoodVariant.values.length));
      expect(tester.takeException(), isNull);
    });
  });
}
