import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local_auth_repository.dart';
import '../../domain/repositories/auth_repository.dart';

/// Provider untuk [AuthRepository] aktif yang digunakan oleh layar autentikasi.
final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const LocalAuthRepository(),
);
