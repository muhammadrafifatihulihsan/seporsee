import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/feature_module.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/app_status.dart';
import '../providers/home_providers.dart';

/// Layar awal sementara untuk memverifikasi fondasi Android dan Web seporsee.
///
/// Layar ini menampilkan ringkasan konfigurasi aktif, penanda endpoint API,
/// penafian edukasi non-medis, serta daftar modul fitur yang sudah disiapkan
/// dengan struktur Clean Architecture.
final class HomePlaceholderScreen extends ConsumerWidget {
  /// Membuat instans [HomePlaceholderScreen].
  const HomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final statusAsync = ref.watch(initialAppStatusProvider);
    final modules = ref.watch(registeredFeatureModulesProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              children: <Widget>[
                _BrandHeader(
                  appName: l10n.appName,
                  tagline: l10n.appTagline,
                ),
                const SizedBox(height: 20),
                _SetupOverviewCard(
                  title: l10n.setupBannerTitle,
                  body: l10n.setupBannerBody,
                  disclaimer: l10n.disclaimerNonMedical,
                ),
                const SizedBox(height: 16),
                _ApiMarkerSection(
                  label: l10n.apiMarkerLabel,
                  statusAsync: statusAsync,
                  onRetry: () => ref.invalidate(initialAppStatusProvider),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.featureModulesHeading,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                for (final module in modules) ...<Widget>[
                  _FeatureModuleTile(
                    module: module,
                    onTap: module.key == 'profile' ? () => context.go(AppRoutes.profile) : null,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _BrandHeader extends StatelessWidget {
  const _BrandHeader({
    required this.appName,
    required this.tagline,
  });

  final String appName;
  final String tagline;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      header: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.eco_outlined,
              color: AppColors.surface,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  appName,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tagline,
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _SetupOverviewCard extends StatelessWidget {
  const _SetupOverviewCard({
    required this.title,
    required this.body,
    required this.disclaimer,
  });

  final String title;
  final String body;
  final String disclaimer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.limeMist,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.check_circle_outline,
                color: AppColors.primaryGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.info_outline,
                  color: AppColors.textMuted,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    disclaimer,
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _ApiMarkerSection extends StatelessWidget {
  const _ApiMarkerSection({
    required this.label,
    required this.statusAsync,
    required this.onRetry,
  });

  final String label;
  final AsyncValue<Result<AppStatus>> statusAsync;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: statusAsync.when(
          loading: () => const Row(
            children: <Widget>[
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Expanded(child: Text('Memuat penanda layanan API...')),
            ],
          ),
          error: (error, stackTrace) => _ApiErrorState(
            message: 'Gagal memuat konfigurasi layanan awal.',
            onRetry: onRetry,
          ),
          data: (result) => switch (result) {
            Failure<AppStatus>(:final exception) => _ApiErrorState(
              message: exception.message,
              onRetry: onRetry,
            ),
            Success<AppStatus>(:final value) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softMint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        value.isMarkerOnly ? 'Penanda Awal' : 'Aktif',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.primaryGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        style: textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  value.apiHealthUrl.toString(),
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Lingkungan: ${value.environment} • Zona waktu: ${value.timeZone}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}

final class _ApiErrorState extends StatelessWidget {
  const _ApiErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.danger,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: onRetry,
          child: const Text('Muat ulang'),
        ),
      ],
    );
  }
}

final class _FeatureModuleTile extends StatelessWidget {
  const _FeatureModuleTile({
    required this.module,
    this.onTap,
  });

  final FeatureModuleDescriptor module;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isActive = module.status == FeatureLayerStatus.placeholderActive;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      module.title,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      module.summary,
                      style: textTheme.bodyMedium,
                    ),
                    if (onTap != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        'Ketuk untuk membuka layar Profil Saya',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.actionGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.softMint : AppColors.canvas,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isActive ? AppColors.borderStrong : AppColors.borderSubtle,
                  ),
                ),
                child: Text(
                  isActive ? 'Aktif' : 'Siap',
                  style: textTheme.bodySmall?.copyWith(
                    color: isActive ? AppColors.primaryGreen : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
