import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class StatsTab extends StatelessWidget {
  final bool isDark;
  final String email;
  final bool isMobile;
  final double screenHeight;
  final FirebaseFirestore firestore;

  const StatsTab({
    super.key,
    required this.isDark,
    required this.email,
    required this.isMobile,
    required this.screenHeight,
    required this.firestore,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isDark ? AppColors.darkCard : AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Leaderboard', style: AppTextStyles.heading(context)),
            SizedBox(height: screenHeight * 0.015),
            FutureBuilder<QuerySnapshot>(
              future:
                  firestore
                      .collection('users')
                      .where('role', isEqualTo: 'student')
                      .orderBy('points', descending: true)
                      .limit(10)
                      .get(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text('No leaderboard data'));
                }
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i].data() as Map<String, dynamic>;
                    final uname = d['displayName'] ?? d['email'] ?? 'User';
                    final pts = d['points'] ?? 0;
                    final photoUrl = d['photoURL'];
                    final isCurrent = d['email'] == email;

                    return Card(
                      elevation: 2,
                      margin: EdgeInsets.symmetric(vertical: 6),
                      color: isDark ? AppColors.darkCard : AppColors.card,
                      child: ListTile(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:
                                isCurrent ? AppColors.primary : AppColors.muted,
                            border:
                                isCurrent
                                    ? Border.all(
                                      color: AppColors.primary,
                                      width: 2,
                                    )
                                    : null,
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: AppTextStyles.label(context).copyWith(
                                color:
                                    isCurrent
                                        ? Colors.white
                                        : Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          uname,
                          style: AppTextStyles.subtitle(context).copyWith(
                            fontWeight:
                                isCurrent ? FontWeight.w700 : FontWeight.w500,
                          ),
                          maxLines: 2,
                        ),
                        subtitle: Text(
                          '$pts pts',
                          style: AppTextStyles.label(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        trailing:
                            photoUrl != null
                                ? CircleAvatar(
                                  radius: 20,
                                  backgroundImage: CachedNetworkImageProvider(
                                    photoUrl,
                                  ),
                                  backgroundColor: AppColors.muted,
                                )
                                : CircleAvatar(
                                  radius: 20,
                                  backgroundColor:
                                      isDark
                                          ? Theme.of(
                                            context,
                                          ).colorScheme.primary
                                          : AppColors.muted,
                                  child: Icon(
                                    Icons.person,
                                    color:
                                        isDark ? Colors.white : AppColors.muted,
                                    size: 20,
                                  ),
                                ),
                        tileColor:
                            isCurrent
                                ? AppColors.primary.withOpacity(0.1)
                                : null,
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

