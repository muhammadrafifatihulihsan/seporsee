import 'dart:convert';

/// Satu event dari respons Server-Sent Events (`text/event-stream`).
final class SseEvent {
  /// Membuat instans [SseEvent] dengan nama [event] dan muatan [data].
  const SseEvent({
    required this.event,
    required this.data,
  });

  /// Nama event SSE (mis. `status`, `delta`, `done`, `error`).
  final String event;

  /// Payload data mentah (umumnya string JSON).
  final String data;

  /// Menguraikan [data] sebagai objek JSON, atau `null` bila bukan JSON objek.
  Map<String, dynamic>? get jsonData {
    try {
      final decoded = jsonDecode(data);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}

/// Mengubah aliran byte UTF-8 `text/event-stream` menjadi aliran [SseEvent].
Stream<SseEvent> parseSseByteStream(Stream<List<int>> byteStream) async* {
  var currentEvent = 'message';
  final dataLines = <String>[];

  await for (final line in byteStream.transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.isEmpty) {
      if (dataLines.isNotEmpty) {
        yield SseEvent(event: currentEvent, data: dataLines.join('\n'));
        dataLines.clear();
      }
      currentEvent = 'message';
      continue;
    }
    if (line.startsWith(':')) {
      continue;
    }
    if (line.startsWith('event:')) {
      currentEvent = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      final raw = line.substring(5);
      dataLines.add(raw.startsWith(' ') ? raw.substring(1) : raw);
    }
  }

  if (dataLines.isNotEmpty) {
    yield SseEvent(event: currentEvent, data: dataLines.join('\n'));
  }
}
