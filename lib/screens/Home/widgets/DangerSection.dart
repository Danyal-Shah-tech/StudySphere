import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../FirebaseOptions.dart';
import 'package:study_sphere_1/services/AuthCheck.dart';

class DangerSection extends StatelessWidget {
  final VoidCallback onDeleteAccount;
  final VoidCallback onSignOut;
  const DangerSection({
    super.key,
    required this.onDeleteAccount,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const textColor = Colors.white;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
      color: isDark ? AppColors.darkCard : AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: textColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedLock,
                  color: textColor,
                  size: 24,
                ),
                label: Text(
                  'Change Password',
                  style: AppTextStyles.button(
                    context,
                  ).copyWith(color: textColor),
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) {
                      final newPasswordController = TextEditingController();
                      final confirmPasswordController = TextEditingController();
                      String? errorText;
                      return StatefulBuilder(
                        builder:
                            (context, setState) => AlertDialog(
                              title: const Text('Change Password'),
                              content: SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width * 0.8,
                                    maxHeight:
                                        MediaQuery.of(context).size.height *
                                        0.6,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: newPasswordController,
                                        obscureText: true,
                                        decoration: InputDecoration(
                                          labelText: 'New Password',
                                          errorText: errorText,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 12,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      TextField(
                                        controller: confirmPasswordController,
                                        obscureText: true,
                                        decoration: InputDecoration(
                                          labelText: 'Confirm Password',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 12,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () async {
                                    final newPassword =
                                        newPasswordController.text.trim();
                                    final confirmPassword =
                                        confirmPasswordController.text.trim();
                                    // Password constraints: min 8 chars, upper, lower, digit, symbol
                                    final passwordRegex = RegExp(
                                      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[\W_])[A-Za-z\d\W_]{8,}$',
                                    );
                                    if (newPassword.isEmpty ||
                                        confirmPassword.isEmpty) {
                                      setState(
                                        () =>
                                            errorText =
                                                'Please fill both fields.',
                                      );
                                      return;
                                    }
                                    if (newPassword != confirmPassword) {
                                      setState(
                                        () =>
                                            errorText =
                                                'Passwords do not match.',
                                      );
                                      return;
                                    }
                                    if (!passwordRegex.hasMatch(newPassword)) {
                                      setState(
                                        () =>
                                            errorText =
                                                'Password must include lowercase, uppercase, digit & symbol, min 8 chars',
                                      );
                                      return;
                                    }
                                    try {
                                      final user =
                                          FirebaseAuth.instance.currentUser;
                                      if (user != null) {
                                        await user.updatePassword(newPassword);
                                        Navigator.of(context).pop();
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Password changed successfully.',
                                            ),
                                          ),
                                        );
                                      }
                                    } on FirebaseAuthException catch (e) {
                                      setState(
                                        () => errorText = 'Error: ${e.message}',
                                      );
                                    } catch (e) {
                                      setState(
                                        () =>
                                            errorText =
                                                'Failed to change password.',
                                      );
                                    }
                                  },
                                  child: const Text('Change'),
                                ),
                              ],
                            ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: textColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedUser,
                  color: textColor,
                  size: 24,
                ),
                label: Text(
                  'Delete Account',
                  style: AppTextStyles.button(
                    context,
                  ).copyWith(color: textColor),
                ),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder:
                        (context) => AlertDialog(
                          title: const Text('Delete Account'),
                          content: const Text(
                            'Are you sure you want to delete your account? This action cannot be undone. All your data will be permanently removed.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                              ),
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                  );

                  if (confirmed != true) return;

                  // Show loading dialog
                  if (context.mounted) {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder:
                          (context) => const AlertDialog(
                            content: SizedBox(
                              height: 50,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          ),
                    );
                  }

                  try {
                    final user = FirebaseAuth.instance.currentUser;
                    if (user == null) throw Exception('Not authenticated');

                    // Delete user data from Firestore and Auth using HTTP endpoint
                    final idToken = await user.getIdToken();
                    final projectId =
                        DefaultFirebaseOptions.currentPlatform.projectId;
                    final url = Uri.parse(
                      'https://us-central1-$projectId.cloudfunctions.net/deleteUserHttp',
                    );

                    final resp = await http
                        .post(
                          url,
                          headers: {
                            'Content-Type': 'application/json',
                            'Authorization': 'Bearer $idToken',
                          },
                          body: jsonEncode({'uid': user.uid}),
                        )
                        .timeout(const Duration(seconds: 30));

                    if (resp.statusCode != 200) {
                      throw Exception(
                        'Failed to delete account: ${resp.statusCode} ${resp.body}',
                      );
                    }

                    // Close loading dialog
                    if (context.mounted) Navigator.of(context).pop();

                    // Sign out the user and clear local storage
                    await FirebaseAuth.instance.signOut();
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('isLoggedIn', false);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Account deleted successfully.'),
                      ),
                    );

                    // Navigate to auth check (login screen)
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const AuthCheck()),
                        (route) => false,
                      );
                    }
                  } catch (e) {
                    // Close loading dialog
                    if (context.mounted) {
                      Navigator.of(context).pop();

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to delete account: $e')),
                      );
                    }
                  }
                },
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.destructive,
                  foregroundColor: textColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedLogoutCircle01,
                  color: textColor,
                  size: 24,
                ),
                label: Text(
                  'Sign Out',
                  style: AppTextStyles.button(
                    context,
                  ).copyWith(color: textColor),
                ),
                onPressed: onSignOut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


