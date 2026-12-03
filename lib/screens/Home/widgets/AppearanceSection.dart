import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:hugeicons/hugeicons.dart';

class AppearanceSection extends StatelessWidget {
  final bool darkModeEnabled;
  final ValueChanged<bool> onDarkModeChanged;
  final VoidCallback onLanguageTap;
  final String language;
  const AppearanceSection({
    super.key,
    required this.darkModeEnabled,
    required this.onDarkModeChanged,
    required this.onLanguageTap,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
      color: isDark ? AppColors.darkCard : AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Appearance', style: AppTextStyles.heading(context)),
            const SizedBox(height: 16),
            Row(
              children: [
                HugeIcon(
                  icon: HugeIcons.strokeRoundedMoon,
                  color: AppColors.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Dark Mode', style: AppTextStyles.label(context)),
                ),
                Switch(
                  value: darkModeEnabled,
                  onChanged: onDarkModeChanged,
                  activeColor: AppColors.primary,
                  inactiveThumbColor: AppColors.secondary,
                  inactiveTrackColor:
                      isDark ? AppColors.darkMuted : AppColors.muted,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 2),
              child: Text(
                darkModeEnabled ? 'Dark theme enabled' : 'Light theme enabled',
                style: AppTextStyles.subtitle(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

