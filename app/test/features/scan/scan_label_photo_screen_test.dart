import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:seporsee/core/error/app_exception.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/features/history/domain/entities/journal_entry.dart';
import 'package:seporsee/features/scan/domain/entities/scan_models.dart';
import 'package:seporsee/features/scan/domain/repositories/scan_repository.dart';
import 'package:seporsee/features/scan/presentation/providers/scan_providers.dart';
import 'package:seporsee/features/scan/presentation/screens/scan_label_photo_screen.dart';

class _LabelRepository extends Fake implements ScanRepository {
  _LabelRepository({this.label});

  final Map<String, dynamic>? label;
  int uploads = 0;
  int analyses = 0;
  LabelScanInput? confirmedInput;
  bool saved = false;

  @override
  Future<Result<UploadedMediaResult>> uploadScanDraftMedia({
    required Uint8List bytes,
    required String contentType,
  }) async {
    uploads++;
    expect(contentType, 'image/jpeg');
    return Success(
      UploadedMediaResult(
        mediaId: 'draft',
        purpose: 'scan_draft',
        contentType: contentType,
        byteSize: bytes.length,
        expiresAt: DateTime.utc(2030),
      ),
    );
  }

  @override
  Future<Result<LabelPhotoAnalysis>> analyzeLabelPhoto(String mediaId) async {
    expect(mediaId, 'draft');
    analyses++;
    if (label case final value?) return Success(LabelPhotoAnalysis.fromJson(value));
    if (analyses == 1) {
      return const Failure(NetworkException());
    }
    return Success(
      LabelPhotoAnalysis.fromJson({
        'basis': null,
        'nutrients': <String, dynamic>{},
        'ingredients': 'Tepung terigu, gula',
      }),
    );
  }

  @override
  Future<Result<LabelScanSnapshot>> createLabelScan(LabelScanInput label) async => Success(
    LabelScanSnapshot(
      scanId: 'confirmed-label',
      revision: 1,
      status: 'needs_confirmation',
      productName: label.productName,
    ),
  );

  @override
  Future<Result<LabelScanSnapshot>> confirmLabelScan({
    required String scanId,
    required int expectedRevision,
    required LabelScanInput label,
  }) async {
    confirmedInput = label;
    return Success(
      LabelScanSnapshot(
        scanId: scanId,
        revision: expectedRevision + 1,
        status: 'confirmed',
        productName: label.productName,
      ),
    );
  }

  @override
  Future<Result<JournalEntry>> saveToJournal({
    required String scanId,
    required int scanRevision,
    required JournalMealType mealType,
    DateTime? consumedAt,
    ScanCapturedPhoto? photo,
  }) async {
    expect(scanId, 'confirmed-label');
    expect(scanRevision, 2);
    expect(mealType, JournalMealType.lunch);
    saved = true;
    return const Success(
      JournalEntry(
        id: 'label-entry',
        title: 'Minuman',
        mealType: JournalMealType.lunch,
        timeLabel: '',
        portionSummary: '',
        caloriesKcal: 12,
        dateGroupLabel: '',
        isToday: true,
        proteinGrams: 0,
        carbsGrams: 0,
        fatGrams: 0,
        aiNote: '',
        photoAssetPath: '',
      ),
    );
  }
}

Widget _app(_LabelRepository repository) {
  final router = GoRouter(
    initialLocation: '/label',
    routes: [
      GoRoute(
        path: '/label',
        builder: (_, _) => ScanLabelPhotoScreen(
          photo: ScanCapturedPhoto(
            bytes: img.encodeJpg(img.Image(width: 32, height: 32)),
            contentType: 'image/jpeg',
            fileName: 'label.jpg',
          ),
        ),
      ),
      GoRoute(
        path: '/history',
        builder: (_, _) => const Scaffold(body: Text('Riwayat tersimpan')),
      ),
    ],
  );
  addTearDown(router.dispose);
  return ProviderScope(
    overrides: [scanRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('label komposisi menunggu persetujuan dan memakai ulang unggahan saat gagal', (
    tester,
  ) async {
    final repository = _LabelRepository();
    await tester.pumpWidget(_app(repository));
    expect(repository.uploads, 0);
    expect(repository.analyses, 0);
    await tester.scrollUntilVisible(
      find.text('Analisis label'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Analisis label'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(repository.uploads, 1);
    expect(repository.analyses, 2);
    expect(find.text('Tepung terigu, gula'), findsOneWidget);
    expect(find.text('Angka gizi belum terbaca.'), findsOneWidget);
    expect(find.text('0 kkal'), findsNothing);
    expect(find.text('Ringkasan'), findsOneWidget);
  });

  testWidgets(
    'konfirmasi label minuman menjaga basis ml, angka nol, dan zat gizi yang tidak terbaca',
    (tester) async {
      final repository = _LabelRepository(
        label: {
          'productName': 'Minuman',
          'category': 'drink',
          'basis': '100ml',
          'servingUnit': 'ml',
          'servingAmount': '50',
          'nutrients': {'energyKcal': '25', 'sodiumMg': '0'},
        },
      );
      await tester.pumpWidget(_app(repository));
      await tester.enterText(find.byType(TextFormField).last, 'Diminum separuh botol');
      await tester.scrollUntilVisible(
        find.text('Analisis label'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Analisis label'));
      await tester.pumpAndSettle();
      expect(find.text('Per 100 ml'), findsOneWidget);
      expect(repository.confirmedInput, isNull);
      await tester.scrollUntilVisible(
        find.text('Tambahkan ke Jurnal'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambahkan ke Jurnal'));
      await tester.pumpAndSettle();
      expect(find.text('Periksa label dan porsi'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Simpan koreksi'),
        250,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Simpan koreksi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Makan siang'));
      await tester.pumpAndSettle();
      expect(repository.confirmedInput?.servingUnit, 'ml');
      expect(repository.confirmedInput?.servingAmount, '50');
      expect(repository.confirmedInput?.basis, '100ml');
      expect(repository.confirmedInput?.category, 'drink');
      expect(repository.confirmedInput?.description, 'Diminum separuh botol');
      expect(repository.confirmedInput?.nutrients, {'energyKcal': '25', 'sodiumMg': '0'});
      expect(repository.saved, isTrue);
      expect(find.text('Riwayat tersimpan'), findsOneWidget);
      expect(find.text('Tambahkan ke Jurnal'), findsNothing);
    },
  );

  testWidgets(
    'hasil analisis label mengikuti hierarki 4 tingkat dan rapi pada lebar 360 dp',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final repository = _LabelRepository(
        label: {
          'productName': 'Susu Oat Cokelat',
          'category': 'drink',
          'basis': 'serving',
          'servingUnit': 'ml',
          'servingAmount': '200',
          'packageServings': '2',
          'ingredients': 'Air, gandum oat, bubuk kakao, gula tebu, garam laut',
          'nutrients': {
            'energyKcal': '140',
            'carbohydrateG': '22',
            'proteinG': '4',
            'fatG': '3.5',
            'sugarG': '9',
            'fibreG': '2',
            'sodiumMg': '95',
          },
        },
      );
      await tester.pumpWidget(_app(repository));

      // Preset sajian 2 sajian memperbarui isian porsi.
      await tester.tap(find.text('2 sajian'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Analisis label'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Analisis label'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('scan_label_energy_hero')), findsOneWidget);
      expect(find.text('280 kkal'), findsOneWidget);
      expect(find.text('Per sajian'), findsOneWidget);
      expect(find.text('44 g'), findsOneWidget);
      expect(find.text('8 g'), findsOneWidget);
      expect(find.text('7 g'), findsOneWidget);
      expect(find.text('Gula'), findsOneWidget);
      expect(find.text('18 g'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('scan_result_calculation_note')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      final summary = find.byKey(const Key('scan_result_summary_spotlight'));
      final advice = find.byKey(const Key('scan_result_advice_card'));
      final notes = find.byKey(const Key('scan_result_calculation_note'));
      expect(summary, findsOneWidget);
      expect(advice, findsOneWidget);
      expect(notes, findsOneWidget);
      expect(tester.getTopLeft(summary).dy, lessThan(tester.getTopLeft(advice).dy));
      expect(tester.getTopLeft(advice).dy, lessThan(tester.getTopLeft(notes).dy));
    },
  );

  testWidgets(
    'tahap persiapan label mendukung stepper sajian, pilih kategori visual, dan dikte suara STT',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
      final platform = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <String>[];
      platform.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return true;
      });
      addTearDown(() => platform.setMockMethodCallHandler(channel, null));

      Future<void> emitSpeech(String words, int resultType) async {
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

      final repository = _LabelRepository(
        label: {
          'productName': 'Teh Hijau Kemasan',
          'basis': 'serving',
          'servingUnit': 'ml',
          'servingAmount': '250',
          'nutrients': {'energyKcal': '60'},
        },
      );
      await tester.pumpWidget(_app(repository));

      // Stepper tambah sajian: 1 -> 1.5
      await tester.tap(find.byKey(const Key('scan_label_servings_plus')));
      await tester.pump();
      expect(find.text('1.5'), findsOneWidget);

      // Pilih kategori visual satu ketuk.
      await tester.ensureVisible(find.text('Minuman'));
      await tester.tap(find.text('Minuman'));
      await tester.pump();

      // Dikte suara STT pada kolom deskripsi tambahan.
      await tester.ensureVisible(find.byKey(const Key('scan_label_mic_button')));
      await tester.tap(find.byKey(const Key('scan_label_mic_button')));
      await tester.pumpAndSettle();
      expect(calls, containsAllInOrder(['initialize', 'listen']));
      await emitSpeech('diminum dingin', 0);
      expect(find.text('diminum dingin'), findsOneWidget);

      await tester.tap(find.byKey(const Key('scan_label_mic_button')));
      await tester.pump();
      expect(calls, contains('stop'));
      await emitSpeech('diminum dingin tanpa es', 2);
      expect(find.text('diminum dingin tanpa es'), findsOneWidget);
      expect(find.text('Sedang mendengarkan...'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
