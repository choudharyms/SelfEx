// settings_screen.dart — Storage quality and account settings
// REQUIREMENTS.md §3.7: Storage Quality Tiers (STR-01, STR-02)
// REQUIREMENTS.md §3.5: AUTH-04, AUTH-06

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository_impl.dart';

/// Storage quality preference
final storageQualityProvider = StateProvider<StorageQuality>((ref) {
  return StorageQuality.highQuality; // Default
});

final storageUsageProvider = FutureProvider<int>((ref) async {
  try {
    final res = await Supabase.instance.client.rpc('get_user_storage_used');
    if (res != null) {
      if (res is int) return res;
      if (res is String) return int.tryParse(res) ?? 0;
      if (res is double) return res.toInt();
    }
  } catch (e) {
    debugPrint('Storage RPC Error: $e');
  }
  return 0;
});

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = Supabase.instance.client.auth.currentUser;
    final quality = ref.watch(storageQualityProvider);

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: context.colors.background,
        leading: IconButton(
          key: const Key('btn_settings_back'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          color: context.colors.textSecondary,
          onPressed: () => context.pop(),
        ),
        title: Text('Settings', style: SelfexTextStyles.body(context)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        children: [
          // Account section
          const _SectionHeader(label: 'Account'),
          _AccountTile(user: user),
          const SizedBox(height: 24),

          // Storage Usage section
          const _SectionHeader(label: 'Storage Usage'),
          const _StorageUsageTile(),
          const SizedBox(height: 24),

          // Storage quality section
          const _SectionHeader(label: 'Recording Quality'),
          ...StorageQuality.values.map(
            (q) => _QualityTile(
              quality: q,
              isSelected: q == quality,
              onTap: () =>
                  ref.read(storageQualityProvider.notifier).state = q,
            ),
          ),
          const SizedBox(height: 24),

          // Theme section
          const _SectionHeader(label: 'Appearance'),
          const _ThemeTile(),
          const SizedBox(height: 24),

          // About section
          const _SectionHeader(label: 'About & Legal'),
          _SettingsTile(
            id: 'tile_version',
            icon: Icons.info_outline_rounded,
            label: 'Version',
            trailing: Text('1.0.0 (MVP)',
                style: SelfexTextStyles.caption(context)),
          ),
          _SettingsTile(
            id: 'tile_privacy',
            icon: Icons.lock_outline_rounded,
            label: 'Privacy Policy',
            onTap: () => _showLegalSheet(
              context,
              title: 'Privacy Policy',
              content: _privacyPolicySummary,
            ),
          ),
          _SettingsTile(
            id: 'tile_terms',
            icon: Icons.description_outlined,
            label: 'Terms of Service',
            onTap: () => _showLegalSheet(
              context,
              title: 'Terms of Service',
              content: _termsOfServiceSummary,
            ),
          ),
          _SettingsTile(
            id: 'tile_licenses',
            icon: Icons.code_rounded,
            label: 'Open-Source Licenses',
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'SelfEx',
              applicationVersion: '1.0.0',
              applicationLegalese:
                  '© 2026–2027 Madhusudan Singh & Akshit Jain (Team SelfEx).\n'
                  'All Rights Reserved. Proprietary application software.',
            ),
          ),
          const SizedBox(height: 32),

          // Sign out
          _SignOutButton(
            onSignOut: () async {
              final repo = ref.read(authRepositoryProvider);
              await repo.signOut();
              if (context.mounted) context.go(AppRoutes.auth);
            },
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;

  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        label.toUpperCase(),
        style: SelfexTextStyles.caption(context).copyWith(
          letterSpacing: 1.5,
          color: context.colors.textHint,
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  final User? user;

  const _AccountTile({this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: context.colors.accent.withValues(alpha: 0.2),
            backgroundImage: user?.userMetadata?['avatar_url'] != null
                ? NetworkImage(user!.userMetadata!['avatar_url'])
                : null,
            child: user?.userMetadata?['avatar_url'] == null
                ? Text(
                    (user?.userMetadata?['display_name']?.isNotEmpty == true
                            ? user!.userMetadata!['display_name'][0]
                            : user?.email?[0] ?? 'U')
                        .toUpperCase(),
                    style: SelfexTextStyles.body(context).copyWith(
                      color: context.colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.userMetadata?['display_name'] ?? 'User',
                  style: SelfexTextStyles.cardTitle(context),
                ),
                Text(
                  user?.email ?? '',
                  style: SelfexTextStyles.caption(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QualityTile extends StatelessWidget {
  final StorageQuality quality;
  final bool isSelected;
  final VoidCallback onTap;

  const _QualityTile({
    required this.quality,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('tile_quality_${quality.name}'),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? context.colors.accent.withValues(alpha: 0.1)
              : context.colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? context.colors.accent : context.colors.divider,
            width: isSelected ? 1.5 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(quality.label, style: SelfexTextStyles.cardTitle(context)),
                  const SizedBox(height: 2),
                  Text(quality.description,
                      style: SelfexTextStyles.caption(context)),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded,
                  color: context.colors.accent, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final String id;
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.id,
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key(id),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: context.colors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: SelfexTextStyles.cardTitle(context)),
            ),
            trailing ??
                Icon(Icons.chevron_right_rounded,
                    size: 18, color: context.colors.textHint),
          ],
        ),
      ),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  final VoidCallback onSignOut;

  const _SignOutButton({required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('btn_sign_out'),
      onTap: onSignOut,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: context.colors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: context.colors.error.withValues(alpha: 0.25),
          ),
        ),
        child: Center(
          child: Text(
            'Sign Out',
            style: SelfexTextStyles.button(context).copyWith(
              color: context.colors.error,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeTile extends ConsumerWidget {
  const _ThemeTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.divider, width: 0.5),
      ),
      child: ListTile(
        leading: Icon(
          isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
          color: context.colors.textSecondary,
        ),
        title: Text('Dark Mode', style: SelfexTextStyles.cardTitle(context)),
        trailing: Switch(
          value: isDark,
          activeColor: context.colors.accent,
          onChanged: (value) {
            ref.read(themeModeProvider.notifier).state =
                value ? ThemeMode.dark : ThemeMode.light;
          },
        ),
      ),
    );
  }
}

class _StorageUsageTile extends ConsumerWidget {
  const _StorageUsageTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storageAsync = ref.watch(storageUsageProvider);
    const totalStorageBytes = 1000000000; // 1 GB free tier

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: storageAsync.when(
        data: (usedBytes) {
          final progress = (usedBytes / totalStorageBytes).clamp(0.0, 1.0);
          final usedMb = (usedBytes / 1000000).toStringAsFixed(1);
          final totalGb = (totalStorageBytes / 1000000000).toStringAsFixed(1);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Cloud Storage', style: SelfexTextStyles.body(context)),
                  Text('$usedMb MB / $totalGb GB',
                      style: SelfexTextStyles.caption(context).copyWith(
                        color: context.colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      )),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: context.colors.divider,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    progress > 0.9 ? context.colors.error : context.colors.accent,
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => Center(
            child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.accent))),
        error: (err, _) => Text('Could not load storage usage',
            style: SelfexTextStyles.caption(context).copyWith(color: context.colors.error)),
      ),
    );
  }
}

void _showLegalSheet(
  BuildContext context, {
  required String title,
  required String content,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      return DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.colors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(title, style: SelfexTextStyles.body(context)),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: Text(
                      content,
                      style: SelfexTextStyles.caption(context).copyWith(
                        height: 1.5,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

const String _privacyPolicySummary = '''
Effective Date: December 2026
Owner: Team SelfEx (Madhusudan Singh & Akshit Jain)

1. Information We Collect
• Account Info: Email address and display name via Supabase Authentication / Google Sign-In.
• Media Content: Photos and segmented video chunks you choose to capture and upload to your private cloud vault.
• Device Permissions: Camera and microphone strictly for recording; optional location strictly if you choose to tag memories; foreground data sync for completing active uploads.

2. How We Use & Protect Data
• Your memories are private by default and stored in your authenticated vault isolated via Row-Level Security (RLS).
• Local video segments stored temporarily in the offline Hive queue are deleted after confirmed upload.
• We do not sell, rent, or use your personal photos/videos for advertising or third-party AI training.

3. Your Rights & Data Deletion
• You may delete individual memories in the app or sign out at any time.
• Full Privacy Policy and deletion requests: see PRIVACY_POLICY.md in the official SelfEx repository.
''';

const String _termsOfServiceSummary = '''
Effective Date: December 2026
Owner: Team SelfEx (Madhusudan Singh & Akshit Jain)

1. Proprietary Software
SelfEx, its source code, UI/UX design, brand name, and logo are the proprietary intellectual property of Madhusudan Singh & Akshit Jain. Unauthorized commercial use, cloning, redistribution, or reverse-engineering is strictly prohibited.

2. User Content & Acceptable Use
• You retain full ownership of all photos and videos you capture.
• You are solely responsible for ensuring you have the legal right and consent to record media in your jurisdiction and must not store unlawful content.

3. Disclaimer of Warranties & Liability
• SelfEx is provided on an "AS IS" and "AS AVAILABLE" basis without warranties of any kind.
• While chunked streaming improves capture resilience, network outages, OS battery restrictions, or device failure may affect delivery. You remain responsible for maintaining backups of critical media.
''';
