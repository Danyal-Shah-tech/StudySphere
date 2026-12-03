// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:audioplayers/audioplayers.dart';
// import 'package:study_sphere_1/screens/Groups/widgets/DocIcon.dart';
// import 'package:study_sphere_1/screens/Profile/ChatPage.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:study_sphere_1/utils/AppConstants.dart';

// class UserMediaSection extends StatefulWidget {
//   final String userId;
//   final String userName;
//   final String? photoUrl;
//   final double fontScaleFactor;
//   final VoidCallback? onUnfollow; // Callback to refresh parent

//   const UserMediaSection({
//     Key? key,
//     required this.userId,
//     required this.userName,
//     this.photoUrl,
//     required this.fontScaleFactor,
//     this.onUnfollow,
//   }) : super(key: key);

//   @override
//   State<UserMediaSection> createState() => _UserMediaSectionState();
// }

// class _UserMediaSectionState extends State<UserMediaSection> {
//   final currentUser = FirebaseAuth.instance.currentUser;
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   String? userBio;
//   bool _isFriend = false;

//   String get _chatId {
//     final ids = [currentUser!.uid, widget.userId]..sort();
//     return '${ids[0]}_${ids[1]}';
//   }

//   @override
//   void initState() {
//     super.initState();
//     _loadUserData();
//     _checkFriendship();
//   }

//   Future<void> _loadUserData() async {
//     try {
//       final snap = await _firestore.collection("users").doc(widget.userId).get();
//       if (snap.exists) {
//         setState(() {
//           userBio = snap["bio"] ?? "Hey there! I am using Study Sphere";
//         });
//       }
//     } catch (e) {
//       debugPrint('Error loading user bio: $e');
//     }
//   }

//   Future<void> _checkFriendship() async {
//     try {
//       // Check if mutual follow exists (friends)
//       final currentUserDoc = await _firestore.collection("users").doc(currentUser!.uid).get();
//       final otherUserDoc = await _firestore.collection("users").doc(widget.userId).get();

//       if (currentUserDoc.exists && otherUserDoc.exists) {
//         final currentUserData = currentUserDoc.data() as Map<String, dynamic>;
//         final otherUserData = otherUserDoc.data() as Map<String, dynamic>;

//         final currentUserFollowing = List<String>.from(currentUserData['following'] ?? []);
//         final otherUserFollowing = List<String>.from(otherUserData['following'] ?? []);

//         final isMutual = currentUserFollowing.contains(widget.userId) &&
//                         otherUserFollowing.contains(currentUser!.uid);

//         setState(() {
//           _isFriend = isMutual;
//         });
//       }
//     } catch (e) {
//       debugPrint('Error checking friendship: $e');
//     }
//   }

//   Future<List<Map<String, dynamic>>> _fetchStorageFiles(String type) async {
//     try {
//       // Try multiple possible paths for chat media
//       final paths = [
//         'chats/$_chatId',
//         'chat_files/$_chatId',
//         'chat_media/$_chatId'
//       ];

//       List<Map<String, dynamic>> allFiles = [];

//       for (final path in paths) {
//         try {
//           final storageRef = FirebaseStorage.instance.ref().child(path);
//           final listResult = await storageRef.listAll();

//           for (var item in listResult.items) {
//             try {
//               final metadata = await item.getMetadata();
//               final fileName = item.name;
//               final url = await item.getDownloadURL();
//               final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';

//               if (type == 'image' && ['jpg', 'jpeg', 'png', 'gif', 'webp', 'mp4', 'mov'].contains(ext)) {
//                 allFiles.add({
//                   'Name': fileName,
//                   'Url': url,
//                   'Type': 'image',
//                   'Timestamp': metadata.updated,
//                 });
//               } else if (type == 'document' &&
//                   ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt'].contains(ext)) {
//                 allFiles.add({
//                   'Name': fileName,
//                   'Url': url,
//                   'Type': 'document',
//                   'Timestamp': metadata.updated,
//                 });
//               } else if (type == 'voice' && ['m4a', 'mp3', 'wav', 'aac'].contains(ext)) {
//                 allFiles.add({
//                   'Name': fileName,
//                   'Url': url,
//                   'Type': 'voice',
//                   'Timestamp': metadata.updated,
//                 });
//               }
//             } catch (e) {
//               debugPrint('Error processing file ${item.name}: $e');
//             }
//           }
//         } catch (e) {
//           debugPrint('Error accessing path $path: $e');
//           continue; // Try next path
//         }
//       }

//       // Remove duplicates based on file name
//       allFiles = allFiles.fold<Map<String, Map<String, dynamic>>>(
//         {},
//         (map, file) {
//           map[file['Name']] = file;
//           return map;
//         },
//       ).values.toList();

//       // Sort by timestamp
//       allFiles.sort((a, b) {
//         final ta = a['Timestamp'] as DateTime?;
//         final tb = b['Timestamp'] as DateTime?;
//         if (ta == null && tb == null) return 0;
//         if (ta == null) return 1;
//         if (tb == null) return -1;
//         return tb.compareTo(ta);
//       });

//       return allFiles;
//     } catch (e) {
//       debugPrint('Error fetching storage files: $e');
//       return [];
//     }
//   }

//   Future<void> _unfollowUser() async {
//     try {
//       // Show confirmation dialog
//       final confirmed = await showDialog<bool>(
//         context: context,
//         builder: (context) => AlertDialog(
//           title: Text('Unfollow User'),
//           content: Text('Are you sure you want to unfollow ${widget.userName}? This will remove them from your friends and you won\'t be able to message them.'),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.of(context).pop(false),
//               child: Text('Cancel'),
//             ),
//             TextButton(
//               onPressed: () => Navigator.of(context).pop(true),
//               child: Text('Unfollow', style: TextStyle(color: Colors.red)),
//             ),
//           ],
//         ),
//       );

//       if (confirmed != true) return;

//       // Remove from following list
//       await _firestore.collection('users').doc(currentUser!.uid).update({
//         'following': FieldValue.arrayRemove([widget.userId]),
//       });

//       // Remove from friends collection if exists
//       await _firestore
//           .collection('users')
//           .doc(currentUser!.uid)
//           .collection('friends')
//           .doc(widget.userId)
//           .delete();

//       // Show success message
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('You unfollowed ${widget.userName}')),
//       );

//       // Callback to refresh parent widget
//       widget.onUnfollow?.call();

//       // Navigate back to previous screen
//       if (mounted) {
//         Navigator.pop(context);
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text("Error unfollowing user: $e")),
//         );
//       }
//       debugPrint('Error unfollowing user: $e');
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final fontScale = MediaQuery.of(context).textScaler.scale(widget.fontScaleFactor);
//     final padding = 16.0;

//     return Scaffold(
//       appBar: AppBar(
//         backgroundColor: isDark ? AppColors.darkCard : AppColors.card,
//         title: Text(
//           widget.userName,
//           style: TextStyle(
//             fontWeight: FontWeight.bold,
//             fontSize: 18 * fontScale,
//           ),
//         ),
//       ),
//       body: ListView(
//         padding: EdgeInsets.all(padding),
//         children: [
//           // User Profile Section
//           Card(
//             margin: EdgeInsets.only(bottom: padding),
//             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//             child: Padding(
//               padding: EdgeInsets.all(padding),
//               child: Column(
//                 children: [
//                   CircleAvatar(
//                     radius: 40 * fontScale,
//                     backgroundImage: widget.photoUrl != null
//                         ? CachedNetworkImageProvider(widget.photoUrl!)
//                         : null,
//                     child: widget.photoUrl == null
//                         ? Icon(Icons.person, size: 40 * fontScale)
//                         : null,
//                   ),
//                   SizedBox(height: 12),
//                   Text(
//                     widget.userName,
//                     style: TextStyle(
//                       fontWeight: FontWeight.bold,
//                       fontSize: 20 * fontScale,
//                     ),
//                   ),
//                   if (userBio != null) ...[
//                     SizedBox(height: 8),
//                     Text(
//                       userBio!,
//                       textAlign: TextAlign.center,
//                       style: TextStyle(
//                         fontSize: 14 * fontScale,
//                         color: Colors.grey[600],
//                       ),
//                     ),
//                   ],
//                   SizedBox(height: 16),

//                   // Action Buttons
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                     children: [
//                       if (_isFriend) // Only show message button for friends
//                         ElevatedButton.icon(
//                           onPressed: () {
//                             Navigator.push(
//                               context,
//                               MaterialPageRoute(
//                                 builder: (_) => ChatPage(
//                                   userId: currentUser!.uid,
//                                   friendId: widget.userId,
//                                   friendName: widget.userName,
//                                   friendPhotoUrl: widget.photoUrl,
//                                 ),
//                               ),
//                             );
//                           },
//                           icon: Icon(Icons.message, size: 18 * fontScale),
//                           label: Text('Message', style: TextStyle(fontSize: 14 * fontScale)),
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: AppColors.primary,
//                             foregroundColor: Colors.white,
//                           ),
//                         ),

//                       // Unfollow button (always visible if following)
//                       StreamBuilder<DocumentSnapshot>(
//                         stream: _firestore
//                             .collection('users')
//                             .doc(currentUser!.uid)
//                             .snapshots(),
//                         builder: (context, snapshot) {
//                           if (!snapshot.hasData) {
//                             return SizedBox.shrink();
//                           }
//                           final userData = snapshot.data!.data() as Map<String, dynamic>;
//                           final following = List<String>.from(userData['following'] ?? []);
//                           final isFollowing = following.contains(widget.userId);

//                           if (!isFollowing) {
//                             return SizedBox.shrink();
//                           }

//                           return ElevatedButton.icon(
//                             onPressed: _unfollowUser,
//                             icon: Icon(Icons.person_remove, size: 18 * fontScale),
//                             label: Text('Unfollow', style: TextStyle(fontSize: 14 * fontScale)),
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: Colors.red,
//                               foregroundColor: Colors.white,
//                             ),
//                           );
//                         },
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           // Media Tabs
//           DefaultTabController(
//             length: 3,
//             child: Column(
//               children: [
//                 Container(
//                   decoration: BoxDecoration(
//                     color: isDark ? AppColors.darkCard : Colors.grey[200],
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: TabBar(
//                     indicator: BoxDecoration(
//                       color: AppColors.primary,
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     labelColor: Colors.white,
//                     unselectedLabelColor: isDark ? Colors.white70 : Colors.black54,
//                     tabs: [
//                       Tab(text: 'Images'),
//                       Tab(text: 'Documents'),
//                       Tab(text: 'Voice'),
//                     ],
//                   ),
//                 ),
//                 SizedBox(
//                   height: 400,
//                   child: TabBarView(
//                     children: [
//                       _buildMediaGrid('image'),
//                       _buildMediaGrid('document'),
//                       _buildMediaGrid('voice'),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildMediaGrid(String type) {
//     return FutureBuilder<List<Map<String, dynamic>>>(
//       future: _fetchStorageFiles(type),
//       builder: (context, snapshot) {
//         if (snapshot.connectionState == ConnectionState.waiting) {
//           return Center(child: CircularProgressIndicator());
//         }

//         if (!snapshot.hasData || snapshot.data!.isEmpty) {
//           return Center(
//             child: Text(
//               'No ${type}s found',
//               style: TextStyle(fontSize: 16 * widget.fontScaleFactor),
//             ),
//           );
//         }

//         final files = snapshot.data!;

//         return GridView.builder(
//           gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
//             crossAxisCount: 2,
//             crossAxisSpacing: 8,
//             mainAxisSpacing: 8,
//           ),
//           itemCount: files.length,
//           itemBuilder: (context, index) {
//             final file = files[index];
//             return _buildMediaItem(file, type);
//           },
//         );
//       },
//     );
//   }

//   Widget _buildMediaItem(Map<String, dynamic> file, String type) {
//     final fileName = file['Name'] as String;
//     final url = file['Url'] as String;
//     final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';

//     if (type == 'image') {
//       return GestureDetector(
//         onTap: () => _showImageDialog(url),
//         child: ClipRRect(
//           borderRadius: BorderRadius.circular(8),
//           child: CachedNetworkImage(
//             imageUrl: url,
//             fit: BoxFit.cover,
//             placeholder: (context, url) => Container(
//               color: Colors.grey[300],
//               child: Center(child: CircularProgressIndicator()),
//             ),
//             errorWidget: (context, url, error) => Container(
//               color: Colors.grey[300],
//               child: Icon(Icons.broken_image),
//             ),
//           ),
//         ),
//       );
//     } else if (type == 'document') {
//       return Card(
//         child: ListTile(
//           leading: DocIcon(fileName: fileName, size: 30, ext: ext, fontScale: widget.fontScaleFactor),
//           title: Text(
//             fileName,
//             maxLines: 2,
//             overflow: TextOverflow.ellipsis,
//             style: TextStyle(fontSize: 12 * widget.fontScaleFactor),
//           ),
//           onTap: () => _openUrl(url),
//         ),
//       );
//     } else if (type == 'voice') {
//       return Card(
//         child: ListTile(
//           leading: Icon(Icons.audiotrack, color: Colors.purple),
//           title: Text(
//             fileName,
//             maxLines: 2,
//             overflow: TextOverflow.ellipsis,
//             style: TextStyle(fontSize: 12 * widget.fontScaleFactor),
//           ),
//           trailing: IconButton(
//             icon: Icon(Icons.play_arrow),
//             onPressed: () => _playAudio(url),
//           ),
//         ),
//       );
//     }

//     return Container();
//   }

//   void _showImageDialog(String url) {
//     showDialog(
//       context: context,
//       builder: (context) => Dialog(
//         child: CachedNetworkImage(
//           imageUrl: url,
//           fit: BoxFit.contain,
//         ),
//       ),
//     );
//   }

//   Future<void> _openUrl(String url) async {
//     final uri = Uri.tryParse(url);
//     if (uri == null || !await launchUrl(uri)) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Could not open file")),
//       );
//     }
//   }

//   Future<void> _playAudio(String url) async {
//     final player = AudioPlayer();
//     try {
//       await player.play(UrlSource(url));
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Could not play audio")),
//       );
//     }
//   }
// }

// UserMediaSection.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:study_sphere_1/screens/Profile/ChatPage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

class UserMediaSection extends StatefulWidget {
  final String userId;
  final String userName;
  final String? photoUrl;
  final double fontScaleFactor;
  final VoidCallback? onUnfollow;

  const UserMediaSection({
    super.key,
    required this.userId,
    required this.userName,
    this.photoUrl,
    required this.fontScaleFactor,
    this.onUnfollow,
  });

  @override
  State<UserMediaSection> createState() => _UserMediaSectionState();
}

class _UserMediaSectionState extends State<UserMediaSection>
    with SingleTickerProviderStateMixin {
  final currentUser = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? userBio;
  bool _isFriend = false;
  List<Map<String, dynamic>> _commonGroups = [];

  // Tab controller for media types
  late TabController _tabController;

  // Media type states


  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();
    _checkFriendship();
    _loadCommonGroups();
    _loadAllMedia();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final snap =
          await _firestore.collection("users").doc(widget.userId).get();
      if (snap.exists) {
        setState(() {
          userBio = snap["bio"] ?? "Hey there! I am using Study Sphere";
        });
      }
    } catch (e) {
      debugPrint('Error loading user bio: $e');
    }
  }

  Future<void> _checkFriendship() async {
    try {
      final currentUserDoc =
          await _firestore.collection("users").doc(currentUser!.uid).get();
      final otherUserDoc =
          await _firestore.collection("users").doc(widget.userId).get();

      if (currentUserDoc.exists && otherUserDoc.exists) {
        final currentUserData = currentUserDoc.data() as Map<String, dynamic>;
        final otherUserData = otherUserDoc.data() as Map<String, dynamic>;

        final currentUserFollowing = List<String>.from(
          currentUserData['following'] ?? [],
        );
        final otherUserFollowing = List<String>.from(
          otherUserData['following'] ?? [],
        );

        final isMutual =
            currentUserFollowing.contains(widget.userId) &&
            otherUserFollowing.contains(currentUser!.uid);

        setState(() {
          _isFriend = isMutual;
        });
      }
    } catch (e) {
      debugPrint('Error checking friendship: $e');
    }
  }

  Future<void> _loadCommonGroups() async {
    try {
      // Get current user's groups
      final currentUserGroups =
          await _firestore
              .collection('groups')
              .where('members', arrayContains: currentUser!.uid)
              .get();

      // Get other user's groups
      final otherUserGroups =
          await _firestore
              .collection('groups')
              .where('members', arrayContains: widget.userId)
              .get();

      // Find common groups
      final currentUserGroupIds =
          currentUserGroups.docs.map((doc) => doc.id).toSet();
      final commonGroups =
          otherUserGroups.docs
              .where((doc) => currentUserGroupIds.contains(doc.id))
              .map((doc) {
                final data = doc.data();
                return {
                  'id': doc.id,
                  'name': data['name'] ?? 'Unknown Group',
                  'description': data['description'] ?? '',
                  'imageUrl': data['imageUrl'],
                  'memberCount': List.from(data['members'] ?? []).length,
                };
              })
              .toList();

      setState(() {
        _commonGroups = commonGroups;
      });
    } catch (e) {
      debugPrint('Error loading common groups: $e');
    }
  }

  Future<void> _loadAllMedia() async {
    await Future.wait([_loadImages(), _loadDocuments(), _loadLinks()]);
  }

  Future<void> _loadImages() async {
    try {
      setState(() {
      });

      setState(() {
      });
    } catch (e) {
      debugPrint('Error loading images: $e');
      setState(() {
      });
    }
  }

  Future<void> _loadDocuments() async {
    try {
      setState(() {
      });

      setState(() {
      });
    } catch (e) {
      debugPrint('Error loading documents: $e');
      setState(() {
      });
    }
  }

  Future<void> _loadLinks() async {
    try {
      setState(() {
      });

      setState(() {
      });
    } catch (e) {
      debugPrint('Error loading links: $e');
      setState(() {
      });
    }
  }




  Future<void> _unfollowUser() async {
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder:
            (context) => AlertDialog(
              title: Text('Unfollow User'),
              content: Text(
                'Are you sure you want to unfollow ${widget.userName}? This will remove them from your friends and you won\'t be able to message them.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(
                    'Unfollow',
                    style: AppTextStyles.error(
                      context,
                    ).copyWith(color: Colors.red),
                  ),
                ),
              ],
            ),
      );

      if (confirmed != true) return;

      await _firestore.collection('users').doc(currentUser!.uid).update({
        'following': FieldValue.arrayRemove([widget.userId]),
      });

      await _firestore
          .collection('users')
          .doc(currentUser!.uid)
          .collection('friends')
          .doc(widget.userId)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You unfollowed ${widget.userName}')),
      );

      widget.onUnfollow?.call();

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error unfollowing user: $e")));
      }
      debugPrint('Error unfollowing user: $e');
    }
  }








  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fontScale = MediaQuery.of(
      context,
    ).textScaler.scale(widget.fontScaleFactor);
    final padding = 16.0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkCard : AppColors.card,
        title: Text(
          widget.userName,
          style: AppTextStyles.heading(
            context,
          ).copyWith(fontWeight: FontWeight.bold, fontSize: 18 * fontScale),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.all(padding),
        children: [
          // User Profile Section
          Card(
            margin: EdgeInsets.only(bottom: padding),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: EdgeInsets.all(padding),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40 * fontScale,
                    backgroundImage:
                        widget.photoUrl != null
                            ? CachedNetworkImageProvider(widget.photoUrl!)
                            : null,
                    child:
                        widget.photoUrl == null
                            ? Icon(Icons.person, size: 40 * fontScale)
                            : null,
                  ),
                  SizedBox(height: 12),
                  Text(
                    widget.userName,
                    style: AppTextStyles.heading(context).copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 20 * fontScale,
                    ),
                  ),
                  if (userBio != null) ...[
                    SizedBox(height: 8),
                    Text(
                      userBio!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.subtitle(context).copyWith(
                        fontSize: 14 * fontScale,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                  SizedBox(height: 16),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (_isFriend)
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => ChatPage(
                                      userId: currentUser!.uid,
                                      friendId: widget.userId,
                                      friendName: widget.userName,
                                      friendPhotoUrl: widget.photoUrl,
                                    ),
                              ),
                            );
                          },
                          icon: Icon(Icons.message, size: 18 * fontScale),
                          label: Text(
                            'Message',
                            style: AppTextStyles.button(
                              context,
                            ).copyWith(fontSize: 14 * fontScale),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),

                      StreamBuilder<DocumentSnapshot>(
                        stream:
                            _firestore
                                .collection('users')
                                .doc(currentUser!.uid)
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
                          final isFollowing = following.contains(widget.userId);

                          if (!isFollowing) {
                            return SizedBox.shrink();
                          }

                          return ElevatedButton.icon(
                            onPressed: _unfollowUser,
                            icon: Icon(
                              Icons.person_remove,
                              size: 18 * fontScale,
                            ),
                            label: Text(
                              'Unfollow',
                              style: AppTextStyles.button(
                                context,
                              ).copyWith(fontSize: 14 * fontScale),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Groups in Common Section
          if (_commonGroups.isNotEmpty) ...[
            Card(
              margin: EdgeInsets.only(bottom: padding),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Groups in Common',
                      style: AppTextStyles.heading(context).copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 18 * fontScale,
                      ),
                    ),
                    SizedBox(height: 12),
                    ..._commonGroups
                        .map(
                          (group) => ListTile(
                            leading: CircleAvatar(
                              radius: 20 * fontScale,
                              backgroundImage:
                                  group['imageUrl'] != null
                                      ? CachedNetworkImageProvider(
                                        group['imageUrl']!,
                                      )
                                      : null,
                              child:
                                  group['imageUrl'] == null
                                      ? Icon(Icons.group, size: 20 * fontScale)
                                      : null,
                            ),
                            title: Text(
                              group['name'],
                              style: AppTextStyles.label(
                                context,
                              ).copyWith(fontSize: 14 * fontScale),
                            ),
                            subtitle: Text(
                              '${group['memberCount']} members',
                              style: AppTextStyles.muted(
                                context,
                              ).copyWith(fontSize: 12 * fontScale),
                            ),
                            onTap: () {
                              // Navigate to group details
                              // Navigator.push(context, MaterialPageRoute(
                              //   builder: (_) => GroupDetailsPage(groupId: group['id'])
                              // ));
                            },
                          ),
                        )
                        ,
                  ],
                ),
              ),
            ),
          ],

          //           // Media Tabs
          //           Card(
          //             margin: EdgeInsets.only(bottom: padding),
          //             shape: RoundedRectangleBorder(
          //               borderRadius: BorderRadius.circular(16),
          //             ),
          //             child: Padding(
          //               padding: EdgeInsets.all(padding),
          //               child: Column(
          //                 children: [
          //                   Container(
          //                     decoration: BoxDecoration(
          //                       color: isDark ? Colors.grey[800] : Colors.grey[100],
          //                       borderRadius: BorderRadius.circular(12),
          //                     ),
          //                     child: TabBar(
          //                       controller: _tabController,
          //                       indicator: BoxDecoration(
          //                         color: AppColors.primary,
          //                         borderRadius: BorderRadius.circular(12),
          //                       ),
          //                       labelStyle: AppTextStyles.label(context).copyWith(
          //                         fontWeight: FontWeight.bold,
          //                         fontSize: 14 * fontScale,
          //                       ),
          //                       unselectedLabelStyle: AppTextStyles.input(
          //                         context,
          //                       ).copyWith(fontSize: 14 * fontScale),
          //                       labelColor: Colors.white,
          //                       unselectedLabelColor:
          //                           isDark ? Colors.white70 : Colors.black54,
          //                       tabs: [
          //                         Tab(text: 'Media'),
          //                         Tab(text: 'Documents'),
          //                         Tab(text: 'Links'),
          //                       ],
          //                     ),
          //                   ),
          //                   SizedBox(height: 16),
          //                   SizedBox(
          //                     height: 400,
          //                     child: TabBarView(
          //                       controller: _tabController,
          //                       children: [
          //                         _buildMediaGrid(),
          //                         _buildDocumentList(),
          //                         _buildLinksList(),
          //                       ],
          //                     ),
          //                   ),
          //                 ],
          //               ),
          //             ),
          //           ),
        ],
      ),
    );
  }
}

// Video Player Widget
class VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;

  const VideoPlayerWidget({super.key, required this.videoUrl});

  @override
  _VideoPlayerWidgetState createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );
      await _videoPlayerController.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        showControls: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColors.primary,
          handleColor: AppColors.primary,
          backgroundColor: Colors.grey,
          bufferedColor: Colors.grey.shade400,
        ),
      );

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error initializing video: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading video')));
        Navigator.of(context).pop();
      }
    }
  }

  @override
  void dispose() {
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (_isLoading)
          Center(child: CircularProgressIndicator())
        else
          Chewie(controller: _chewieController!),
        Positioned(
          top: 10,
          right: 10,
          child: CircleAvatar(
            backgroundColor: Colors.black54,
            child: IconButton(
              icon: Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ],
    );
  }
}

// PDF Viewer from Bytes (Same as in ChatPage)
class PdfViewerFromBytes extends StatefulWidget {
  final List<int> pdfBytes;

  const PdfViewerFromBytes({super.key, required this.pdfBytes});

  @override
  _PdfViewerFromBytesState createState() => _PdfViewerFromBytesState();
}

class _PdfViewerFromBytesState extends State<PdfViewerFromBytes> {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.picture_as_pdf, size: 64, color: Colors.red),
          SizedBox(height: 16),
          Text(
            'PDF Viewer',
            style: AppTextStyles.heading(
              context,
            ).copyWith(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'PDF file (${widget.pdfBytes.length} bytes)',
            style: AppTextStyles.subtitle(
              context,
            ).copyWith(fontSize: 14, color: Colors.grey),
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              // Implement your PDF viewer logic here
              // This could be using pdfx, syncfusion, or any other PDF viewer you use in ChatPage
              _showPdfOptions();
            },
            child: Text('View PDF'),
          ),
        ],
      ),
    );
  }

  void _showPdfOptions() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('PDF Options'),
            content: Text('Choose how you want to view the PDF'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _downloadAndOpenPdf();
                },
                child: Text('Download & Open'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Add your in-app PDF viewer here
                },
                child: Text('View in App'),
              ),
            ],
          ),
    );
  }

  void _downloadAndOpenPdf() async {
    try {
      final tempDir = Directory.systemTemp;
      final file = File(
        '${tempDir.path}/document_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      await file.writeAsBytes(widget.pdfBytes);

      final uri = Uri.file(file.path);
      if (!await launchUrl(uri)) {
        throw Exception('Could not open PDF');
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error opening PDF: $e')));
    }
  }
}

// DOCX Viewer from Bytes (Same as in ChatPage)
class DocxViewerFromBytes extends StatefulWidget {
  final List<int> docxBytes;

  const DocxViewerFromBytes({super.key, required this.docxBytes});

  @override
  _DocxViewerFromBytesState createState() => _DocxViewerFromBytesState();
}

class _DocxViewerFromBytesState extends State<DocxViewerFromBytes> {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description, size: 64, color: Colors.blue),
          SizedBox(height: 16),
          Text(
            'DOCX Viewer',
            style: AppTextStyles.heading(
              context,
            ).copyWith(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Word document (${widget.docxBytes.length} bytes)',
            style: AppTextStyles.subtitle(
              context,
            ).copyWith(fontSize: 14, color: Colors.grey),
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              _downloadAndOpenDocx();
            },
            child: Text('Download & Open'),
          ),
        ],
      ),
    );
  }

  void _downloadAndOpenDocx() async {
    try {
      final tempDir = Directory.systemTemp;
      final file = File(
        '${tempDir.path}/document_${DateTime.now().millisecondsSinceEpoch}.docx',
      );
      await file.writeAsBytes(widget.docxBytes);

      final uri = Uri.file(file.path);
      if (!await launchUrl(uri)) {
        throw Exception('Could not open DOCX');
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error opening document: $e')));
    }
  }
}

