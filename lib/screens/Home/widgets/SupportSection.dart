import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:hugeicons/hugeicons.dart' show HugeIcon, HugeIcons;
import 'package:url_launcher/url_launcher.dart';

class SupportSection extends StatelessWidget {
  final VoidCallback onSendFeedback;
  final VoidCallback onContactSupport;
  const SupportSection({
    super.key,
    required this.onSendFeedback,
    required this.onContactSupport,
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
            Text('Support', style: AppTextStyles.heading(context)),
            const SizedBox(height: 16),
            ListTile(
              leading: HugeIcon(
                icon: HugeIcons.strokeRoundedMessage01,
                color: AppColors.primary,
                size: 24,
              ),
              title: Text('Send Feedback', style: AppTextStyles.label(context)),
              trailing: HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight01,
                color: isDark ? AppColors.darkSubtitle : AppColors.subtitle,
                size: 22,
              ),
              onTap: onSendFeedback,
            ),
            ListTile(
              leading: HugeIcon(
                icon: HugeIcons.strokeRoundedCall,
                color: AppColors.primary,
                size: 24,
              ),
              title: Text(
                'Contact Support',
                style: AppTextStyles.label(context),
              ),
              trailing: HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight01,
                color: isDark ? AppColors.darkSubtitle : AppColors.subtitle,
                size: 22,
              ),
              onTap: () {
                showDialog(
                  context: context,
                  builder:
                      (context) => AlertDialog(
                        title: const Text('Contact Support'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Need help? You can reach our support team at:',
                            ),
                            const SizedBox(height: 8),
                            SelectableText(
                              'Email: final.project.sp.22@gmail.com',
                              style: AppTextStyles.label(
                                context,
                              ).copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.email),
                              label: const Text('Send Email to Admin'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                final Uri emailLaunchUri = Uri(
                                  scheme: 'mailto',
                                  path: 'final.project.sp.22@gmail.com',
                                  query: Uri.encodeFull(
                                    'subject=Support Request&body=Describe your issue here.',
                                  ),
                                );
                                // ignore: deprecated_member_use
                                await launchUrl(emailLaunchUri);
                              },
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
