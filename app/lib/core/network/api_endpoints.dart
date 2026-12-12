/// Mendefinisikan jalur endpoint HTTP yang disediakan oleh backend `api/`.
///
/// Kontrak jalur ini diselaraskan 1:1 dengan seluruh definisi rute OpenAPI pada
/// paket `@seporsee/api`.
abstract final class ApiEndpoints {
  /// Endpoint akar yang mengembalikan penanda layanan backend.
  static const String root = '/';

  /// Endpoint pemeriksa kesehatan (liveness) backend seporsee.
  static const String health = '/health';

  /// Endpoint pemeriksa kesiapan koneksi database (readiness).
  static const String ready = '/ready';

  /// Endpoint versi aktif dokumen Syarat & Ketentuan serta Kebijakan Privasi.
  static const String legalCurrent = '/v1/legal/current';

  /// Endpoint pendaftaran akun baru dengan email dan kata sandi.
  static const String authRegister = '/v1/auth/register';

  /// Endpoint verifikasi kode OTP 6 digit pendaftaran email.
  static const String authEmailVerify = '/v1/auth/email/verify';

  /// Endpoint pengiriman ulang OTP pendaftaran secara idempoten.
  static const String authEmailResend = '/v1/auth/email/resend';

  /// Endpoint penggantian alamat email pendaftaran tertunda.
  static const String authEmailAddress = '/v1/auth/email/address';

  /// Endpoint masuk akun menggunakan email dan kata sandi.
  static const String authLogin = '/v1/auth/login';

  /// Endpoint rotasi pasangan refresh token dan access token.
  static const String authRefresh = '/v1/auth/refresh';

  /// Endpoint pencabutan sesi perangkat saat ini.
  static const String authLogout = '/v1/auth/logout';

  /// Endpoint permintaan email pemulihan kata sandi.
  static const String authPasswordResetRequests = '/v1/auth/password/reset-requests';

  /// Endpoint konfirmasi token pemulihan dan penetapan kata sandi baru.
  static const String authPasswordResets = '/v1/auth/password/resets';

  /// Endpoint penerbitan nonce sekali pakai untuk Google Sign-In native.
  static const String authGoogleChallenges = '/v1/auth/google/challenges';

  /// Endpoint verifikasi Google ID token dan penerbitan sesi.
  static const String authGoogle = '/v1/auth/google';

  /// Endpoint penautan identitas Google ke akun aktif.
  static const String authGoogleLink = '/v1/auth/google/link';

  /// Endpoint pembacaan profil dan preferensi akun aktif.
  static const String me = '/v1/me';

  /// Endpoint pembaruan nama panggilan akun aktif.
  static const String meProfile = '/v1/me/profile';

  /// Endpoint pembaruan preferensi dan progres onboarding akun aktif.
  static const String mePreferences = '/v1/me/preferences';

  /// Endpoint ringkasan data jurnal, media aktif, dan percakapan akun.
  static const String meDataSummary = '/v1/me/data-summary';

  /// Endpoint daftar serta penghapusan massal media privat milik akun.
  static const String meMedia = '/v1/me/media';

  /// Endpoint permintaan penghapusan akun permanen.
  static const String meDeletions = '/v1/me/deletions';

  /// Endpoint pemantauan status penghapusan akun melalui header struk.
  static const String meDeletionStatus = '/v1/me/deletions/status';

  /// Endpoint pencarian katalog pangan terkurasi berstatus terbit.
  static const String catalogFoods = '/v1/catalog/foods';

  /// Endpoint pembuatan draf pemindaian label atau hidangan.
  static const String scans = '/v1/scans';

  /// Reads an owned temporary label photo using the configured vision provider.
  static const String scanLabelAnalysis = '/v1/scans/label-analysis';

  /// Endpoint pembacaan detail pemindaian berdasarkan [scanId].
  static String scanById(String scanId) => '/v1/scans/$scanId';

  /// Endpoint konfirmasi revisi pemindaian berdasarkan [scanId].
  static String scanConfirmations(String scanId) => '/v1/scans/$scanId/confirmations';

  /// Endpoint ringkasan gizi harian dan tren 7 hari untuk layar Beranda.
  static const String home = '/v1/home';

  /// Endpoint pembuatan dan daftar riwayat entri jurnal.
  static const String journalEntries = '/v1/journal-entries';

  /// Endpoint sinkronisasi delta lintas perangkat berbasis `change_seq`.
  static const String journalSync = '/v1/journal-entries/sync';

  /// Endpoint baca, ubah, atau hapus permanen entri jurnal [entryId].
  static String journalEntryById(String entryId) => '/v1/journal-entries/$entryId';

  /// Endpoint penghapusan sementara entri jurnal [entryId] (dapat diurungkan 5 menit).
  static String journalEntryRemovals(String entryId) => '/v1/journal-entries/$entryId/removals';

  /// Endpoint pemulihan entri jurnal [entryId] dalam jendela 5 menit.
  static String journalEntryRestorations(String entryId) =>
      '/v1/journal-entries/$entryId/restorations';

  /// Endpoint penghapusan foto server untuk entri jurnal [entryId].
  static String journalEntryMedia(String entryId) => '/v1/journal-entries/$entryId/media';

  /// Endpoint unggah biner media privat (`image/jpeg` atau `image/png`).
  static const String mediaUploads = '/v1/media/uploads';

  /// Endpoint unduh biner media privat pemilik berdasarkan [mediaId].
  static String mediaContent(String mediaId) => '/v1/media/$mediaId/content';

  /// Endpoint daftar dokumen pengetahuan gizi berstatus terbit.
  static const String knowledgeDocuments = '/v1/knowledge/documents';

  /// Endpoint pencarian full-text dokumen pengetahuan gizi (RAG).
  static const String knowledgeSearch = '/v1/knowledge/search';

  /// Endpoint daftar dan pembuatan percakapan Asisten Gizi AI.
  static const String conversations = '/v1/conversations';

  /// Endpoint baca atau hapus percakapan [conversationId].
  static String conversationById(String conversationId) => '/v1/conversations/$conversationId';

  /// Endpoint kirim pesan JSON terstruktur ke percakapan [conversationId].
  static String conversationMessages(String conversationId) =>
      '/v1/conversations/$conversationId/messages';

  /// Endpoint kirim pesan streaming SSE (`text/event-stream`) ke [conversationId].
  static String conversationMessagesStream(String conversationId) =>
      '/v1/conversations/$conversationId/messages/stream';

  /// Endpoint konfirmasi atau tolak usulan preferensi [proposalId] di [conversationId].
  static String conversationPreferenceProposalResolve(
    String conversationId,
    String proposalId,
  ) => '/v1/conversations/$conversationId/preference-proposals/$proposalId/resolve';
}
