import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../../../../../FirebaseOptions.dart';
import 'package:study_sphere_1/providers/Admin/AdminUserProvider.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class AdminUserCard extends StatelessWidget {
  final String name;
  final String email;
  final String status;
  final int reports;
  final int notes;
  final String joined;
  final String? photoUrl;

  const AdminUserCard({
    super.key,
    required this.name,
    required this.email,
    required this.status,
    required this.reports,
    required this.notes,
    required this.joined,
    this.photoUrl,
  });

  Color get statusColor => status == 'active' ? Colors.green : Colors.red;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar with status dot
            Stack(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    shape: BoxShape.circle,
                  ),
                  child:
                      (photoUrl != null && photoUrl!.isNotEmpty)
                          ? ClipOval(
                            child: Image.network(
                              photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) => Icon(
                                    Icons.person,
                                    color: theme.colorScheme.primary,
                                    size: 28,
                                  ),
                            ),
                          )
                          : Icon(
                            Icons.person,
                            color: theme.colorScheme.primary,
                            size: 32,
                          ),
                ),
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color:
                          status == 'active' ? Color(0xFF4CAF50) : Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).cardColor,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            // Main info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email.isNotEmpty ? email : 'No email',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (reports > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red[700],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$reports reports',
                            style: AppTextStyles.button(context).copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF009688),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$notes Notes',
                          style: AppTextStyles.button(
                            context,
                          ).copyWith(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Joined: $joined',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color
                                ?.withOpacity(0.6),
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Notes: $notes',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withOpacity(
                            0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.visibility, color: theme.iconTheme.color),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  builder: (context) {
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewInsets.bottom,
                      ),
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.5,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 40,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 12),
                            CircleAvatar(
                              radius: 42,
                              backgroundColor: Colors.grey[200],
                              backgroundImage:
                                  (photoUrl != null && photoUrl!.isNotEmpty)
                                      ? NetworkImage(photoUrl!)
                                      : null,
                              child:
                                  (photoUrl == null || photoUrl!.isEmpty)
                                      ? Icon(
                                        Icons.person,
                                        size: 48,
                                        color: theme.colorScheme.primary,
                                      )
                                      : null,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              name,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              email.isNotEmpty ? email : 'No email',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.textTheme.bodySmall?.color
                                    ?.withOpacity(0.7),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Column(
                                  children: [
                                    Text(
                                      'Joined Date',
                                      style: AppTextStyles.subtitle(context),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      joined,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    Text(
                                      'Total Notes',
                                      style: AppTextStyles.subtitle(context),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$notes',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    Text(
                                      'Reports',
                                      style: AppTextStyles.subtitle(context),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$reports',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Spacer(),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                onPressed: () async {
                                  if (email.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Cannot delete user: Invalid email',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  // show loading
                                  showDialog(
                                    context: context,
                                    barrierDismissible: false,
                                    builder:
                                        (BuildContext ctx) => const AlertDialog(
                                          content: Row(
                                            children: [
                                              CircularProgressIndicator(),
                                              SizedBox(width: 16),
                                              Text('Deleting user...'),
                                            ],
                                          ),
                                        ),
                                  );
                                  try {
                                    final userSnap =
                                        await FirebaseFirestore.instance
                                            .collection('users')
                                            .where('email', isEqualTo: email)
                                            .limit(1)
                                            .get();
                                    if (userSnap.docs.isNotEmpty) {
                                      final userDoc = userSnap.docs.first;
                                      final userData = userDoc.data();
                                      final uid = userDoc.id;
                                      await FirebaseFirestore.instance
                                          .collection('deleted_users')
                                          .add({
                                            'displayName':
                                                userData['displayName'] ?? name,
                                            'email': email,
                                            'deletedAt':
                                                FieldValue.serverTimestamp(),
                                            'uid': uid,
                                            'notesUploaded':
                                                userData['notesUploaded'] ?? 0,
                                            'joined': userData['joined'] ?? '',
                                            'photoURL':
                                                userData['photoURL'] ?? '',
                                          });
                                      try {
                                        final currentUser =
                                            FirebaseAuth.instance.currentUser;
                                        if (currentUser == null)
                                          throw Exception('Not authenticated');
                                        final idToken =
                                            await currentUser.getIdToken();
                                        final projectId =
                                            DefaultFirebaseOptions
                                                .currentPlatform
                                                .projectId;
                                        final url = Uri.parse(
                                          'https://us-central1-$projectId.cloudfunctions.net/deleteUserHttp',
                                        );
                                        final resp = await http
                                            .post(
                                              url,
                                              headers: {
                                                'Content-Type':
                                                    'application/json',
                                                'Authorization':
                                                    'Bearer $idToken',
                                              },
                                              body: jsonEncode({'uid': uid}),
                                            )
                                            .timeout(
                                              const Duration(seconds: 30),
                                            );
                                        if (resp.statusCode != 200)
                                          throw Exception(
                                            'HTTP delete failed: ${resp.statusCode} ${resp.body}',
                                          );
                                      } catch (deleteErr) {
                                        debugPrint(
                                          'Failed to delete auth user: $deleteErr',
                                        );
                                        if (context.mounted)
                                          Navigator.of(context).pop();
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Failed to delete auth user: $deleteErr',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      await userDoc.reference.delete();
                                      if (context.mounted)
                                        Provider.of<AdminUserProvider>(
                                          context,
                                          listen: false,
                                        ).fetchUsers();
                                      Navigator.of(
                                        context,
                                      ).pop(); // close loading dialog
                                      if (context.mounted)
                                        Navigator.of(
                                          context,
                                        ).pop(); // close bottom sheet
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'User deleted successfully.',
                                          ),
                                        ),
                                      );
                                    } else {
                                      Navigator.of(context).pop();
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('User not found.'),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    debugPrint(
                                      'Exception during delete process: $e',
                                    );
                                    Navigator.of(context).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Failed to delete user: $e',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  'Delete User',
                                  style: AppTextStyles.button(
                                    context,
                                  ).copyWith(color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}


