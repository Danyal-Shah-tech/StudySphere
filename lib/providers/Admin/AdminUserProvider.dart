import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUser {
  final String id;
  final String name;
  final String email;
  final String status;
  final int notes;
  final String joined;
  final int reports;
  final String? photoUrl;
  final String role;

  AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.status,
    required this.notes,
    required this.joined,
    required this.reports,
    this.photoUrl,
    this.role = 'student',
  });
}

class AdminUserProvider with ChangeNotifier {
  int get activeUsersCount => _users.where((u) => u.status == 'active').length;
  List<AdminUser> _users = [];
  bool _loading = true;
  String? _error;

  List<AdminUser> get users => _users;
  bool get loading => _loading;
  String? get error => _error;

  AdminUserProvider() {
    fetchUsers();
  }

  Future<void> reloadUsers() async {
    await fetchUsers();
  }

  Future<void> fetchUsers() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final usersSnap =
          await FirebaseFirestore.instance.collection('users').get();
      final reportsSnap =
          await FirebaseFirestore.instance.collection('reports').get();
      final reportsByUser = <String, int>{};
      for (var doc in reportsSnap.docs) {
        final reportedBy = doc['reportedBy'] as String?;
        if (reportedBy != null) {
          reportsByUser[reportedBy] = (reportsByUser[reportedBy] ?? 0) + 1;
        }
      }
      _users =
          usersSnap.docs
              .map((doc) {
                final data = doc.data();
                String joined = data['joined'] ?? '';
                if (joined.isNotEmpty) {
                  try {
                    final date = DateTime.parse(joined);
                    joined = "${date.day}/${date.month}/${date.year}";
                  } catch (e) {
                    joined = joined;
                  }
                }
                return AdminUser(
                  id: doc.id,
                  name: data['displayName'] ?? 'Unknown',
                  email: data['email'] ?? '',
                  status: data['status'] ?? 'active',
                  notes: data['notesUploaded'] ?? 0,
                  joined: joined,
                  reports: reportsByUser[doc.id] ?? 0,
                  photoUrl: data['photoURL'] as String?,
                  role: data['role'] ?? 'student',
                );
              })
              .where((user) => user.role == 'student')
              .toList();
      _loading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
    }
  }
}
