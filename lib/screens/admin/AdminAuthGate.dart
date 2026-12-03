import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:study_sphere_1/screens/admin/AdminPortalScreen.dart';

class AdminAuthGate extends StatelessWidget {
  final Widget userHome;
  const AdminAuthGate({super.key, required this.userHome});

  // Replace with your admin email(s) or logic
  bool isAdmin(User? user) {
    const adminEmails = ['admin@studysphere.com'];
    return user != null && adminEmails.contains(user.email);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (isAdmin(user)) {
          return const AdminPortalScreen();
        } else {
          return userHome;
        }
      },
    );
  }
}

