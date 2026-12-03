import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:study_sphere_1/screens/Groups/GroupChatPage.dart';
import 'package:study_sphere_1/screens/Groups/CreateGroupScreen.dart';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/utils/ConnectivityHelper.dart';
import 'widgets/GroupCard.dart';

class StudyGroupsScreen extends StatefulWidget {
  final User user;
  const StudyGroupsScreen({super.key, required this.user});

  @override
  State<StudyGroupsScreen> createState() => _StudyGroupsScreenState();
}

class _StudyGroupsScreenState extends State<StudyGroupsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String selectedTab = "My Groups";

  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  Future<void> _loadGroups() async {
    // placeholder: any pre-loading logic can go here
    setState(() => _isLoading = false);
  }

  Future<void> _openGroup(String groupId, String groupName) async {
    // Reset unread count for this group for this user
    await _firestore
        .collection('users')
        .doc(widget.user.uid)
        .collection('group_unread')
        .doc(groupId)
        .set({'unread': 0}, SetOptions(merge: true));
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupChatPage(groupId: groupId, groupName: groupName),
      ),
    );
  }

  String _formatDate(dynamic ts) {
    DateTime? d;
    if (ts is Timestamp) d = ts.toDate();
    if (ts is DateTime) d = ts;
    if (d == null) return '';
    return '${d.month}/${d.day}/${d.year}';
  }

  /// Join group
  Future<void> _joinGroup(String groupId) async {
    final uid = widget.user.uid;
    try {
      await _firestore.collection('groups').doc(groupId).update({
        'members': FieldValue.arrayUnion([uid]),
        'memberCount': FieldValue.increment(1),
      });
      // Subscribe to FCM topic for this group
      await FirebaseMessaging.instance.subscribeToTopic('group_$groupId');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Joined group')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to join group: $e')));
      }
    }
  }

  /// Leave group; if leader and no other members -> delete group.
  Future<void> _leaveGroup(
    String groupId,
    List<dynamic> members,
    String? leader,
  ) async {
    final uid = widget.user.uid;
    try {
      // Unsubscribe from FCM topic for this group
      await FirebaseMessaging.instance.unsubscribeFromTopic('group_$groupId');
      if (leader == uid) {
        // leader is leaving
        final otherMembers = members.where((m) => m != uid).toList();
        if (otherMembers.isEmpty) {
          // delete group
          await _firestore.collection('groups').doc(groupId).delete();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'You left and group was deleted (no members left)',
                ),
              ),
            );
          }
        } else {
          // assign new leader (first other member)
          final newLeader = otherMembers.first as String;
          await _firestore.collection('groups').doc(groupId).update({
            'members': FieldValue.arrayRemove([uid]),
            'leader': newLeader,
            'memberCount': FieldValue.increment(-1),
            'admins': FieldValue.arrayRemove([uid]),
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('You left. New leader: $newLeader')),
            );
          }
        }
      } else {
        // normal member leaving
        await _firestore.collection('groups').doc(groupId).update({
          'members': FieldValue.arrayRemove([uid]),
          'memberCount': FieldValue.increment(-1),
          'admins': FieldValue.arrayRemove([uid]),
        });
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('You left the group')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to leave group: $e')));
      }
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _groupsStream() {
    // show only groups user joined in "My Groups", otherwise show all
    if (selectedTab == 'My Groups') {
      return _firestore
          .collection('groups')
          .where('members', arrayContains: widget.user.uid)
          .orderBy('lastTimestamp', descending: true)
          .snapshots();
    } else {
      return _firestore
          .collection('groups')
          .orderBy('lastTimestamp', descending: true)
          .snapshots();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = theme.scaffoldBackgroundColor;
    final cardColor = theme.cardColor;
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;
    final textColor = theme.textTheme.bodyLarge?.color ?? Colors.black;

    return FutureBuilder<bool>(
      future: ConnectivityHelper.hasInternetConnection(),
      builder: (context, connectivitySnapshot) {
        final hasConnection = connectivitySnapshot.data ?? false;

        if (!hasConnection &&
            connectivitySnapshot.connectionState == ConnectionState.done) {
          return Scaffold(
            backgroundColor: bg,
            body: SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.wifi_off,
                      size: 64,
                      color: textColor.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Connect to the internet to use Study Groups',
                      style: AppTextStyles.heading(
                        context,
                      ).copyWith(fontSize: 16, color: textColor),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => setState(() {}),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            title: Text(
              'Study Groups',
              style: AppTextStyles.heading(
                context,
              ).copyWith(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                final firebaseUser = FirebaseAuth.instance.currentUser;
                if (firebaseUser != null) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DashboardPage1(user: firebaseUser),
                    ),
                  );
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final screenWidth = MediaQuery.of(context).size.width;
                      final isSmallScreen = screenWidth < 360;

                      return ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: onPrimary,
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmallScreen ? 10 : 14,
                            vertical: isSmallScreen ? 8 : 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (_) => CreateGroupScreen(user: widget.user),
                            ),
                          );
                        },
                        icon: Icon(Icons.add, size: isSmallScreen ? 18 : 20),
                        label: Text(
                          'Create',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 13 : 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Search
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          child: TextField(
                            controller: _searchCtrl,
                            decoration: InputDecoration(
                              hintText: 'Search groups...',
                              prefixIcon: const Icon(Icons.search),
                              filled: true,
                              fillColor: cardColor,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 0,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(100),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Tabs - Slider
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap:
                                        () => setState(
                                          () => selectedTab = 'My Groups',
                                        ),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      curve: Curves.easeInOut,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            selectedTab == 'My Groups'
                                                ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                                : Colors.transparent,
                                        borderRadius: BorderRadius.circular(16),
                                        border:
                                            selectedTab == 'My Groups'
                                                ? null
                                                : Border.all(
                                                  color: Colors.grey[300]!,
                                                  width: 1,
                                                ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          'My Groups',
                                          style: AppTextStyles.heading(
                                            context,
                                          ).copyWith(
                                            color:
                                                selectedTab == 'My Groups'
                                                    ? Colors.white
                                                    : Colors.grey[700],
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GestureDetector(
                                    onTap:
                                        () => setState(
                                          () => selectedTab = 'Discover',
                                        ),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      curve: Curves.easeInOut,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            selectedTab == 'Discover'
                                                ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                                : Colors.transparent,
                                        borderRadius: BorderRadius.circular(16),
                                        border:
                                            selectedTab == 'Discover'
                                                ? null
                                                : Border.all(
                                                  color: Colors.grey[300]!,
                                                  width: 1,
                                                ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Discover',
                                          style: AppTextStyles.heading(
                                            context,
                                          ).copyWith(
                                            color:
                                                selectedTab == 'Discover'
                                                    ? Colors.white
                                                    : Colors.grey[700],
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Groups list (uses stream that depends on selectedTab)
                        Expanded(
                          child: StreamBuilder<
                            QuerySnapshot<Map<String, dynamic>>
                          >(
                            stream: _groupsStream(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }
                              if (!snapshot.hasData ||
                                  snapshot.data!.docs.isEmpty) {
                                return const Center(
                                  child: Text('No groups available.'),
                                );
                              }

                              final docs = snapshot.data!.docs;
                              // apply search text filtering client-side
                              final q = _searchCtrl.text.trim().toLowerCase();
                              final filtered =
                                  docs.where((doc) {
                                    final data = doc.data();
                                    if (q.isEmpty) return true;
                                    final name =
                                        (data['name'] as String?)
                                            ?.toLowerCase() ??
                                        '';
                                    final subj =
                                        (data['subject'] as String?)
                                            ?.toLowerCase() ??
                                        '';
                                    final desc =
                                        (data['description'] as String?)
                                            ?.toLowerCase() ??
                                        '';
                                    return name.contains(q) ||
                                        subj.contains(q) ||
                                        desc.contains(q);
                                  }).toList();

                              // Stream unread counts for all groupIds for the current user
                              Stream<Map<String, int>> streamUnreadCounts(
                                List<String> groupIds,
                              ) async* {
                                if (groupIds.isEmpty) {
                                  yield {};
                                  return;
                                }
                                yield* _firestore
                                    .collection('users')
                                    .doc(widget.user.uid)
                                    .collection('group_unread')
                                    .where(
                                      FieldPath.documentId,
                                      whereIn: groupIds,
                                    )
                                    .snapshots()
                                    .map((snap) {
                                      final unreadMap = <String, int>{};
                                      for (final doc in snap.docs) {
                                        unreadMap[doc.id] =
                                            (doc.data()['unread'] ?? 0) as int;
                                      }
                                      return unreadMap;
                                    });
                              }

                              return StreamBuilder<Map<String, int>>(
                                stream: streamUnreadCounts(
                                  filtered.map((doc) => doc.id).toList(),
                                ),
                                builder: (context, unreadSnapshot) {
                                  final unreadMap = unreadSnapshot.data ?? {};
                                  return ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      8,
                                      16,
                                      16,
                                    ),
                                    itemCount: filtered.length,
                                    itemBuilder: (context, index) {
                                      final doc = filtered[index];
                                      final data = doc.data();
                                      final groupId = doc.id;
                                      final name =
                                          (data['name'] as String?)
                                                      ?.trim()
                                                      .isNotEmpty ==
                                                  true
                                              ? data['name'] as String
                                              : 'Unnamed Group';
                                      final description =
                                          (data['description'] as String?) ??
                                          'No description';
                                      final subject =
                                          (data['subject'] as String?) ??
                                          'General';
                                      final createdAt = _formatDate(
                                        data['createdAt'],
                                      );
                                      final unread = unreadMap[groupId] ?? 0;
                                      final isLocked =
                                          (data['isPrivate'] as bool?) ?? false;
                                      final leader =
                                          (data['leader'] as String?) ?? '';
                                      // Removed unused admins variable
                                      final members = List<String>.from(
                                        data['members'] ?? [],
                                      );
                                      final memberCount =
                                          (data['memberCount'] as int?) ??
                                          members.length;
                                      final imageUrl =
                                          (data['profileImage'] as String?) ??
                                          '';
                                      final isMember = members.contains(
                                        widget.user.uid,
                                      );
                                      final isLeader =
                                          leader == widget.user.uid;
                                      return GroupCard(
                                        name: name,
                                        description: description,
                                        subject: subject,
                                        createdAt: createdAt,
                                        badgeCount: unread,
                                        leadingLetter:
                                            name.isNotEmpty
                                                ? name[0].toUpperCase()
                                                : 'G',
                                        locked: isLocked,
                                        crown: isLeader,
                                        imageUrl: imageUrl,
                                        membersCount: memberCount,
                                        isMember: isMember,
                                        onOpen: () => _openGroup(groupId, name),
                                        onJoin: () => _joinGroup(groupId),
                                        onLeave:
                                            () => _leaveGroup(
                                              groupId,
                                              members,
                                              leader,
                                            ),
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
          ),
        );
      },
    );
  }
}

//   // ...existing code...

//   Widget _groupCard({
//     required String name,
//     required String description,
//     required String subject,
//     required String createdAt,
//     required String leadingLetter,
//     required bool locked,
//     required bool crown,
//     required int badgeCount,
//     required String imageUrl,
//     required int membersCount,
//     required bool isMember,
//     required VoidCallback onOpen,
//     required VoidCallback onJoin,
//     required VoidCallback onLeave,
//   }) {
//     final theme = Theme.of(context);
//     final cardColor = theme.cardColor;
//     final primary = theme.colorScheme.primary;
//     final onPrimary = theme.colorScheme.onPrimary;

//     return GroupCard(
//       name: name,
//       description: description,
//       subject: subject,
//       createdAt: createdAt,
//       badgeCount: badgeCount,
//       leadingLetter: leadingLetter,
//       locked: locked,
//       crown: crown,
//       imageUrl: imageUrl,
//       membersCount: membersCount,
//       isMember: isMember,
//       onOpen: onOpen,
//       onJoin: onJoin,
//       onLeave: onLeave,
//     );
//   }
// }

