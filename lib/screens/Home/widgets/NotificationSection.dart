import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class NotificationSection extends StatelessWidget {
  final bool pushEnabled;
  final bool emailEnabled;
  final bool remindersEnabled;
  final ValueChanged<bool> onPushChanged;
  final ValueChanged<bool> onEmailChanged;
  final ValueChanged<bool> onRemindersChanged;
  const NotificationSection({
    super.key,
    required this.pushEnabled,
    required this.emailEnabled,
    required this.remindersEnabled,
    required this.onPushChanged,
    required this.onEmailChanged,
    required this.onRemindersChanged,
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
            Text('Notifications', style: AppTextStyles.heading(context)),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.notifications, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Push Notifications',
                    style: AppTextStyles.label(context),
                  ),
                ),
                Switch(
                  value: pushEnabled,
                  onChanged: onPushChanged,
                  activeColor: AppColors.primary,
                  inactiveThumbColor: AppColors.secondary,
                  inactiveTrackColor:
                      isDark ? AppColors.darkMuted : AppColors.muted,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 36.0, top: 2, bottom: 8),
              child: Text(
                'Receive notifications on device',
                style: AppTextStyles.muted(context),
              ),
            ),
            Row(
              children: [
                Icon(Icons.email, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Email Notifications',
                    style: AppTextStyles.label(context),
                  ),
                ),
                Switch(
                  value: emailEnabled,
                  onChanged: onEmailChanged,
                  activeColor: AppColors.primary,
                  inactiveThumbColor: AppColors.secondary,
                  inactiveTrackColor:
                      isDark ? AppColors.darkMuted : AppColors.muted,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 36.0, top: 2, bottom: 8),
              child: Text(
                'Get updates via email',
                style: AppTextStyles.muted(context),
              ),
            ),
            Row(
              children: [
                Icon(Icons.alarm, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Study Reminders',
                    style: AppTextStyles.label(context),
                  ),
                ),
                Switch(
                  value: remindersEnabled,
                  onChanged: onRemindersChanged,
                  activeColor: AppColors.primary,
                  inactiveThumbColor: AppColors.secondary,
                  inactiveTrackColor:
                      isDark ? AppColors.darkMuted : AppColors.muted,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 36.0, top: 2),
              child: Text(
                'Daily study session reminders',
                style: AppTextStyles.muted(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

