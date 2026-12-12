import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/error/result.dart';
import '../../../../core/permissions/app_permissions_service.dart';
import '../../../../core/permissions/app_permissions_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/flat_character_avatar.dart';
import '../../../../core/widgets/flex_duo_icons.dart';
import '../../../../core/widgets/seporsee_bottom_nav_bar.dart';
import '../../../../core/widgets/seporsee_feedback.dart';
import '../../../../core/widgets/seporsee_icons.dart';
import '../../../../core/widgets/seporsee_refresh_indicator.dart';
import '../../../../core/widgets/seporsee_skeleton.dart';
import '../../../../core/widgets/seporsee_top_app_bar.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/profile_providers.dart';
import '../widgets/profile_action_sheets.dart';

/// Layar Profil Saya (Desain 17) untuk mengelola identitas, alergi, preferensi,
/// dokumen hukum, penyimpanan foto, keluar akun, dan penghapusan akun.
final class ProfileScreen extends ConsumerWidget {
  /// Membuat instans [ProfileScreen].
  const ProfileScreen({super.key});

  void _showFeedback(BuildContext context, String message) {
    showSeporseeToast(context, message);
  }

  void _handleNavSelection(BuildContext context, SeporseeNavTab tab) {
    switch (tab) {
      case SeporseeNavTab.home:
        context.go(AppRoutes.home);
      case SeporseeNavTab.assistant:
        context.go(AppRoutes.assistant);
      case SeporseeNavTab.scan:
        context.go(AppRoutes.scan);
      case SeporseeNavTab.history:
        context.go(AppRoutes.history);
      case SeporseeNavTab.profile:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileControllerProvider);
    final controller = ref.read(profileControllerProvider.notifier);
    final customAvatarIndex = ref.watch(profileAvatarIndexProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: const SeporseeTopAppBar(maxContentWidth: 480),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: profileAsync.when(
            loading: () => const ProfileSkeletonView(),
            error: (error, stackTrace) => _ProfileErrorState(
              onRetry: () => ref.invalidate(profileControllerProvider),
            ),
            data: (profile) {
              void openLegal() {
                if (GoRouter.maybeOf(context) != null) {
                  context.push(AppRoutes.legal);
                } else {
                  showLegalDocumentsSheet(
                    context: context,
                    effectiveDate: profile.legalEffectiveDate,
                  );
                }
              }

              if (profile.sessionStatus != ProfileSessionStatus.active) {
                final hasRouter = GoRouter.maybeOf(context) != null;
                return _SessionInactiveState(
                  status: profile.sessionStatus,
                  deletionReceipt: profile.deletionReceipt,
                  primaryButtonLabel: hasRouter
                      ? 'Masuk kembali'
                      : (profile.sessionStatus == ProfileSessionStatus.deleted
                            ? 'Pulihkan Sesi Demo'
                            : 'Masuk Kembali ke Sesi Demo'),
                  onRestoreSession: () async {
                    if (hasRouter) {
                      context.go(AppRoutes.login);
                      return;
                    }
                    await controller.restoreDemoSession();
                  },
                  onCheckDeletionStatus: profile.deletionReceipt == null
                      ? null
                      : () async {
                          final receipt = profile.deletionReceipt!;
                          final res = await controller.checkDeletionStatus(receipt.receiptToken);
                          if (!context.mounted) return;
                          switch (res) {
                            case Success<AccountDeletionReceipt>(:final value):
                              _showFeedback(
                                context,
                                value.isCompleted
                                    ? 'Penghapusan seluruh data & media telah selesai.'
                                    : 'Status penghapusan: sedang diproses di latar belakang.',
                              );
                            case Failure<AccountDeletionReceipt>(:final exception):
                              _showFeedback(context, exception.message);
                          }
                        },
                  onOpenLegal: openLegal,
                );
              }

              return SeporseeRefreshWrapper(
                onRefresh: () async {
                  ref.invalidate(profileControllerProvider);
                  await ref.read(profileControllerProvider.future);
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    SeporseeBottomNavBar.scrollBottomPadding(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const _ProfileHeader(),
                      const SizedBox(height: 12),
                      _IdentityCard(
                        profile: profile,
                        avatarIndex: customAvatarIndex,
                        onRandomizeAvatar: () async {
                          final seed = profile.email.isNotEmpty ? profile.email : profile.id;
                          final current =
                              customAvatarIndex ?? FlatCharacterAvatar.indexForSeed(seed);
                          final next = await ref
                              .read(profileAvatarIndexProvider.notifier)
                              .randomize(currentIndex: current);
                          if (context.mounted) {
                            _showFeedback(
                              context,
                              'Avatar diganti ke ${FlatCharacterAvatar.nameForIndex(next)}.',
                            );
                          }
                        },
                        onEditPressed: () => showEditProfileSheet(
                          context: context,
                          profile: profile,
                          onSave: (displayName) async {
                            final error = await controller.updateDisplayName(displayName);
                            if (error == null && context.mounted) {
                              _showFeedback(context, 'Nama profil berhasil diperbarui.');
                            }
                            return error;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      _AllergiesCard(
                        profile: profile,
                        onManagePressed: () => showManageAllergiesSheet(
                          context: context,
                          profile: profile,
                          onSave:
                              ({
                                required status,
                                required allergies,
                              }) async {
                                final error = await controller.updateAllergies(
                                  status: status,
                                  allergies: allergies,
                                );
                                if (error == null && context.mounted) {
                                  _showFeedback(context, 'Daftar alergi makanan disimpan.');
                                }
                                return error;
                              },
                        ),
                      ),
                      const SizedBox(height: 16),
                      _PreferencesCard(
                        profile: profile,
                        onEditPressed: () => showEditPreferencesSheet(
                          context: context,
                          profile: profile,
                          onSave:
                              ({
                                required focuses,
                                required explanationStyle,
                                required showHomeSummary,
                              }) async {
                                final error = await controller.updatePreferences(
                                  focuses: focuses,
                                  explanationStyle: explanationStyle,
                                  showHomeSummary: showHomeSummary,
                                );
                                if (error == null && context.mounted) {
                                  _showFeedback(context, 'Preferensi akun diperbarui.');
                                }
                                return error;
                              },
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ProfileMenuSection(
                        googleLinked: profile.googleLinked,
                        onOpenLegal: openLegal,
                        onOpenPermissions: () => showAppPermissionsSheet(
                          context: context,
                          service: ref.read(appPermissionsServiceProvider),
                        ),
                        onOpenStorage: () => showManageStorageSheet(
                          context: context,
                          profile: profile,
                          onClearCache: () async {
                            final error = await controller.clearLocalPhotoCache();
                            if (error == null && context.mounted) {
                              _showFeedback(
                                context,
                                'Cache foto lokal di perangkat berhasil dihapus.',
                              );
                            }
                            return error;
                          },
                          onDeleteServerMedia: () async {
                            final error = await controller.deleteAllServerMedia();
                            if (error == null && context.mounted) {
                              _showFeedback(
                                context,
                                'Seluruh foto privat di server berhasil dihapus.',
                              );
                            }
                            return error;
                          },
                        ),
                        onLinkGoogle: profile.googleLinked
                            ? null
                            : () async {
                                final error = await controller.linkGoogleAccount();
                                if (!context.mounted) return;
                                _showFeedback(
                                  context,
                                  error?.message ?? 'Akun Google berhasil ditautkan.',
                                );
                              },
                        onSignOut: () async {
                          final signedOut = await showSignOutConfirmDialog(
                            context: context,
                            onConfirm: controller.signOut,
                          );
                          if (signedOut && context.mounted) {
                            if (GoRouter.maybeOf(context) != null) {
                              context.go(AppRoutes.gettingStarted);
                            } else {
                              _showFeedback(context, 'Anda telah keluar dari akun.');
                            }
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      _DeleteAccountButton(
                        onPressed: () async {
                          final deleted = await showDeleteAccountFlow(
                            context: context,
                            requiresPassword: profile.hasPassword,
                            onConfirmDelete: (phrase, {password}) =>
                                controller.deleteAccount(phrase, password: password),
                          );
                          if (deleted && context.mounted) {
                            _showFeedback(
                              context,
                              'Penghapusan akun dan data berhasil dikonfirmasi.',
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: SeporseeBottomNavBar(
        activeTab: SeporseeNavTab.profile,
        onTabSelected: (tab) => _handleNavSelection(context, tab),
      ),
    );
  }
}

final class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: const Text(
        'Profil Saya',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppColors.textInk,
          height: 1.25,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}

final class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.profile,
    required this.avatarIndex,
    required this.onRandomizeAvatar,
    required this.onEditPressed,
  });

  final UserProfile profile;
  final int? avatarIndex;
  final VoidCallback onRandomizeAvatar;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context) {
    final avatarSeed = profile.email.isNotEmpty ? profile.email : profile.id;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Semantics(
            button: true,
            image: true,
            label: 'Foto profil ${profile.displayName}, ketuk untuk acak avatar karakter',
            child: Tooltip(
              message: 'Ketuk untuk acak avatar karakter',
              child: InkWell(
                key: const Key('profile_avatar_randomize_button'),
                onTap: onRandomizeAvatar,
                customBorder: const CircleBorder(),
                child: FlatCharacterAvatar(
                  seed: avatarSeed,
                  characterIndex: avatarIndex,
                  size: 56,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  profile.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textInk,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Edit profil',
            child: Tooltip(
              message: 'Edit profil',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onEditPressed,
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.mintControlFill,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: AppColors.navBorder),
                        ),
                        alignment: Alignment.center,
                        child: SeporseeIcons.edit(size: 24),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _AllergiesCard extends StatelessWidget {
  const _AllergiesCard({
    required this.profile,
    required this.onManagePressed,
  });

  final UserProfile profile;
  final VoidCallback onManagePressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Alergi makanan',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textInk,
                  ),
                ),
              ),
              _InlineCardAction(
                label: 'Kelola',
                semanticLabel: 'Kelola alergi makanan',
                onPressed: onManagePressed,
              ),
            ],
          ),
          const SizedBox(height: 10),
          switch (profile.allergyStatus) {
            AllergySelectionStatus.hasAllergies when profile.allergies.isNotEmpty => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final allergen in profile.allergies) _AllergenChip(label: allergen),
              ],
            ),
            AllergySelectionStatus.noneReported => const _NeutralStatusChip(
              label: 'Tidak ada alergi dilaporkan',
            ),
            _ => const _NeutralStatusChip(
              label: 'Belum diisi • ketuk Kelola untuk menambahkan',
            ),
          },
        ],
      ),
    );
  }
}

final class _AllergenChip extends StatelessWidget {
  const _AllergenChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.dangerInk,
          height: 1.3,
        ),
      ),
    );
  }
}

final class _NeutralStatusChip extends StatelessWidget {
  const _NeutralStatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.mintControlFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

final class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({
    required this.profile,
    required this.onEditPressed,
  });

  final UserProfile profile;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.softCardStart,
            AppColors.softCardEnd,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.softCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Preferensi saya',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textInk,
                  ),
                ),
              ),
              _InlineCardAction(
                label: 'Ubah',
                semanticLabel: 'Ubah preferensi saya',
                onPressed: onEditPressed,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _PreferenceRow(
            label: 'Fokus utama',
            value: profile.primaryFocusSummary,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(
              color: AppColors.softCardDivider,
              height: 1,
              thickness: 1,
            ),
          ),
          _PreferenceRow(
            label: 'Penjelasan AI',
            value: profile.explanationStyle.shortLabel,
          ),
        ],
      ),
    );
  }
}

final class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textInk,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.actionGreen,
            ),
          ),
        ),
      ],
    );
  }
}

final class _InlineCardAction extends StatelessWidget {
  const _InlineCardAction({
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.actionGreen,
            ),
          ),
        ),
      ),
    );
  }
}

final class _ProfileMenuSection extends StatelessWidget {
  const _ProfileMenuSection({
    required this.googleLinked,
    required this.onOpenLegal,
    required this.onOpenPermissions,
    required this.onOpenStorage,
    required this.onSignOut,
    this.onLinkGoogle,
  });

  final bool googleLinked;
  final VoidCallback onOpenLegal;
  final VoidCallback onOpenPermissions;
  final VoidCallback onOpenStorage;
  final VoidCallback? onLinkGoogle;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _ProfileMenuTile(
          icon: SeporseeIcons.document(),
          title: 'Syarat & Ketentuan dan Privasi',
          onTap: onOpenLegal,
        ),
        const SizedBox(height: 10),
        _ProfileMenuTile(
          icon: SeporseeIcons.shieldCheck(),
          title: 'Kelola foto & data tersimpan',
          onTap: onOpenStorage,
        ),
        const SizedBox(height: 10),
        _ProfileMenuTile(
          icon: const Icon(
            Icons.verified_user_outlined,
            size: 22,
            color: AppColors.actionGreen,
          ),
          title: 'Izin kamera, galeri & mikrofon',
          onTap: onOpenPermissions,
        ),
        const SizedBox(height: 10),
        _ProfileMenuTile(
          icon: const GoogleBrandIcon(size: 22),
          title: googleLinked ? 'Akun Google sudah tertaut' : 'Tautkan akun Google',
          onTap: onLinkGoogle ?? () {},
        ),
        const SizedBox(height: 10),
        _ProfileMenuTile(
          icon: SeporseeIcons.lock(),
          title: 'Keluar dari akun',
          onTap: onSignOut,
        ),
      ],
    );
  }
}

final class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final Widget icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: <Widget>[
                  icon,
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SeporseeIcons.chevronRight(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _DeleteAccountButton extends StatelessWidget {
  const _DeleteAccountButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Hapus Akun & Data',
      child: Material(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(24),
          child: const SizedBox(
            width: double.infinity,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Center(
                child: Text(
                  'Hapus Akun & Data',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dangerInk,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _ProfileErrorState extends StatelessWidget {
  const _ProfileErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'Profil tidak dapat dimuat',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Periksa koneksi perangkat Anda lalu muat ulang halaman profil.',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onRetry,
            child: const Text('Muat ulang'),
          ),
        ],
      ),
    );
  }
}

final class _SessionInactiveState extends StatelessWidget {
  const _SessionInactiveState({
    required this.status,
    required this.primaryButtonLabel,
    required this.onRestoreSession,
    required this.onOpenLegal,
    this.deletionReceipt,
    this.onCheckDeletionStatus,
  });

  final ProfileSessionStatus status;
  final String primaryButtonLabel;
  final AccountDeletionReceipt? deletionReceipt;
  final VoidCallback onRestoreSession;
  final VoidCallback? onCheckDeletionStatus;
  final VoidCallback onOpenLegal;

  @override
  Widget build(BuildContext context) {
    final isDeleted = status == ProfileSessionStatus.deleted;
    final textTheme = Theme.of(context).textTheme;
    final receipt = deletionReceipt;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            isDeleted ? 'Akun & data telah dihapus' : 'Anda telah keluar dari akun',
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isDeleted
                ? 'Sesi telah dicabut dan seluruh data akun serta salinan foto lokal '
                      'telah dijadwalkan untuk dihapus.'
                : 'Sesi perangkat ini telah diakhiri dan salinan data lokal akun sebelumnya '
                      'telah dibersihkan.',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (isDeleted && receipt != null) ...<Widget>[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    receipt.isCompleted
                        ? 'Status penghapusan: Selesai'
                        : 'Status penghapusan: Sedang diproses',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: receipt.isCompleted ? AppColors.actionGreen : AppColors.warning,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    receipt.isCompleted
                        ? 'Seluruh catatan gizi, percakapan, dan foto privat telah dibersihkan.'
                        : 'Pekerja latar sedang membersihkan sisa foto privat Anda.',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                  if (!receipt.isCompleted && onCheckDeletionStatus != null) ...<Widget>[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: onCheckDeletionStatus,
                      child: const Text('Periksa status penghapusan'),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onRestoreSession,
            child: Text(primaryButtonLabel),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onOpenLegal,
            child: const Text('Syarat & Ketentuan dan Privasi'),
          ),
        ],
      ),
    );
  }
}
