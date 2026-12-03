import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';
import 'package:study_sphere_1/screens/Authentication/LoginPageUI.dart';
import 'package:study_sphere_1/screens/Profile/ProfilePage.dart';
import 'package:study_sphere_1/screens/admin/AdminPortalScreen.dart';
import 'package:study_sphere_1/screens/Authentication/EmailVerificationPage.dart';

class AuthCheck extends StatelessWidget {
  const AuthCheck({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final user = snapshot.data;
        // Fixed admin login: check for specific admin email
        if (user != null &&
            user.email != null &&
            user.email!.toLowerCase() == 'admin@studysphere.com') {
          // Import the admin portal screen at the top if not already
          return const AdminPortalScreen();
        }
        if (user != null) {
          // Check for admin first
          if (user.email != null &&
              user.email!.toLowerCase() == 'admin@studysphere.com') {
            return const AdminPortalScreen();
          }
          // Check email verification for regular users
          if (user.emailVerified && user.displayName != null) {
            return DashboardPage1(user: user);
          } else if (!user.emailVerified) {
            // User signed up with email/password but hasn't verified
            return EmailVerificationPage(user: user);
          } else {
            // User has verified email but no display name (Google sign-in or incomplete profile)
            return ProfilePage(user: user);
          }
        }
        return const LoginPage_UI();
      },
    );
  }
}


