/// Entitas domain yang merepresentasikan status kesiapan awal aplikasi seporsee.
final class AppStatus {
  /// Membuat instans [AppStatus] untuk ringkasan konfigurasi lingkungan aktif.
  const AppStatus({
    required this.serviceName,
    required this.environment,
    required this.apiHealthUrl,
    required this.timeZone,
    required this.isMarkerOnly,
  });

  /// Nama layanan backend penanda, misalnya `seporsee-api`.
  final String serviceName;

  /// Nama lingkungan kompilasi aktif, seperti `development`.
  final String environment;

  /// Alamat endpoint kesehatan layanan backend yang ditargetkan klien.
  final Uri apiHealthUrl;

  /// Zona waktu bisnis bawaan aplikasi (`Asia/Jakarta`).
  final String timeZone;

  /// Apakah layanan backend masih berupa penanda awal sebelum fitur aktif.
  final bool isMarkerOnly;
}
