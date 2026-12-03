import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:hugeicons/hugeicons.dart';

class ProfileSection extends StatelessWidget {
  final VoidCallback onEdit;
  const ProfileSection({super.key, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('No user signed in'));
    }
    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final name = data?['displayName'] ?? user.displayName ?? 'N/A';
        final email = data?['email'] ?? user.email ?? 'N/A';
        final photoUrl = data?['photoURL'] ?? user.photoURL;

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
          color: isDark ? AppColors.darkCard : AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundImage:
                      photoUrl != null
                          ? CachedNetworkImageProvider(photoUrl)
                          : null,
                  backgroundColor:
                      isDark ? AppColors.darkMuted : AppColors.muted,
                  child:
                      photoUrl == null
                          ? Icon(
                            Icons.person,
                            size: 32,
                            color: isDark ? AppColors.darkAccent : Colors.white,
                          )
                          : null,
                ),
                const SizedBox(width: 16),
                Flexible(
                  fit: FlexFit.tight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: AppTextStyles.heading(context),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: AppTextStyles.subtitle(context),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedEdit02,
                    color: AppColors.primary,
                    size: 24,
                  ),
                  onPressed: onEdit,
                  tooltip: 'Edit Profile',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

