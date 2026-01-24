import 'package:flutter/material.dart';

import '../budgets/budgets_screen.dart';
import '../challenges/challenges_screen.dart';
import '../reports/reports_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('More'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SectionHeader('Account', theme: theme),
          _CardTile(
            icon: Icons.person_outline,
            title: 'Profile',
            subtitle: 'Your account and sign out',
            onTap: () => _push(context, const ProfileScreen()),
          ),
          const SizedBox(height: 16),
          _SectionHeader('Preferences', theme: theme),
          _CardTile(
            icon: Icons.settings_outlined,
            title: 'Settings',
            subtitle: 'Personalize Spendception',
            onTap: () => _push(context, const SettingsScreen()),
          ),
          const SizedBox(height: 16),
          _SectionHeader('Manage', theme: theme),
          _CardTile(
            icon: Icons.assessment_outlined,
            title: 'Reports & wrapped',
            subtitle: 'Monthly insights and summaries',
            onTap: () => _push(context, const ReportsScreen()),
          ),
          _CardTile(
            icon: Icons.flag_outlined,
            title: 'Challenges',
            subtitle: 'Goals and guardrails',
            onTap: () => _push(context, const ChallengesScreen()),
          ),
          _CardTile(
            icon: Icons.tune_rounded,
            title: 'Rules & budgets',
            subtitle: 'Spend thresholds and nudges',
            onTap: () => _push(context, const BudgetsScreen()),
          ),
          const SizedBox(height: 16),
          _SectionHeader('Support', theme: theme),
          _CardTile(
            icon: Icons.info_outline,
            title: 'About',
            subtitle: 'Version and credits',
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Spendception',
              applicationVersion: '1.0.0',
            ),
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label, {required this.theme});

  final String label;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.6),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
