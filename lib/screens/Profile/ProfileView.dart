import 'package:flutter/material.dart';
import 'package:study_sphere_1/screens/Profile/ProfilePage.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:study_sphere_1/screens/Profile/widgets/AboutTab.dart';
import 'package:study_sphere_1/screens/Profile/widgets/RewardsTab.dart';
import 'package:study_sphere_1/screens/Profile/widgets/StatsTab.dart';
import 'package:study_sphere_1/screens/Profile/widgets/ConnectionsTab.dart';
import 'package:study_sphere_1/screens/Progress/ProgressScreen.dart';

class ProfileView extends StatefulWidget {
  final User user;
  const ProfileView({super.key, required this.user});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  int selectedTab = 0;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> addToFollowing(String userId, String followingUserId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'following': FieldValue.arrayUnion([followingUserId]),
      });

      // Send follow request notification to the followed user
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await _firestore
            .collection('users')
            .doc(followingUserId)
            .collection('notifications')
            .add({
              'type': 'follow',
              'fromUserId': userId,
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

  // Call this when the recipient accepts the follow request notification
  Future<void> acceptFollowRequest(
    String currentUserId,
    String requesterUserId,
  ) async {
    try {
      // Add each other as friends (mutual)
      await _firestore.collection('users').doc(currentUserId).update({
        'following': FieldValue.arrayUnion([requesterUserId]),
      });
      await _firestore.collection('users').doc(requesterUserId).update({
        'following': FieldValue.arrayUnion([currentUserId]),
      });

      // Add to friends subcollection for both users
      await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('friends')
          .doc(requesterUserId)
          .set({
            'userId': requesterUserId,
            'timestamp': FieldValue.serverTimestamp(),
          });
      await _firestore
          .collection('users')
          .doc(requesterUserId)
          .collection('friends')
          .doc(currentUserId)
          .set({
            'userId': currentUserId,
            'timestamp': FieldValue.serverTimestamp(),
          });

      // Send notification to requester that their follow request was accepted
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await _firestore
            .collection('users')
            .doc(requesterUserId)
            .collection('notifications')
            .add({
              'type': 'friend_accept',
              'fromUserId': currentUserId,
              'fromDisplayName': currentUser.displayName ?? '',
              'fromEmail': currentUser.email ?? '',
              'title': 'Follow Accepted',
              'body':
                  '${currentUser.displayName ?? 'Someone'} accepted your follow. You are now friends!',
              'timestamp': FieldValue.serverTimestamp(),
              'read': false,
            });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to accept follow request: $e')),
      );
    }
  }

  Future<void> removeFromFollowing(String userId, String unfollowUserId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'following': FieldValue.arrayRemove([unfollowUserId]),
      });

      // Remove from friends collection
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('friends')
          .doc(unfollowUserId)
          .delete();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to unfollow user: $e')));
    }
  }

  double get screenWidth => MediaQuery.of(context).size.width;
  double get screenHeight => MediaQuery.of(context).size.height;
  bool get isMobile => screenWidth < 600;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appDataProvider = Provider.of<AppDataProvider>(context);
    final userModel = appDataProvider.user;

    if (appDataProvider.isLoading || userModel == null) {
      return Scaffold(
        backgroundColor:
            isDark ? AppColors.darkBackground : AppColors.background,
        appBar: AppBar(
          backgroundColor: isDark ? AppColors.darkCard : AppColors.card,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back,
              color: isDark ? AppColors.darkForeground : Colors.black,
              size: screenWidth * 0.06,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text('Profile', style: AppTextStyles.heading(context)),
          actions: [
            IconButton(
              icon: Icon(
                Icons.edit,
                color: isDark ? AppColors.darkForeground : Colors.black,
                size: screenWidth * 0.06,
              ),
              onPressed: null,
            ),
          ],
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final name =
        (userModel.displayName.trim().isNotEmpty)
            ? userModel.displayName
            : "Unknown User";

    final email = userModel.email;
    final photoUrl = userModel.photoURL;
    final points = userModel.points;
    final List<String> badges = List<String>.from(userModel.badges);
    final about =
        (userModel.bio != null && userModel.bio!.trim().isNotEmpty)
            ? userModel.bio!
            : "No bio available";

    final school = userModel.fieldOfInterest ?? 'N/A';
    final major = userModel.qualificationLevel ?? 'N/A';
    final year = userModel.rank ?? 'N/A';
    final joined =
        userModel.dob != null
            ? DateFormat('MMMM yyyy').format(userModel.dob!)
            : 'N/A';

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkCard : AppColors.card,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? AppColors.darkForeground : Colors.black,
            size: screenWidth * 0.06,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Profile', style: AppTextStyles.heading(context)),
        actions: [
          IconButton(
            icon: Icon(
              Icons.edit,
              color: isDark ? AppColors.darkForeground : Colors.black,
              size: screenWidth * 0.06,
            ),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfilePage(user: widget.user),
                ),
              );
              if (result == true) {
                await appDataProvider.fetchAllData();
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16 : 32,
            vertical: 24,
          ),
          child: Column(
            children: [
              // Profile Card
              Card(
                color: isDark ? AppColors.darkCard : AppColors.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 4,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: isMobile ? 16 : 32,
                  ),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () async {
                          // Implement image picker and update logic here
                        },
                        child: CircleAvatar(
                          radius:
                              isMobile
                                  ? screenWidth * 0.12
                                  : screenWidth * 0.08,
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
                                    size:
                                        isMobile
                                            ? screenWidth * 0.12
                                            : screenWidth * 0.08,
                                    color:
                                        isDark
                                            ? AppColors.darkForeground
                                            : Colors.white,
                                  )
                                  : null,
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.02),
                      Text(
                        name,
                        style: AppTextStyles.heading(context).copyWith(
                          fontSize: isMobile ? 24 : 28,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(email, style: AppTextStyles.subtitle(context)),
                      SizedBox(height: screenHeight * 0.02),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap:
                                () => _showPointsBottomSheet(context, points),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: screenWidth * 0.04,
                                vertical: screenHeight * 0.01,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.emoji_events,
                                    color: Colors.white,
                                    size: screenWidth * 0.045,
                                  ),
                                  SizedBox(width: screenWidth * 0.015),
                                  Text(
                                    '$points points',
                                    style: AppTextStyles.button(
                                      context,
                                    ).copyWith(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: screenWidth * 0.03),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => ProgressScreen(
                                        userId: widget.user.uid,
                                        initialTab: 1,
                                      ),
                                ),
                              );
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: screenWidth * 0.04,
                                vertical: screenHeight * 0.01,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.military_tech,
                                    color: Colors.white,
                                    size: screenWidth * 0.045,
                                  ),
                                  SizedBox(width: screenWidth * 0.015),
                                  Text(
                                    '${badges.length} badges',
                                    style: AppTextStyles.button(
                                      context,
                                    ).copyWith(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: screenHeight * 0.03),

              // Tabs
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        isDark
                            ? AppColors.darkForeground.withOpacity(0.2)
                            : Colors.black12,
                    width: 1,
                  ),
                ),
                padding: EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTabButton(
                        text: 'About',
                        index: 0,
                        isDark: isDark,
                      ),
                    ),
                    Expanded(
                      child: _buildTabButton(
                        text: 'Rewards',
                        index: 1,
                        isDark: isDark,
                      ),
                    ),
                    Expanded(
                      child: _buildTabButton(
                        text: 'Stats',
                        index: 2,
                        isDark: isDark,
                      ),
                    ),
                    Expanded(
                      child: _buildTabButton(
                        text: 'Connections',
                        index: 3,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: screenHeight * 0.03),

              // Tab Content
              _buildTabContent(
                selectedTab: selectedTab,
                isDark: isDark,
                about: about,
                school: school,
                major: major,
                year: year,
                joined: joined,
                points: points,
                badges: badges,
                email: email,
                userModel: userModel,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String text,
    required int index,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: () => setState(() => selectedTab = index),
      child: Container(
        decoration: BoxDecoration(
          color:
              selectedTab == index
                  ? (isDark
                      ? AppColors.darkForeground.withOpacity(0.1)
                      : AppColors.primary.withOpacity(0.1))
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                selectedTab == index
                    ? (isDark ? AppColors.darkForeground : AppColors.primary)
                    : Colors.transparent,
            width: 1,
          ),
        ),
        padding: EdgeInsets.symmetric(
          vertical: screenHeight * 0.015,
          horizontal: 2,
        ),
        child: Center(
          child: Text(
            text,
            style: AppTextStyles.label(context).copyWith(
              fontSize: isMobile ? screenWidth * 0.035 : screenWidth * 0.025,
              color:
                  selectedTab == index
                      ? (isDark ? AppColors.darkForeground : AppColors.primary)
                      : (isDark
                          ? AppColors.darkForeground.withOpacity(0.7)
                          : Colors.black54),
            ),
            textAlign: TextAlign.center,
            softWrap: false,
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent({
    required int selectedTab,
    required bool isDark,
    required String about,
    required String school,
    required String major,
    required String year,
    required String joined,
    required int points,
    required List<String> badges,
    required String email,
    required dynamic userModel,
  }) {
    switch (selectedTab) {
      case 0:
        return AboutTab(
          isDark: isDark,
          about: about,
          school: school,
          major: major,
          year: year,
          joined: joined,
          isMobile: isMobile,
          screenHeight: screenHeight,
        );
      case 1:
        return RewardsTab(
          isDark: isDark,
          points: points,
          badges: badges,
          isMobile: isMobile,
          screenHeight: screenHeight,
        );
      case 2:
        return StatsTab(
          isDark: isDark,
          email: email,
          isMobile: isMobile,
          screenHeight: screenHeight,
          firestore: _firestore,
        );
      case 3:
        return ConnectionsTab(
          isDark: isDark,
          userId: widget.user.uid,
          isMobile: isMobile,
          screenHeight: screenHeight,
          screenWidth: screenWidth,
          firestore: _firestore,
        );
      default:
        return AboutTab(
          isDark: isDark,
          about: about,
          school: school,
          major: major,
          year: year,
          joined: joined,
          isMobile: isMobile,
          screenHeight: screenHeight,
        );
    }
  }

  void _showPointsBottomSheet(BuildContext context, int totalPoints) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appDataProvider = Provider.of<AppDataProvider>(
      context,
      listen: false,
    );
    final userModel = appDataProvider.user;

    // Get actual AI Points from user model
    final aiToolsPoints = userModel?.aiPoints ?? 0;

    // Remaining points from notes (upload + share combined)
    final notesPoints = totalPoints - aiToolsPoints;

    showModalBottomSheet(
      context: context,
      builder:
          (context) => Container(
            color: isDark ? AppColors.darkCard : AppColors.card,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    'Points Division',
                    style: AppTextStyles.heading(
                      context,
                    ).copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 24),
                _buildPointsDivisionItem(
                  context: context,
                  icon: Icons.smart_toy,
                  title: 'AI Tools Usage',
                  description: 'Quizzes & Summaries',
                  points: aiToolsPoints,
                  pointsPerAction: 10,
                  isDark: isDark,
                ),
                const SizedBox(height: 16),
                _buildPointsDivisionItem(
                  context: context,
                  icon: Icons.description,
                  title: 'Notes Points',
                  description: 'Upload & Share Notes',
                  points: notesPoints,
                  pointsPerAction: null,
                  isDark: isDark,
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary, width: 1),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Points',
                        style: AppTextStyles.subtitle(
                          context,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '$totalPoints pts',
                        style: AppTextStyles.heading(context).copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildPointsDivisionItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    required int points,
    required int? pointsPerAction,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.subtitle(
                  context,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                description,
                style: AppTextStyles.label(context).copyWith(
                  color:
                      isDark
                          ? AppColors.darkForeground.withOpacity(0.6)
                          : Colors.black54,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$points pts',
              style: AppTextStyles.subtitle(
                context,
              ).copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            if (pointsPerAction != null)
              Text(
                '(+$pointsPerAction per action)',
                style: AppTextStyles.label(context).copyWith(
                  fontSize: 11,
                  color:
                      isDark
                          ? AppColors.darkForeground.withOpacity(0.5)
                          : Colors.black45,
                ),
              ),
          ],
        ),
      ],
    );
  }
}


