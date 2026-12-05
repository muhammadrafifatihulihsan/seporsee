import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';

/// Menyiapkan widget akar [SeporseeApp] di dalam [ProviderScope].
///
/// Fungsi ini memisahkan fase inisialisasi dari pemanggilan `runApp` sehingga
/// dapat diuji dan diperluas secara bersih ketika layanan awal ditambahkan.
Future<Widget> createBootstrapApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  return const ProviderScope(
    child: SeporseeApp(),
  );
}

/// Menginisialisasi binding Flutter, strategi URL Web, lalu menjalankan aplikasi.
Future<void> bootstrap() async {
  final rootApp = await createBootstrapApp();
  runApp(rootApp);
}
