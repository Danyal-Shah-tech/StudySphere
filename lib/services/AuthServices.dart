import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:study_sphere_1/models/UserModel.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<UserModel> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      // Fetch additional user data from Firestore
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
      final userData = userDoc.data() ?? {};

      return UserModel(
        uid: user.uid,
        displayName: user.displayName ?? userData['displayName'] ?? 'User',
        email: user.email ?? '',
        role:
            userData['role'] ??
            'student', // Fetch role from Firestore, default to 'student'
      );
    } else {
      throw Exception('No user logged in');
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}

