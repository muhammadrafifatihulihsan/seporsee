import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_portion_confirm_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const ScanPortionConfirmScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 13 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Detail makanan'), findsOneWidget);
    expect(find.text('Foto ulang'), findsOneWidget);
    expect(find.text('Foto'), findsOneWidget);
    expect(find.text('Detail'), findsOneWidget);
    expect(find.text('Hasil'), findsOneWidget);
    expect(find.text('Makanan terdeteksi'), findsOneWidget);
    expect(find.text('Foto siap dianalisis AI'), findsOneWidget);
    expect(find.text('Cari di katalog pangan'), findsNothing);
    expect(find.text('Ukuran porsi'), findsOneWidget);
    expect(find.text('Cara pengolahan'), findsOneWidget);
    expect(find.text('Deskripsi tambahan'), findsOneWidget);
    expect(find.text('Analisis dengan AI'), findsOneWidget);

    // Ketuk opsi ukuran porsi dan cara pengolahan.
    await tester.tap(find.text('Besar'));
    await tester.pump();
    await tester.tap(find.text('Dipanggang'));
    await tester.pump();

    // Ketuk tombol Foto ulang.
    await tester.tap(find.text('Foto ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Membuka kamera untuk foto ulang'), findsOneWidget);
  });

  testWidgets('berhenti dikte mengisi hasil final dan mempertahankan teks yang sudah ada', (
    tester,
  ) async {
    const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
    final platform = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    platform.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
    addTearDown(() => platform.setMockMethodCallHandler(channel, null));

    Future<void> emit(String words, int resultType) async {
      await platform.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          MethodCall(
            'textRecognition',
            jsonEncode({
              'alternates': [
                {'recognizedWords': words, 'confidence': 0.95},
              ],
              'resultType': resultType,
            }),
          ),
        ),
        null,
      );
      await tester.pump();
    }

    await tester.pumpWidget(buildTestApp());
    final field = find.byType(TextField).last;
    await tester.ensureVisible(field);
    await tester.enterText(field, 'Nasi setengah porsi,');
    tester.testTextInput.hide();
    const mic = Key('scan_portion_mic_button');
    await tester.ensureVisible(find.byKey(mic));
    await tester.tap(find.byKey(mic));
    await tester.pumpAndSettle();
    expect(calls, containsAllInOrder(['initialize', 'listen']));
    await emit('ayam', 0);
    expect(find.text('Nasi setengah porsi, ayam'), findsOneWidget);

    await tester.tap(find.byKey(mic));
    await tester.pump();
    expect(calls, contains('stop'));
    await emit('ayam goreng', 2);
    expect(find.text('Nasi setengah porsi, ayam goreng'), findsOneWidget);
    expect(find.text('Sedang mendengarkan...'), findsNothing);
  });
}
