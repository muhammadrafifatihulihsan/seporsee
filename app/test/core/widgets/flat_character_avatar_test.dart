import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/core/widgets/flat_character_avatar.dart';
import 'package:seporsee/core/widgets/seporsee_bottom_nav_bar.dart';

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
      }
    });
  });
}
