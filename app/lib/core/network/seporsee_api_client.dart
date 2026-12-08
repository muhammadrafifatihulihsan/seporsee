import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../auth/auth_session.dart';
import '../auth/session_storage.dart';
import '../error/app_exception.dart';
import 'api_endpoints.dart';
import 'sse_event.dart';

/// Klien HTTP terpusat untuk seluruh komunikasi antara `app/` dan Fastify `api/`.
///
/// Menangani:
/// - Resolusi URI & query parameters terhadap [baseUri]
/// - Header `Authorization: Bearer` otomatis untuk endpoint terautentikasi
/// - **Single-flight refresh mutex** ketika server merespons `401`, agar
///   panggilan paralel tidak memicu reuse-revocation token pada backend
/// - Pemetaan amplop galat Fastify `{ error, message, requestId }` ke [ApiException]
/// - Unggah/unduh biner privat (`image/jpeg`, `image/png`) dan streaming SSE
final class SeporseeApiClient {
  /// Membuat klien HTTP [SeporseeApiClient] dengan penyimpanan sesi dan mutex refresh.
  SeporseeApiClient({
    required this.baseUri,
    required this.httpClient,
    required this.sessionStorage,
    this.requestTimeout = const Duration(seconds: 25),
    this.onSessionUpdated,
    this.onSessionExpired,
  });

  /// URI dasar backend (mis. `http://127.0.0.1:8888`, `http://10.0.2.2:8888`, atau `https://api.rafitesting.cloud`).
  final Uri baseUri;

  /// Instans [http.Client] yang digunakan untuk mengirim permintaan HTTP.
  final http.Client httpClient;

  /// Penyimpanan terenkripsi untuk membaca, merotasi, dan menghapus token sesi.
  final SessionStorage sessionStorage;

  /// Batas waktu permintaan standar agar selaras dengan `requestTimeout` Fastify (30 dtk).
  final Duration requestTimeout;

  /// Callback opsional ketika sesi berhasil disimpan/dirotasi.
  final void Function(AuthSession session)? onSessionUpdated;

  /// Callback opsional ketika sesi dicabut atau refresh token gagal (`401`).
  final void Function()? onSessionExpired;

  Completer<AuthSession?>? _refreshCompleter;

  /// Membangun URI lengkap dari [path] relatif dan [queryParameters] opsional.
  Uri resolveUri(String path, {Map<String, String>? queryParameters}) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final resolved = baseUri.resolve(normalizedPath);
    if (queryParameters == null || queryParameters.isEmpty) {
      return resolved;
    }
    return resolved.replace(
      queryParameters: <String, String>{
        ...resolved.queryParameters,
        ...queryParameters,
      },
    );
  }

  /// Menjalankan `GET` yang mengembalikan objek JSON.
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
  }) async {
    final response = await _sendWithAuthRetry(
      authenticated: authenticated,
      execute: (accessToken) => httpClient.get(
        resolveUri(path, queryParameters: queryParameters),
        headers: _buildHeaders(accessToken: accessToken, extra: headers),
      ),
    );
    return _decodeJsonObject(response);
  }

  /// Menjalankan `POST` dengan payload JSON dan mengembalikan objek JSON.
  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
  }) async {
    final encoded = body == null ? null : jsonEncode(body);
    final response = await _sendWithAuthRetry(
      authenticated: authenticated,
      execute: (accessToken) => httpClient.post(
        resolveUri(path, queryParameters: queryParameters),
        headers: _buildHeaders(
          accessToken: accessToken,
          contentType: encoded == null ? null : 'application/json; charset=utf-8',
          extra: headers,
        ),
        body: encoded,
      ),
    );
    return _decodeJsonObject(response);
  }

  /// Menjalankan `POST` yang mengharapkan respons tanpa isi (`204 No Content`).
  Future<void> postNoContent(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
  }) async {
    final encoded = body == null ? null : jsonEncode(body);
    final response = await _sendWithAuthRetry(
      authenticated: authenticated,
      execute: (accessToken) => httpClient.post(
        resolveUri(path, queryParameters: queryParameters),
        headers: _buildHeaders(
          accessToken: accessToken,
          contentType: encoded == null ? null : 'application/json; charset=utf-8',
          extra: headers,
        ),
        body: encoded,
      ),
    );
    _ensureSuccess(response);
  }

  /// Menjalankan `PATCH` dengan payload JSON dan mengembalikan objek JSON.
  Future<Map<String, dynamic>> patchJson(
    String path, {
    required Object body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
  }) async {
    final encoded = jsonEncode(body);
    final response = await _sendWithAuthRetry(
      authenticated: authenticated,
      execute: (accessToken) => httpClient.patch(
        resolveUri(path, queryParameters: queryParameters),
        headers: _buildHeaders(
          accessToken: accessToken,
          contentType: 'application/json; charset=utf-8',
          extra: headers,
        ),
        body: encoded,
      ),
    );
    return _decodeJsonObject(response);
  }

  /// Menjalankan `DELETE` yang mengembalikan objek JSON.
  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
  }) async {
    final response = await _sendWithAuthRetry(
      authenticated: authenticated,
      execute: (accessToken) => httpClient.delete(
        resolveUri(path, queryParameters: queryParameters),
        headers: _buildHeaders(accessToken: accessToken, extra: headers),
      ),
    );
    return _decodeJsonObject(response);
  }

  /// Menjalankan `DELETE` yang mengharapkan respons tanpa isi (`204 No Content`).
  Future<void> deleteNoContent(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
  }) async {
    final response = await _sendWithAuthRetry(
      authenticated: authenticated,
      execute: (accessToken) => httpClient.delete(
        resolveUri(path, queryParameters: queryParameters),
        headers: _buildHeaders(accessToken: accessToken, extra: headers),
      ),
    );
    _ensureSuccess(response);
  }

  /// Mengunggah byte biner mentah (`image/jpeg` atau `image/png`) sesuai kontrak `/v1/media/uploads`.
  Future<Map<String, dynamic>> uploadBinary(
    String path, {
    required Uint8List bytes,
    required String contentType,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async {
    final response = await _sendWithAuthRetry(
      authenticated: authenticated,
      execute: (accessToken) => httpClient.post(
        resolveUri(path, queryParameters: queryParameters),
        headers: _buildHeaders(accessToken: accessToken, contentType: contentType),
        body: bytes,
      ),
    );
    return _decodeJsonObject(response);
  }

  /// Mengunduh byte biner terautentikasi (mis. foto privat `/v1/media/:id/content`).
  Future<Uint8List> downloadBinary(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async {
    final response = await _sendWithAuthRetry(
      authenticated: authenticated,
      execute: (accessToken) => httpClient.get(
        resolveUri(path, queryParameters: queryParameters),
        headers: _buildHeaders(
          accessToken: accessToken,
          accept: 'image/jpeg, image/png, application/octet-stream',
        ),
      ),
    );
    _ensureSuccess(response);
    return response.bodyBytes;
  }

  /// Membuka aliran SSE (`POST` → `text/event-stream`) untuk Asisten Gizi AI.
  Stream<SseEvent> streamPostSse(
    String path, {
    required Object body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async* {
    Future<http.StreamedResponse> open(String? accessToken) async {
      final request = http.Request('POST', resolveUri(path, queryParameters: queryParameters))
        ..headers.addAll(
          _buildHeaders(
            accessToken: accessToken,
            contentType: 'application/json; charset=utf-8',
            accept: 'text/event-stream',
          ),
        )
        ..body = jsonEncode(body);
      return httpClient.send(request).timeout(requestTimeout);
    }

    String? accessToken;
    AuthSession? initialSession;
    if (authenticated) {
      initialSession = await sessionStorage.readSession();
      if (initialSession == null) {
        throw const ApiException(
          statusCode: 401,
          code: 'UNAUTHORIZED',
          message: 'Sesi tidak valid. Masuk kembali untuk melanjutkan.',
        );
      }
      if (initialSession.isAccessExpired()) {
        initialSession = await refreshSession(failedAccessToken: initialSession.accessToken);
      }
      accessToken = initialSession?.accessToken;
    }

    http.StreamedResponse streamed;
    try {
      streamed = await open(accessToken);
    } on TimeoutException catch (error) {
      throw NetworkException(
        message: 'Waktu tunggu koneksi ke layanan seporsee habis. Coba lagi.',
        code: 'timeout',
        cause: error,
      );
    } catch (error) {
      throw NetworkException(cause: error);
    }

    if (authenticated && streamed.statusCode == 401) {
      await streamed.stream.drain<void>();
      final refreshed = await refreshSession(failedAccessToken: accessToken);
      if (refreshed == null) {
        throw const ApiException(
          statusCode: 401,
          code: 'UNAUTHORIZED',
          message: 'Sesi telah berakhir. Masuk kembali untuk melanjutkan.',
        );
      }
      try {
        streamed = await open(refreshed.accessToken);
      } on TimeoutException catch (error) {
        throw NetworkException(
          message: 'Waktu tunggu koneksi ke layanan seporsee habis. Coba lagi.',
          code: 'timeout',
          cause: error,
        );
      } catch (error) {
        throw NetworkException(cause: error);
      }
    }

    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      final bodyText = await streamed.stream.bytesToString();
      throw _parseApiError(streamed.statusCode, bodyText);
    }

    yield* parseSseByteStream(streamed.stream);
  }

  /// Menjalankan rotasi token tunggal (single-flight) menggunakan `POST /v1/auth/refresh`.
  ///
  /// Jika beberapa permintaan gagal `401` secara bersamaan, hanya satu panggilan
  /// `/v1/auth/refresh` yang dikirim agar tidak memicu deteksi reuse di server.
  Future<AuthSession?> refreshSession({String? failedAccessToken}) async {
    final inFlight = _refreshCompleter;
    if (inFlight != null) {
      return inFlight.future;
    }

    // Tetapkan completer secara sinkron sebelum await pertama agar panggilan paralel
    // tidak pernah mengirim dua permintaan `/v1/auth/refresh` bersamaan.
    final completer = Completer<AuthSession?>();
    _refreshCompleter = completer;

    try {
      final current = await sessionStorage.readSession();
      if (current == null) {
        onSessionExpired?.call();
        completer.complete(null);
        return null;
      }
      if (failedAccessToken != null && current.accessToken != failedAccessToken) {
        completer.complete(current);
        return current;
      }
      if (current.isRefreshExpired()) {
        await sessionStorage.clearSession();
        onSessionExpired?.call();
        completer.complete(null);
        return null;
      }

      final response = await httpClient
          .post(
            resolveUri(ApiEndpoints.authRefresh),
            headers: const <String, String>{
              'accept': 'application/json',
              'content-type': 'application/json; charset=utf-8',
            },
            body: jsonEncode(<String, String>{'refreshToken': current.refreshToken}),
          )
          .timeout(requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = _decodeJsonObject(response);
        final nextSession = AuthSession.fromJson(decoded);
        await sessionStorage.writeSession(nextSession);
        onSessionUpdated?.call(nextSession);
        completer.complete(nextSession);
        return nextSession;
      }

      if (response.statusCode == 401 || response.statusCode == 400) {
        await sessionStorage.clearSession();
        onSessionExpired?.call();
        completer.complete(null);
        return null;
      }

      final error = _parseApiError(response.statusCode, response.body);
      completer.completeError(error);
      throw error;
    } on AppException catch (error) {
      if (!completer.isCompleted) {
        completer.completeError(error);
      }
      rethrow;
    } on TimeoutException catch (error) {
      final netErr = NetworkException(
        message: 'Waktu tunggu pembaruan sesi habis. Periksa koneksi Anda.',
        code: 'timeout',
        cause: error,
      );
      if (!completer.isCompleted) {
        completer.completeError(netErr);
      }
      throw netErr;
    } catch (error) {
      final netErr = NetworkException(cause: error);
      if (!completer.isCompleted) {
        completer.completeError(netErr);
      }
      throw netErr;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<http.Response> _sendWithAuthRetry({
    required bool authenticated,
    required Future<http.Response> Function(String? accessToken) execute,
  }) async {
    String? accessToken;
    if (authenticated) {
      var session = await sessionStorage.readSession();
      if (session == null) {
        throw const ApiException(
          statusCode: 401,
          code: 'UNAUTHORIZED',
          message: 'Sesi tidak valid. Masuk kembali untuk melanjutkan.',
        );
      }
      if (session.isAccessExpired()) {
        session = await refreshSession(failedAccessToken: session.accessToken);
        if (session == null) {
          throw const ApiException(
            statusCode: 401,
            code: 'UNAUTHORIZED',
            message: 'Sesi telah berakhir. Masuk kembali untuk melanjutkan.',
          );
        }
      }
      accessToken = session.accessToken;
    }

    var response = await _runGuarded(() => execute(accessToken));
    if (authenticated && response.statusCode == 401) {
      final refreshed = await refreshSession(failedAccessToken: accessToken);
      if (refreshed == null) {
        throw _parseApiError(response.statusCode, response.body);
      }
      response = await _runGuarded(() => execute(refreshed.accessToken));
      if (response.statusCode == 401) {
        await sessionStorage.clearSession();
        onSessionExpired?.call();
      }
    }
    return response;
  }

  Future<http.Response> _runGuarded(Future<http.Response> Function() action) async {
    try {
      return await action().timeout(requestTimeout);
    } on TimeoutException catch (error) {
      throw NetworkException(
        message: 'Waktu tunggu koneksi ke layanan seporsee habis. Coba lagi.',
        code: 'timeout',
        cause: error,
      );
    } catch (error) {
      if (error is AppException) rethrow;
      throw NetworkException(cause: error);
    }
  }

  Map<String, String> _buildHeaders({
    String? accessToken,
    String? contentType,
    String accept = 'application/json',
    Map<String, String>? extra,
  }) {
    final headers = <String, String>{
      'accept': accept,
      'content-type': ?contentType,
      if (accessToken != null) 'authorization': 'Bearer $accessToken',
      ...?extra,
    };
    return headers;
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw _parseApiError(response.statusCode, response.body);
  }

  Map<String, dynamic> _decodeJsonObject(http.Response response) {
    _ensureSuccess(response);
    if (response.body.isEmpty) {
      return const <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const UnexpectedException(
        message: 'Format respons layanan seporsee tidak dikenali.',
        code: 'invalid_response_format',
      );
    } catch (error) {
      if (error is AppException) rethrow;
      throw UnexpectedException(
        message: 'Format respons layanan seporsee tidak dapat dibaca.',
        code: 'invalid_json',
        cause: error,
      );
    }
  }

  ApiException _parseApiError(int statusCode, String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final code = decoded['error'] as String? ?? 'HTTP_$statusCode';
        final message = decoded['message'] as String? ?? _fallbackMessage(statusCode);
        final requestId = decoded['requestId'] as String?;
        return ApiException(
          statusCode: statusCode,
          code: code,
          message: message,
          requestId: requestId,
        );
      }
    } catch (_) {
      // Fallback ke pesan default berdasarkan kode status HTTP.
    }
    return ApiException(
      statusCode: statusCode,
      code: 'HTTP_$statusCode',
      message: _fallbackMessage(statusCode),
    );
  }

  String _fallbackMessage(int statusCode) {
    return switch (statusCode) {
      400 => 'Permintaan tidak valid. Periksa kembali masukan Anda.',
      401 => 'Sesi tidak valid. Masuk kembali untuk melanjutkan.',
      404 => 'Data atau layanan yang diminta tidak ditemukan.',
      409 => 'Informasi telah berubah. Muat ulang lalu coba lagi.',
      410 => 'Foto di server sudah kedaluwarsa atau dihapus.',
      413 => 'Ukuran berkas melebihi batas maksimum.',
      415 => 'Format berkas tidak didukung.',
      429 => 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.',
      503 => 'Layanan belum siap. Coba lagi nanti.',
      _ => 'Terjadi kesalahan pada layanan. Silakan coba lagi.',
    };
  }
}
