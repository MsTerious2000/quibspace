import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/routes/app_routes.dart';
import 'package:quibspace/core/services/ad_consent_service.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/utils/app_error_logger.dart';
import 'package:quibspace/core/utils/context_extensions.dart';
import 'package:url_launcher/url_launcher.dart';

const String _websiteUrl = 'https://quibspace.clasenbiz.com/';

Future<void> _showComingSoonDialog(BuildContext context, {String? title}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title ?? 'QuibSpace'),
      content: const Text('Coming soon...'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _openWebsite(BuildContext context) async {
    final uri = Uri.parse(_websiteUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        context.showAppSnackBar('Could not open the website.');
      }
    } catch (error, stackTrace) {
      if (context.mounted) {
        context.showAppSnackBar(
          formatUserError(
            'Could not open the website. Please try again.',
            error,
            context: 'SettingsScreen.openWebsite',
            stackTrace: stackTrace,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color proBackground = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final Color proForeground = isDark
        ? AppColors.onPrimaryDark
        : AppColors.onPrimaryLight;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      children: [
        // Highlighted Pro Upgrade Card
        Padding(
          padding: const EdgeInsets.only(bottom: 15),
          child: ListTile(
            tileColor: proBackground,
            leading: CircleAvatar(
              backgroundColor: proForeground.withValues(alpha: 0.14),
              foregroundColor: proForeground,
              child: Icon(Icons.workspace_premium_rounded, size: 30),
            ),
            title: Text(
              'QuibSpace Pro',
              style: textTheme.titleMedium?.copyWith(
                color: proForeground,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              'All tools. All games. Zero ads. Unlock the full Pro experience',
              style: textTheme.bodyMedium?.copyWith(color: proForeground),
            ),
            trailing: Icon(Icons.chevron_right_rounded, color: proForeground),
            onTap: () => _showComingSoonDialog(context, title: 'QuibSpace Pro'),
          ),
        ),
        _SettingsTile(
          icon: Icons.account_circle_rounded,
          title: 'Account',
          subtitle: 'Profile details, Pro status, cloud sync, backup',
          onTap: () => context.push(AppRoutes.account),
        ),
        _SettingsTile(
          icon: Icons.tune_rounded,
          title: 'Preferences',
          subtitle: 'Theme, sound effects, haptics, notifications',
          onTap: () => context.push(AppRoutes.preferences),
        ),
        const _PrivacyOptionsEntry(),
        _SettingsTile(
          icon: Icons.language_rounded,
          title: 'Website',
          subtitle: 'quibspace.clasenbiz.com (temporary)',
          onTap: () => _openWebsite(context),
        ),
        _SettingsTile(
          icon: Icons.support_rounded,
          title: 'Support and Community',
          subtitle: 'Help center, report a bug, send feedback, rate app',
          onTap: () =>
              _showComingSoonDialog(context, title: 'Support and Community'),
        ),
        _SettingsTile(
          icon: Icons.info_rounded,
          title: 'About',
          subtitle: 'Privacy policy, terms of service, licenses, version',
          onTap: () => _showComingSoonDialog(context, title: 'About'),
        ),
      ],
    );
  }
}

class _PrivacyOptionsEntry extends StatelessWidget {
  const _PrivacyOptionsEntry();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AdConsentService.instance,
    builder: (context, child) {
      if (!AdConsentService.instance.privacyOptionsRequired) {
        return const SizedBox.shrink();
      }

      return _SettingsTile(
        icon: Icons.privacy_tip_rounded,
        title: 'Privacy options',
        subtitle: 'Review your ad privacy choices',
        onTap: () async {
          try {
            await AdConsentService.instance.showPrivacyOptions();
          } catch (error, stackTrace) {
            if (context.mounted) {
              context.showAppSnackBar(
                formatUserError(
                  'Unable to open privacy options. Please try again.',
                  error,
                  context: 'SettingsScreen.privacyOptions',
                  stackTrace: stackTrace,
                ),
              );
            }
          }
        },
      );
    },
  );
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
        enabled: onTap != null,
      ),
    );
  }
}
