import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/services/AuthCheck.dart';
import 'package:study_sphere_1/providers/User/ThemeProvider.dart';
import 'package:study_sphere_1/screens/Home/widgets/ProfileSection.dart';
import 'package:study_sphere_1/screens/Profile/ProfilePage.dart';
import 'package:study_sphere_1/screens/Home/widgets/AppearanceSection.dart';
import 'package:study_sphere_1/screens/Home/widgets/SupportSection.dart';
import 'package:study_sphere_1/screens/Home/widgets/DangerSection.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:study_sphere_1/screens/Home/Feedback.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Ensure that feedback_page.dart contains a widget named FeedbackPage

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String language = 'English';
  bool pushEnabled = true;
  bool emailEnabled = true;
  bool remindersEnabled = true;

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final appDataProvider = Provider.of<AppDataProvider>(context);
    final user = appDataProvider.user;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: isDark ? AppColors.darkCard : AppColors.card,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? AppColors.darkForeground : Colors.black,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileSection(
                onEdit: () {
                  if (user != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder:
                            (context) => ProfilePage(
                              user: FirebaseAuth.instance.currentUser!,
                            ),
                      ),
                    );
                  }
                },
              ),
              AppearanceSection(
                darkModeEnabled: themeProvider.isDarkMode,
                onDarkModeChanged: themeProvider.setDarkMode,
                onLanguageTap: () {},
                language: language,
              ),
              SupportSection(
                onSendFeedback: () {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => FeedbackPage(user: user),
                      ),
                    );
                  }
                },
                onContactSupport: () {
                  showDialog(
                    context: context,
                    builder:
                        (context) => AlertDialog(
                          title: const Text('Contact Support'),
                          content: const Text(
                            'Need help?\n\nYou can reach our support team at:\n\nEmail: support@studysphere.com\nPhone: +1-800-123-4567\n\nWe aim to respond within 24 hours. Please include your account email and a description of your issue.',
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
              DangerSection(
                onDeleteAccount: () {}, // Handled in DangerSection now
                onSignOut: () async {
                  // Clear login flag and sign out
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('isLoggedIn', false);
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const AuthCheck()),
                    );
                  }
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}


