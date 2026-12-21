import 'package:flutter/material.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(KahaniQSpacing.pageHorizontal),
        children: [
          _SettingItem(
            title: 'Language',
            trailingText: 'English / Hinglish',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Preferred language: English / Hinglish')),
              );
            },
          ),
          SwitchListTile(
            value: _notifications,
            onChanged: (v) => setState(() => _notifications = v),
            title: Text('Notifications', style: KahaniQTypography.body),
            contentPadding: EdgeInsets.zero,
          ),
          _SettingItem(
            title: 'Privacy Policy',
            trailingText: 'kahaniq.enzonic.dev/privacy-policy',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Privacy Policy: https://kahaniq.enzonic.dev/privacy-policy',
                ),
              ),
            ),
          ),
          _SettingItem(
            title: 'Blocked Accounts',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No blocked accounts')),
            ),
          ),
          _SettingItem(
            title: 'Account Security',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Account secured with email')),
            ),
          ),
          const Divider(height: 28),
          _SettingItem(
            title: 'Help & Support',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Support: support@kahaniq.app')),
            ),
          ),
          _SettingItem(
            title: 'Terms of Service',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Terms of Service v1.0')),
            ),
          ),
          _SettingItem(
            title: 'Privacy Policy',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Privacy Policy v1.0')),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: KahaniQColors.card,
                  title: const Text('Delete Account'),
                  content: const Text(
                    'This will permanently remove your stories, chats, and coin balance. Continue?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text(
                        'Delete',
                        style: TextStyle(color: KahaniQColors.error),
                      ),
                    ),
                  ],
                ),
              );
            },
            child: const Text(
              'Delete Account',
              style: TextStyle(color: KahaniQColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingItem extends StatelessWidget {
  const _SettingItem({
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: KahaniQTypography.body),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Text(trailingText!, style: KahaniQTypography.metadata),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded,
              color: KahaniQColors.textMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}
