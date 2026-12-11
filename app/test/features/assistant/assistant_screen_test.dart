import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as image;
import 'package:image_picker/image_picker.dart';
import 'package:seporsee/app/router/app_router.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/core/network/network_providers.dart';
import 'package:seporsee/features/assistant/domain/entities/assistant_models.dart';
import 'package:seporsee/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:seporsee/features/assistant/presentation/providers/assistant_providers.dart';
import 'package:seporsee/features/assistant/presentation/screens/assistant_screen.dart';
import 'package:seporsee/features/scan/domain/entities/scan_models.dart';
import 'package:seporsee/features/scan/domain/repositories/scan_repository.dart';
import 'package:seporsee/features/scan/presentation/providers/scan_providers.dart';

void main() {
  testWidgets('teks biasa membuka konsultasi dan foto hanya dikirim dalam pasangan sejenis', (
    tester,
  ) async {
    final chat = _ChatRepository();
    final uploads = _ScanRepository();
    final gallery = _CanceledGallery();
    final container = ProviderContainer(
      overrides: [
        assistantRepositoryProvider.overrideWithValue(chat),
        scanRepositoryProvider.overrideWithValue(uploads),
        scanImagePickerProvider.overrideWithValue(gallery),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(authSessionProvider.notifier)
        .syncFromStorage(
          AuthSession(
            accountId: 'acc-1',
            accessToken: 'access',
            refreshToken: 'refresh',
            accessExpiresAt: DateTime.utc(2027),
            refreshExpiresAt: DateTime.utc(2027),
          ),
        );

    var nextKind = ScanPhotoKind.meal;
    final router = GoRouter(
      initialLocation: AppRoutes.assistant,
      routes: [
        GoRoute(path: AppRoutes.assistant, builder: (_, _) => const AssistantScreen()),
        GoRoute(
          path: '${AppRoutes.assistant}/photo',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop<ScanComparisonPhoto>((
                kind: nextKind,
                photo: ScanCapturedPhoto(
                  bytes: image.encodePng(image.Image(width: 2, height: 2)),
                  contentType: 'image/png',
                  fileName: 'scan.png',
                ),
              )),
              child: const Text('Pakai foto'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    const send = Key('assistant_send_button');
    expect(find.text('Menu sebelumnya pepes tahu.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Ada ide makan siang?');
    await tester.tap(find.byKey(send));
    await tester.pumpAndSettle();
    expect(find.text('Ada ide makan siang?'), findsOneWidget);
    expect(chat.lastMode, AssistantMode.consultation);
    expect(chat.lastConversationId, 'last-room');
    final reply = tester.widget<SelectableText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            (widget.textSpan?.toPlainText().contains('pepes tahu 🙂') ?? false),
      ),
    );
    expect(reply.textSpan?.toPlainText(), 'Coba pepes tahu 🙂\n\n• Tambah sayur.');
    expect(
      reply.textSpan?.children?.whereType<TextSpan>(),
      contains(
        isA<TextSpan>()
            .having((span) => span.text, 'text', 'pepes tahu')
            .having((span) => span.style?.fontWeight, 'weight', FontWeight.w700),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Ini draf chat.');
    await tester.tap(find.byTooltip('Lampirkan foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();
    expect(gallery.opens, 1);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.assistant);
    expect(find.text('Ini draf chat.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');

    Future<void> attach() async {
      await tester.tap(find.byTooltip('Lampirkan foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ambil foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pakai foto'));
      await tester.pumpAndSettle();
    }

    await attach();
    expect(find.text('Tambahkan foto hidangan lain'), findsOneWidget);
    expect(tester.widget<IconButton>(find.byKey(send)).onPressed, isNull);
    expect(uploads.count, 0);

    nextKind = ScanPhotoKind.product;
    await attach();
    expect(find.text('Pilih dua foto sejenis'), findsOneWidget);
    expect(uploads.count, 0);
    await tester.tap(find.text('Pilih ulang'));
    await tester.pumpAndSettle();

    nextKind = ScanPhotoKind.meal;
    await attach();
    expect(find.text('Foto 2'), findsOneWidget);
    expect(uploads.count, 0);
    await tester.tap(find.byKey(send));
    await tester.pumpAndSettle();
    expect(chat.lastMode, AssistantMode.comparison);
    expect(chat.lastPhotos, [(mediaId: '1', kind: 'meal'), (mediaId: '2', kind: 'meal')]);
    expect(find.text('Bandingkan dua foto ini.'), findsOneWidget);
  });
}

final class _CanceledGallery extends Fake implements ImagePicker {
  int opens = 0;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    expect(source, ImageSource.gallery);
    expect(requestFullMetadata, isFalse);
    opens++;
    return null;
  }
}

final class _ChatRepository extends Fake implements AssistantRepository {
  AssistantMode? lastMode;
  String? lastConversationId;
  List<({String mediaId, String kind})>? lastPhotos;
  var _messages = 0;

  final priorRoom = AssistantConversationSummary(
    conversationId: 'last-room',
    mode: AssistantMode.consultation,
    title: 'Pepes tahu',
    updatedAt: DateTime.utc(2026),
  );

  @override
  Future<Result<List<AssistantConversationSummary>>> listConversations({int limit = 20}) async =>
      Success([priorRoom]);

  @override
  Future<Result<AssistantConversationDetail>> getConversation(String conversationId) async =>
      Success(
        AssistantConversationDetail(
          conversation: priorRoom,
          messages: [
            AssistantChatMessage(
              messageId: 'previous',
              role: 'user',
              mode: AssistantMode.consultation,
              content: 'Menu sebelumnya pepes tahu.',
              createdAt: DateTime.utc(2026),
            ),
          ],
          preferenceProposals: [],
        ),
      );

  @override
  Future<Result<AssistantConversationSummary>> createConversation({
    required AssistantMode mode,
    String? title,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
  }) async => Success(
    AssistantConversationSummary(
      conversationId: 'conversation',
      mode: mode,
      title: title ?? '',
      updatedAt: DateTime.utc(2026),
    ),
  );

  @override
  Stream<AssistantStreamUpdate> streamMessage({
    required String conversationId,
    required AssistantMode mode,
    required String message,
    String? scanId,
    int? scanRevision,
    String? journalEntryId,
    List<({String mediaId, String kind})> photos = const [],
  }) async* {
    lastMode = mode;
    lastConversationId = conversationId;
    lastPhotos = photos;
    yield AssistantStreamDone(
      userMessage: AssistantChatMessage(
        messageId: '${++_messages}',
        role: 'user',
        mode: mode,
        content: message,
        createdAt: DateTime.utc(2026),
      ),
      assistantMessage: AssistantChatMessage(
        messageId: '${++_messages}',
        role: 'assistant',
        mode: mode,
        content: r'Coba **pepes tahu** 🙂\n\n- Tambah sayur.',
        createdAt: DateTime.utc(2026),
      ),
    );
  }
}

final class _ScanRepository extends Fake implements ScanRepository {
  int count = 0;

  @override
  Future<Result<UploadedMediaResult>> uploadScanDraftMedia({
    required Uint8List bytes,
    required String contentType,
  }) async => Success(
    UploadedMediaResult(
      mediaId: '${++count}',
      purpose: 'scan_draft',
      contentType: contentType,
      byteSize: bytes.length,
      expiresAt: DateTime.utc(2026),
    ),
  );
}
