import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/screens/Profile/ChatPage.dart';

class ConnectionsTab extends StatefulWidget {
  final bool isDark;
  final String userId;
  final bool isMobile;
  final double screenHeight;
  final double screenWidth;
  final FirebaseFirestore firestore;

  const ConnectionsTab({
    super.key,
    required this.isDark,
    required this.userId,
    required this.isMobile,
    required this.screenHeight,
    required this.screenWidth,
    required this.firestore,
  });

  @override
  State<ConnectionsTab> createState() => _ConnectionsTabState();
}

class _ConnectionsTabState extends State<ConnectionsTab> {
  Future<void> addToFollowing(String followingUserId) async {
    try {
      await widget.firestore.collection('users').doc(widget.userId).update({
        'following': FieldValue.arrayUnion([followingUserId]),
      });

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await widget.firestore
            .collection('users')
            .doc(followingUserId)
            .collection('notifications')
            .add({
              'type': 'follow',
              'fromUserId': widget.userId,
              'fromDisplayName': currentUser.displayName ?? '',
              'fromEmail': currentUser.email ?? '',
              'title': 'New Follower',
              'body':
                  'You received a follow from "${currentUser.displayName ?? 'Someone'}".',
              'timestamp': FieldValue.serverTimestamp(),
              'read': false,
            });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to follow user: $e')));
    }
  }

  Future<void> removeFromFollowing(String unfollowUserId) async {
    try {
      await widget.firestore.collection('users').doc(widget.userId).update({
        'following': FieldValue.arrayRemove([unfollowUserId]),
      });

      await widget.firestore
          .collection('users')
          .doc(widget.userId)
          .collection('friends')
          .doc(unfollowUserId)
          .delete();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to unfollow user: $e')));
    }
  }

  Widget _buildFollowButton({
    required bool isFollowing,
    required String userId,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: widget.screenWidth * 0.03,
        vertical: widget.screenHeight * 0.008,
      ),
      decoration: BoxDecoration(
        color: isFollowing ? Colors.grey : AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isFollowing ? Icons.check : Icons.person_add,
              color: Colors.white,
              size: widget.screenWidth * 0.04,
            ),
            SizedBox(width: widget.screenWidth * 0.01),
            Text(
              isFollowing ? 'Following' : 'Follow',
              style: AppTextStyles.button(context).copyWith(
                color: Colors.white,
                fontSize: widget.screenWidth * 0.035,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFriendItem(Map<String, dynamic> friend, bool isFriend) {
    final displayName = friend['displayName'] ?? 'Unknown User';
    final bio = friend['bio'] ?? 'No bio available';

    return Card(
      color: widget.isDark ? AppColors.darkCard : AppColors.card,
      elevation: 2,
      margin: EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading:
            friend['photoURL'] != null
                ? CircleAvatar(
                  radius: widget.screenWidth * 0.05,
                  backgroundImage: CachedNetworkImageProvider(
                    friend['photoURL'],
                  ),
                  backgroundColor: AppColors.muted,
                )
                : CircleAvatar(
                  radius: widget.screenWidth * 0.05,
                  backgroundColor:
                      widget.isDark
                          ? Theme.of(context).colorScheme.primary
                          : AppColors.muted,
                  child: Icon(
                    Icons.person,
                    size: widget.screenWidth * 0.05,
                    color: widget.isDark ? Colors.white : AppColors.muted,
                  ),
                ),
        title: Text(displayName, style: AppTextStyles.subtitle(context)),
        subtitle: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            bio,
            style: AppTextStyles.subtitle(context),
            softWrap: false,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isFriend)
              IconButton(
                icon: Icon(
                  Icons.message,
                  color: AppColors.primary,
                  size: widget.screenWidth * 0.06,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => ChatPage(
                            userId: widget.userId,
                            friendId: friend['id'],
                            friendName: displayName,
                            friendPhotoUrl: friend['photoURL'],
                          ),
                    ),
                  );
                },
              ),
            if (!isFriend)
              StreamBuilder<DocumentSnapshot>(
                stream:
                    widget.firestore
                        .collection('users')
                        .doc(widget.userId)
                        .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return SizedBox.shrink();
                  }
                  final userData =
                      snapshot.data!.data() as Map<String, dynamic>;
                  final following = List<String>.from(
                    userData['following'] ?? [],
                  );
                  final isFollowing = following.contains(friend['id']);

                  return _buildFollowButton(
                    isFollowing: isFollowing,
                    userId: friend['id'],
                    onPressed: () async {
                      if (isFollowing) {
                        await removeFromFollowing(friend['id']);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Unfollowed $displayName')),
                        );
                      } else {
                        await addToFollowing(friend['id']);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Following $displayName')),
                        );
                      }
                      setState(() {});
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream:
          widget.firestore.collection('users').doc(widget.userId).snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return Center(child: Text('User data not found'));
        }

        final userData = userSnapshot.data!.data() as Map<String, dynamic>;
        final following = List<String>.from(userData['following'] ?? []);

        return StreamBuilder<QuerySnapshot>(
          stream: widget.firestore.collection('users').snapshots(),
          builder: (context, allUsersSnapshot) {
            if (allUsersSnapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }
            if (!allUsersSnapshot.hasData) {
              return Center(child: Text('No users found'));
            }

            final allUsers = allUsersSnapshot.data!.docs;
            final friends = <Map<String, dynamic>>[];
            final peopleYouMayKnow = <Map<String, dynamic>>[];

            for (var userDoc in allUsers) {
              if (userDoc.id == widget.userId) continue;

              final userData = userDoc.data() as Map<String, dynamic>;

              if ((userData['role'] ?? 'student') != 'student') continue;

              final userId = userDoc.id;
              final otherUserFollowing = List<String>.from(
                userData['following'] ?? [],
              );

              final isMutual =
                  following.contains(userId) &&
                  otherUserFollowing.contains(widget.userId);

              final userInfo = {
                'id': userId,
                'displayName':
                    (userData['displayName'] != null &&
                            userData['displayName']
                                .toString()
                                .trim()
                                .isNotEmpty)
                        ? userData['displayName']
                        : (userData['email'] ?? 'Unknown User'),
                'email': userData['email'] ?? '',
                'photoURL': userData['photoURL'],
                'bio':
                    (userData['bio'] != null &&
                            userData['bio'].toString().trim().isNotEmpty)
                        ? userData['bio']
                        : 'No bio available',
                'isMutual': isMutual,
                'isFollowing': following.contains(userId),
              };

              if (isMutual) {
                friends.add(userInfo);
              } else {
                peopleYouMayKnow.add(userInfo);
              }
            }

            return Card(
              color: widget.isDark ? AppColors.darkCard : AppColors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              child: Padding(
                padding: EdgeInsets.all(widget.isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Connections',
                      style: AppTextStyles.heading(
                        context,
                      ).copyWith(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: widget.screenHeight * 0.015),
                    if (friends.isNotEmpty) ...[
                      Text(
                        'Your Connections (${friends.length})',
                        style: AppTextStyles.subtitle(
                          context,
                        ).copyWith(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: widget.screenHeight * 0.01),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: friends.length,
                        itemBuilder: (context, i) {
                          final friend = friends[i];
                          return _buildFriendItem(friend, true);
                        },
                      ),
                      SizedBox(height: widget.screenHeight * 0.02),
                    ],
                    if (peopleYouMayKnow.isNotEmpty) ...[
                      Text(
                        'People You May Know (${peopleYouMayKnow.length})',
                        style: AppTextStyles.subtitle(
                          context,
                        ).copyWith(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: widget.screenHeight * 0.01),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: peopleYouMayKnow.length,
                        itemBuilder: (context, i) {
                          final person = peopleYouMayKnow[i];
                          return _buildFriendItem(person, false);
                        },
                      ),
                    ],
                    if (friends.isEmpty && peopleYouMayKnow.isEmpty) ...[
                      Center(
                        child: Text(
                          'No friends or suggestions found',
                          style: AppTextStyles.subtitle(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

