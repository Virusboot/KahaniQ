import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../data/repositories/chat_wallet_repository.dart';
import '../../data/repositories/story_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showInfoSheet(BuildContext context, String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: KahaniQTypography.sectionHeading),
              const SizedBox(height: 10),
              Text(body, style: KahaniQTypography.secondary),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final username = user?['username'] as String? ?? 'Profile';
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      appBar: AppBar(title: Text(username)),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: KahaniQSpacing.pageHorizontal,
          vertical: 8,
        ),
        children: [
          if (user == null) ...[
            ElevatedButton.icon(
              onPressed: () async {
                await context.push('/login');
                ref.invalidate(currentUserProvider);
              },
              icon: const Icon(Icons.login),
              label: const Text('Sign In / Create Account'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (user != null) ...[
          // Top User Card -> opens My Profile
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MyProfileScreen(),
              ),
            ),
            borderRadius: BorderRadius.circular(KahaniQSpacing.radiusLg),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: KahaniQColors.card,
                borderRadius: BorderRadius.circular(KahaniQSpacing.radiusLg),
                border: Border.all(color: KahaniQColors.border),
              ),
              child: Row(
                children: [
                  Stack(
                    children: [
                      const CircleAvatar(
                        radius: 28,
                        backgroundImage: NetworkImage(
                          'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&q=80',
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: KahaniQColors.elevated,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 12,
                            color: KahaniQColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Harsh', style: KahaniQTypography.cardTitle),
                        const SizedBox(height: 2),
                        Text(
                          'Stories 0 • Chats 0',
                          style: KahaniQTypography.metadata,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: KahaniQColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Total Coins Balance Card
          InkWell(
            onTap: () => context.go('/store'),
            borderRadius: BorderRadius.circular(KahaniQSpacing.radiusLg),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: KahaniQColors.card,
                borderRadius: BorderRadius.circular(KahaniQSpacing.radiusLg),
                border: Border.all(color: KahaniQColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: KahaniQColors.goldAccent,
                    size: 32,
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Coins Balance',
                        style: KahaniQTypography.metadata,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '120',
                        style: KahaniQTypography.screenHeading,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ],
          Text('Settings', style: KahaniQTypography.sectionHeading),
          const SizedBox(height: 8),
          _ProfileRow(
            icon: Icons.person_outline_rounded,
            title: 'Profile Details',
            onTap: () => _showInfoSheet(
              context,
              'Profile Details',
              'Name: Harshvardhan\nHandle: @harsh_reads\nMember since: Dec 2026',
            ),
          ),
          _ProfileRow(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Message History',
            onTap: () => context.go('/chats'),
          ),
          _ProfileRow(
            icon: Icons.history_rounded,
            title: 'Purchase History',
            onTap: () => context.go('/store'),
          ),
          _ProfileRow(
            icon: Icons.headset_mic_outlined,
            title: 'Support',
            onTap: () => _showInfoSheet(
              context,
              'Support',
              'Need help with a story or coin purchase? Reach us at support@kahaniq.app.',
            ),
          ),
          _ProfileRow(
            icon: Icons.help_outline_rounded,
            title: 'FAQ',
            onTap: () => _showInfoSheet(
              context,
              'Frequently Asked Questions',
              '• How do coins work? Coins unlock additional story messages.\n• Are my chats private? Yes, all story chats are private to your account.',
            ),
          ),
          _ProfileRow(
            icon: Icons.verified_user_outlined,
            title: 'Terms of Service',
            onTap: () => _showInfoSheet(
              context,
              'Terms of Service',
              'KAHANIQ Terms of Service v1.0. By using KAHANIQ, you agree to our community guidelines.',
            ),
          ),
          _ProfileRow(
            icon: Icons.description_outlined,
            title: 'Privacy Policy',
            onTap: () => _showInfoSheet(
              context,
              'Privacy Policy',
              'We respect your privacy and never sell personal reading data.',
            ),
          ),
          _ProfileRow(
            icon: Icons.receipt_long_outlined,
            title: 'Refund Policy',
            onTap: () => _showInfoSheet(
              context,
              'Refund Policy',
              'Coin purchases are processed via Google Play / App Store and follow store refund policies.',
            ),
          ),
          _ProfileRow(
            icon: Icons.settings_outlined,
            title: 'Account setting',
            onTap: () => context.push('/settings'),
          ),
          _ProfileRow(
            icon: Icons.restore_rounded,
            title: 'Restore Purchase',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All verified purchases restored')),
              );
            },
          ),
          if (user != null) ...[
            const Divider(height: 24),
            _ProfileRow(
              icon: Icons.logout_rounded,
              title: 'Log out',
              iconColor: KahaniQColors.secondaryAccent,
              showChevron: false,
              onTap: () {
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: KahaniQColors.card,
                    title: const Text('Log out'),
                    content: const Text(
                      'Are you sure you want to log out of KAHANIQ?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          ref.read(apiClientProvider).setToken(null);
                          ref.invalidate(currentUserProvider);
                          context.go('/onboarding');
                        },
                        child: const Text(
                          'Log out',
                          style: TextStyle(color: KahaniQColors.secondaryAccent),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor = KahaniQColors.textSecondary,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color iconColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(title, style: KahaniQTypography.body),
      trailing: showChevron
          ? const Icon(
              Icons.chevron_right_rounded,
              color: KahaniQColors.textMuted,
              size: 20,
            )
          : null,
      onTap: onTap,
    );
  }
}

class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      appBar: AppBar(title: const Text('My Profile')),
      body: Padding(
        padding: const EdgeInsets.all(KahaniQSpacing.pageHorizontal),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Stack(
                  children: [
                    const CircleAvatar(
                      radius: 34,
                      backgroundImage: NetworkImage(
                        'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200&q=80',
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: KahaniQColors.elevated,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 14,
                          color: KahaniQColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Harsh', style: KahaniQTypography.sectionHeading),
                    const SizedBox(height: 4),
                    Text(
                      'Stories 0 • Chats 0',
                      style: KahaniQTypography.secondary,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: KahaniQColors.card,
                borderRadius: BorderRadius.circular(KahaniQSpacing.radiusMd),
                border: Border.all(color: KahaniQColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add_circle_outline_rounded,
                      color: KahaniQColors.textSecondary, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    'Share something about yourself',
                    style: KahaniQTypography.secondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Edit Profile')),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: KahaniQColors.textPrimary,
                  side: const BorderSide(color: KahaniQColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(KahaniQSpacing.radiusMd),
                  ),
                ),
                child: const Text('Edit Profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
