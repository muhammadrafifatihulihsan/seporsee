import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seporsee/core/theme/app_theme.dart';
import 'package:seporsee/features/assistant/presentation/screens/assistant_screen.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      theme: AppTheme.light,
      home: const AssistantScreen(),
    );
  }

  testWidgets('menampilkan seluruh elemen Desain 11 dan menu dapat ditekan', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Asisten Gizi AI'), findsOneWidget);
    expect(find.text('Siap konsultasi gizi & perbandingan'), findsOneWidget);
    expect(
      find.text('Bandingkan protein tempe goreng dan tempe rebus per 100 gram.'),
      findsOneWidget,
    );
    expect(find.text('Perkiraan perbandingan per 100 g:'), findsOneWidget);
    expect(find.text('Salin jawaban'), findsOneWidget);
    expect(find.text('Lanjut tanya'), findsOneWidget);
    expect(find.text('Bandingkan makanan'), findsOneWidget);
    expect(find.text('Konsultasi tanya biasa'), findsOneWidget);

    // Ketuk tombol Salin jawaban.
    await tester.ensureVisible(find.text('Salin jawaban'));
    await tester.tap(find.text('Salin jawaban'));
    await tester.pumpAndSettle();
    expect(find.text('Jawaban disalin ke papan klip'), findsOneWidget);

    // Tutup snackbar agar tidak menutupi tombol kirim saat uji ketuk.
    ScaffoldMessenger.of(tester.element(find.byType(AssistantScreen))).clearSnackBars();
    await tester.pumpAndSettle();

    // Ketuk mode Konsultasi tanya biasa.
    await tester.tap(find.text('Konsultasi tanya biasa'));
    await tester.pump();

    // Ketik dan kirim pesan baru.
    await tester.enterText(find.byType(TextField), 'Bagaimana dengan tahu?');
    await tester.tap(find.byKey(const Key('assistant_send_button')));
    await tester.pumpAndSettle();
    expect(find.text('Bagaimana dengan tahu?'), findsOneWidget);
  });
}
