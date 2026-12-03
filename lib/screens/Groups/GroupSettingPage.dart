import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'widgets/GroupMediaSection.dart';
import 'widgets/GroupParticipantTile.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class GroupSettingPage extends StatefulWidget {
  final String groupId;
  final String groupName;
  final String groupDesc;
  final String groupImage;
  final String currentUserId;
  final double fontScaleFactor;
  final Function(double) onFontScaleChanged;

  const GroupSettingPage({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.groupDesc,
    required this.groupImage,
    required this.currentUserId,
    required this.fontScaleFactor,
    required this.onFontScaleChanged,
  });

  @override
  State<GroupSettingPage> createState() => _GroupSettingPageState();
}

class _GroupSettingPageState extends State<GroupSettingPage> {
  // Helper to get initials from a name
  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) {
      return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : '';
    }
    return parts
        .take(2)
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .join();
  }

  // Stub for group name dialog
  Future<void> _showChangeGroupNameDialog(
    BuildContext context,
    String currentName,
  ) async {
    final controller = TextEditingController(text: currentName);

    final success = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              'Change group name',
              style: AppTextStyles.heading(
                ctx,
              ).copyWith(fontSize: 18 * _fontScaleFactor),
            ),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'Enter new group name',
                border: OutlineInputBorder(),
              ),
              maxLength: 100,
              style: AppTextStyles.input(
                ctx,
              ).copyWith(fontSize: 14 * _fontScaleFactor),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: AppTextStyles.subtitle(ctx)),
              ),
              TextButton(
                onPressed: () async {
                  final newName = controller.text.trim();
                  if (newName.isEmpty) return;
                  try {
                    await FirebaseFirestore.instance
                        .collection('groups')
                        .doc(widget.groupId)
                        .update({'name': newName});
                    Navigator.pop(ctx, true);
                  } catch (e) {
                    Navigator.pop(ctx, false);
                  }
                },
                child: Text(
                  'Save',
                  style: AppTextStyles.subtitle(
                    ctx,
                  ).copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );

    if (success == true) {
      final newName = controller.text.trim();
      if (newName.isNotEmpty && mounted) {
        setState(() => _newGroupName = newName);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Group name updated')));
      }
    }
  }

  final TextEditingController _searchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final String _searchText = '';
  String _newGroupName = '';
  // ignore: unused_field
  bool _isUploading = false;
  double _fontScaleFactor = 1.0;

  // Voice recording variables
  final AudioRecorder _audioRecorder = AudioRecorder();
  // ignore: unused_field
  bool _isRecording = false;
  Timer? _recordTimer;

  // Audio player for preview and playback
  final AudioPlayer _audioPlayer = AudioPlayer();
  // String? _currentlyPlayingId;
  // Duration _currentPosition = Duration.zero;
  // Duration _totalDuration = Duration.zero;

  // @override
  // void initState() {
  //   super.initState();
  //   _fontScaleFactor = widget.fontScaleFactor;
  //   _loadFontSize();
  //   _audioPlayer.onPlayerStateChanged.listen((state) {
  //     if (mounted) setState(() {});
  //   });

  //   _audioPlayer.onPositionChanged.listen((position) {
  //     if (mounted) setState(() => _currentPosition = position);
  //   });

  //   _audioPlayer.onDurationChanged.listen((duration) {
  //     if (mounted) setState(() => _totalDuration = duration);
  //   });
  // }

  @override
  void dispose() {
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    _recordTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showChangeGroupDescriptionDialog(
    BuildContext context,
    String currentDesc,
  ) async {
    final controller = TextEditingController(text: currentDesc);
    await showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              'Change group description',
              style: AppTextStyles.heading(
                context,
              ).copyWith(fontSize: 18 * _fontScaleFactor),
            ),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'Enter group description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              style: AppTextStyles.input(
                context,
              ).copyWith(fontSize: 16 * _fontScaleFactor),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: AppTextStyles.subtitle(
                    context,
                  ).copyWith(fontSize: 14 * _fontScaleFactor),
                ),
              ),
              TextButton(
                onPressed: () async {
                  final newDesc = controller.text.trim();
                  await FirebaseFirestore.instance
                      .collection('groups')
                      .doc(widget.groupId)
                      .update({'description': newDesc});
                  Navigator.pop(context);
                },
                child: Text(
                  'Save',
                  style: AppTextStyles.subtitle(
                    context,
                  ).copyWith(fontSize: 14 * _fontScaleFactor),
                ),
              ),
            ],
          ),
    );
  }

  // ---------------------------
  // Edit / delete group photo
  // ---------------------------
  Future<void> _editGroupPhoto(BuildContext context) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
    );
    if (picked == null) return;
    setState(() => _isUploading = true);
    try {
      final file = File(picked.path);
      final storageRef = FirebaseStorage.instance.ref().child(
        'group_photos/${widget.groupId}/profile_image.jpg',
      );
      await storageRef.putFile(file);
      final url = await storageRef.getDownloadURL();
      await FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .update({'profileImage': url});
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to upload photo: $e')));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _deleteGroupPhoto(BuildContext context) async {
    try {
      final storageRef = FirebaseStorage.instance.ref().child(
        'group_photos/${widget.groupId}/profile_image.jpg',
      );
      await storageRef.delete();
      await FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .update({'profileImage': ''});
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete photo: $e')));
    }
  }

  // ---------------------------
  // Leave / Delete group helpers
  // ---------------------------
  Future<void> _leaveGroup(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Leave group', style: AppTextStyles.heading(ctx)),
            content: Text(
              'Are you sure you want to leave this group?',
              style: AppTextStyles.input(ctx),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: AppTextStyles.subtitle(ctx)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'Leave',
                  style: AppTextStyles.subtitle(
                    ctx,
                  ).copyWith(color: Colors.red),
                ),
              ),
            ],
          ),
    );
    if (confirm != true) return;

    try {
      final groupsRef = FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId);
      await groupsRef.update({
        'members': FieldValue.arrayRemove([widget.currentUserId]),
        'admins': FieldValue.arrayRemove([widget.currentUserId]),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You have left the group')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to leave group: $e')));
      }
    }
  }

  Future<void> _deleteGroup(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Delete group', style: AppTextStyles.heading(ctx)),
            content: Text(
              'This will permanently delete the group and its content. Continue?',
              style: AppTextStyles.input(ctx),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: AppTextStyles.subtitle(ctx)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'Delete',
                  style: AppTextStyles.subtitle(
                    ctx,
                  ).copyWith(color: Colors.red),
                ),
              ),
            ],
          ),
    );
    if (confirm != true) return;

    setState(() => _isUploading = true);
    try {
      final storage = FirebaseStorage.instance;
      // delete files in group_files
      final filesRef = storage.ref().child('group_files/${widget.groupId}');
      try {
        final list = await filesRef.listAll();
        for (final item in list.items) {
          await item.delete();
        }
      } catch (_) {}

      // delete group photo
      try {
        final photoRef = storage.ref().child(
          'group_photos/${widget.groupId}/profile_image.jpg',
        );
        await photoRef.delete();
      } catch (_) {}

      // delete messages subcollection (batch)
      final messagesRef = FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .collection('messages');
      try {
        final msgs = await messagesRef.limit(500).get();
        for (final m in msgs.docs) {
          await m.reference.delete();
        }
      } catch (_) {}

      // finally delete group doc
      await FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Group deleted')));
        // close settings and the chat screen that likely launched it
        Navigator.pop(context);
        try {
          Navigator.pop(context);
        } catch (_) {}
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to delete group: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showGroupOptionsMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: Text(
                    'Change group name',
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(fontSize: 16 * _fontScaleFactor),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _showChangeGroupNameDialog(
                      context,
                      _newGroupName.isNotEmpty
                          ? _newGroupName
                          : widget.groupName,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.description),
                  title: Text(
                    'Edit description',
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(fontSize: 16 * _fontScaleFactor),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _showChangeGroupDescriptionDialog(
                      context,
                      widget.groupDesc,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera),
                  title: Text(
                    'Change group photo',
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(fontSize: 16 * _fontScaleFactor),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _editGroupPhoto(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: Text(
                    'Delete group photo',
                    style: AppTextStyles.subtitle(context).copyWith(
                      fontSize: 16 * _fontScaleFactor,
                      color: Colors.red,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteGroupPhoto(context);
                  },
                ),
              ],
            ),
          ),
    );
  }

  // ---------------------------
  // Storage listing helper (used by media screen)
  // ---------------------------
  Future<List<Map<String, dynamic>>> _fetchStorageFiles(
    String groupId,
    String type,
  ) async {
    try {
      final storageRef = FirebaseStorage.instance.ref().child(
        'group_files/$groupId',
      );
      final listResult = await storageRef.listAll();
      final files = <Map<String, dynamic>>[];

      for (var item in listResult.items) {
        final metadata = await item.getMetadata();
        final fileName = item.name;
        final ext =
            fileName.contains('.')
                ? fileName.split('.').last.toLowerCase()
                : '';
        final url = await item.getDownloadURL();
        if (type == 'image' &&
            ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
          files.add({
            'Name': fileName,
            'Url': url,
            'Type': 'image',
            'Timestamp': metadata.updated,
          });
        } else if (type == 'document' &&
            [
              'pdf',
              'doc',
              'docx',
              'xls',
              'xlsx',
              'ppt',
              'pptx',
            ].contains(ext)) {
          files.add({
            'Name': fileName,
            'Url': url,
            'Type': 'document',
            'Timestamp': metadata.updated,
          });
        } else if (type == 'voice' && ['m4a'].contains(ext)) {
          files.add({
            'Name': fileName,
            'Url': url,
            'Type': 'voice',
            'Timestamp': metadata.updated,
          });
        }
      }

      files.sort((a, b) {
        final ta = a['Timestamp'] as DateTime?;
        final tb = b['Timestamp'] as DateTime?;
        if (ta == null && tb == null) return 0;
        if (ta == null) return 1;
        if (tb == null) return -1;
        return tb.compareTo(ta);
      });

      return files;
    } catch (e) {
      debugPrint('Error fetching storage files: $e');
      return [];
    }
  }

  // ---------------------------
  // Build UI
  // ---------------------------
  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final padding = screenWidth * 0.03;
    final fontScale = mediaQuery.textScaler.scale(_fontScaleFactor);

    final groupsRef = FirebaseFirestore.instance
        .collection('groups')
        .doc(widget.groupId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: groupsRef.snapshots(),
      builder: (context, groupSnap) {
        if (groupSnap.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
              title: Text(
                'Group info',
                style: AppTextStyles.heading(
                  context,
                ).copyWith(fontSize: 18 * fontScale),
              ),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (!groupSnap.hasData || groupSnap.data?.data() == null) {
          return Scaffold(
            appBar: AppBar(
              title: Text(
                'Group info',
                style: AppTextStyles.heading(
                  context,
                ).copyWith(fontSize: 18 * fontScale),
              ),
            ),
            body: const Center(child: Text('Group not found')),
          );
        }

        final groupData = groupSnap.data!.data()!;
        final groupName =
            _newGroupName.isNotEmpty
                ? _newGroupName
                : (groupData['name']?.toString() ?? 'Group');
        final groupPhoto = (groupData['profileImage']?.toString() ?? '');
        final groupDescription =
            (groupData['description']?.toString() ?? widget.groupDesc);
        final createdAtTs =
            groupData['createdAt'] is Timestamp
                ? (groupData['createdAt'] as Timestamp).toDate()
                : null;
        final createdStr =
            createdAtTs != null
                ? DateFormat('MMM d, yyyy').format(createdAtTs)
                : '';
        final rawMembers =
            (groupData['members'] as List<dynamic>?) ?? <dynamic>[];
        final members =
            rawMembers
                .map((e) => e?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList();
        final rawAdmins =
            (groupData['admins'] as List<dynamic>?) ?? <dynamic>[];
        final admins =
            rawAdmins
                .map((e) => e?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList();
        final isCurrentUserAdmin = admins.contains(widget.currentUserId);
        final creatorId =
            groupData['createdBy']?.toString() ??
            (admins.isNotEmpty ? admins.first : '');

        // Filtered members for search
        final filteredMembers =
            _searchText.isEmpty
                ? members
                : members
                    .where(
                      (uid) =>
                          uid.toLowerCase().contains(_searchText.toLowerCase()),
                    )
                    .toList();

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back,
                size: 24 * fontScale,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Group info',
              style: AppTextStyles.heading(
                context,
              ).copyWith(fontSize: 18 * fontScale),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.more_vert, size: 24 * fontScale),
                onPressed: () => _showGroupOptionsMenu(context),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(padding),
                  child: Column(
                    children: [
                      // Group info card
                      Card(
                        margin: EdgeInsets.only(bottom: padding),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 2,
                        child: Padding(
                          padding: EdgeInsets.all(padding * 1.5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Center(
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    GestureDetector(
                                      onTap:
                                          groupPhoto.isNotEmpty
                                              ? () {
                                                showDialog(
                                                  context: context,
                                                  builder:
                                                      (ctx) => Dialog(
                                                        child: InteractiveViewer(
                                                          child: Image.network(
                                                            groupPhoto,
                                                            fit: BoxFit.contain,
                                                            errorBuilder:
                                                                (
                                                                  context,
                                                                  error,
                                                                  st,
                                                                ) => Padding(
                                                                  padding:
                                                                      const EdgeInsets.all(
                                                                        24.0,
                                                                      ),
                                                                  child: Icon(
                                                                    Icons
                                                                        .broken_image,
                                                                    size: 48,
                                                                    color:
                                                                        Theme.of(
                                                                          context,
                                                                        ).colorScheme.error,
                                                                  ),
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                );
                                              }
                                              : null,
                                      child: CircleAvatar(
                                        radius: screenWidth * 0.15,
                                        backgroundImage:
                                            groupPhoto.isNotEmpty
                                                ? NetworkImage(groupPhoto)
                                                    as ImageProvider
                                                : null,
                                        backgroundColor:
                                            Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                        child:
                                            groupPhoto.isEmpty
                                                ? Text(
                                                  _initials(groupName),
                                                  style: AppTextStyles.heading(
                                                    context,
                                                  ).copyWith(
                                                    fontSize: 40 * fontScale,
                                                    color:
                                                        Theme.of(
                                                          context,
                                                        ).colorScheme.onPrimary,
                                                  ),
                                                )
                                                : null,
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: GestureDetector(
                                        onTap: () => _editGroupPhoto(context),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Theme.of(context).cardColor,
                                            shape: BoxShape.circle,
                                          ),
                                          padding: EdgeInsets.all(
                                            padding * 0.5,
                                          ),
                                          child: Icon(
                                            Icons.edit,
                                            size: 20 * fontScale,
                                            color:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: padding),
                              Text(
                                groupName,
                                style: AppTextStyles.heading(context).copyWith(
                                  fontSize: 22 * fontScale,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(
                                        context,
                                      ).textTheme.bodyLarge?.color,
                                ),
                              ),
                              SizedBox(height: padding * 0.5),
                              FutureBuilder<
                                DocumentSnapshot<Map<String, dynamic>>
                              >(
                                future:
                                    creatorId.isNotEmpty
                                        ? FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(creatorId)
                                            .get()
                                        : FirebaseFirestore.instance
                                            .collection('users')
                                            .doc('dummy')
                                            .get(),
                                builder: (context, creatorSnap) {
                                  String creatorName = 'Unknown';
                                  if (creatorSnap.hasData &&
                                      creatorSnap.data?.data() != null) {
                                    final creatorData =
                                        creatorSnap.data!.data()!;
                                    creatorName =
                                        creatorData['displayName']
                                            ?.toString() ??
                                        creatorData['name']?.toString() ??
                                        'Unknown';
                                  }
                                  return Text(
                                    'Created by $creatorName • $createdStr',
                                    style: AppTextStyles.muted(
                                      context,
                                    ).copyWith(
                                      fontSize: 13 * fontScale,
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color
                                          ?.withOpacity(0.6),
                                    ),
                                  );
                                },
                              ),
                              if (groupDescription.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(top: padding),
                                  child: Text(
                                    groupDescription,
                                    style: AppTextStyles.subtitle(
                                      context,
                                    ).copyWith(
                                      fontSize: 14 * fontScale,
                                      color:
                                          Theme.of(
                                            context,
                                          ).textTheme.bodyLarge?.color,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              SizedBox(height: padding),
                              Text(
                                'Chat Font Size',
                                style: AppTextStyles.label(context).copyWith(
                                  fontSize: 16 * fontScale,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(
                                        context,
                                      ).textTheme.bodyLarge?.color,
                                ),
                              ),
                              Slider(
                                value: _fontScaleFactor,
                                min: 0.8,
                                max: 1.4,
                                divisions: 6,
                                label: _fontScaleFactor.toStringAsFixed(1),
                                activeColor:
                                    Theme.of(context).colorScheme.primary,
                                onChanged: (value) {
                                  setState(() => _fontScaleFactor = value);
                                  widget.onFontScaleChanged(value);
                                  FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(widget.currentUserId)
                                      .set({
                                        'fontScale': value,
                                      }, SetOptions(merge: true));
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Media, Links and Documents Card
                      Card(
                        margin: EdgeInsets.only(bottom: padding),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            GroupMediaSection(
                              groupId: widget.groupId,
                              fontScale: fontScale,
                              padding: padding,
                              fetchStorageFiles: _fetchStorageFiles,
                              fontScaleFactor: _fontScaleFactor,
                            ),
                            // Participants list
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredMembers.length,
                              itemBuilder: (context, index) {
                                final uid = filteredMembers[index];
                                return FutureBuilder<
                                  DocumentSnapshot<Map<String, dynamic>>
                                >(
                                  future:
                                      FirebaseFirestore.instance
                                          .collection('users')
                                          .doc(uid)
                                          .get(),
                                  builder: (context, userSnap) {
                                    if (userSnap.connectionState ==
                                        ConnectionState.waiting) {
                                      return ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: Colors.grey.shade300,
                                        ),
                                        title: Text(
                                          'Loading...',
                                          style: AppTextStyles.subtitle(
                                            context,
                                          ).copyWith(fontSize: 16 * fontScale),
                                        ),
                                      );
                                    }
                                    if (!userSnap.hasData ||
                                        userSnap.data?.data() == null) {
                                      return ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: Colors.grey.shade300,
                                          child: const Icon(Icons.person),
                                        ),
                                        title: Text(
                                          'Unknown',
                                          style: AppTextStyles.subtitle(
                                            context,
                                          ).copyWith(fontSize: 16 * fontScale),
                                        ),
                                      );
                                    }
                                    final userData = userSnap.data!.data()!;
                                    final name =
                                        userData['displayName']?.toString() ??
                                        userData['name']?.toString() ??
                                        'Unknown';
                                    final photo =
                                        userData['profileImage']?.toString() ??
                                        userData['photoURL']?.toString() ??
                                        '';
                                    final lastSeen =
                                        userData['lastSeen'] is Timestamp
                                            ? (userData['lastSeen']
                                                    as Timestamp)
                                                .toDate()
                                            : null;
                                    final lastSeenStr =
                                        lastSeen != null
                                            ? 'Last seen ${DateFormat('h:mm a').format(lastSeen)}'
                                            : '';
                                    final isOnline =
                                        (userData['status']?.toString() ?? '')
                                            .toLowerCase() ==
                                        'online';
                                    final isAdmin = admins.contains(uid);
                                    if (_searchText.isNotEmpty &&
                                        !name.toLowerCase().contains(
                                          _searchText.toLowerCase(),
                                        )) {
                                      return const SizedBox.shrink();
                                    }
                                    // Determine trailing action: if current user is an admin,
                                    // allow them to remove regular members (not other admins or themselves).
                                    Widget? trailingWidget;
                                    final isRemovableByCurrentUser =
                                        isCurrentUserAdmin &&
                                        uid != widget.currentUserId &&
                                        !admins.contains(uid);
                                    if (isRemovableByCurrentUser) {
                                      trailingWidget = IconButton(
                                        icon: Icon(
                                          Icons.remove_circle,
                                          color: Colors.red,
                                          size: 22 * fontScale,
                                        ),
                                        onPressed: () async {
                                          final confirmed = await showDialog<
                                            bool
                                          >(
                                            context: context,
                                            builder:
                                                (ctx) => AlertDialog(
                                                  title: Text(
                                                    'Remove member',
                                                    style:
                                                        AppTextStyles.heading(
                                                          ctx,
                                                        ).copyWith(
                                                          fontSize:
                                                              18 * fontScale,
                                                        ),
                                                  ),
                                                  content: Text(
                                                    'Are you sure you want to remove $name from the group?',
                                                    style: AppTextStyles.input(
                                                      ctx,
                                                    ).copyWith(
                                                      fontSize: 14 * fontScale,
                                                    ),
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            ctx,
                                                            false,
                                                          ),
                                                      child: Text(
                                                        'Cancel',
                                                        style:
                                                            AppTextStyles.subtitle(
                                                              ctx,
                                                            ),
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            ctx,
                                                            true,
                                                          ),
                                                      child: Text(
                                                        'Remove',
                                                        style:
                                                            AppTextStyles.subtitle(
                                                              ctx,
                                                            ).copyWith(
                                                              color: Colors.red,
                                                            ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                          );
                                          if (confirmed == true) {
                                            try {
                                              await groupsRef.update({
                                                'members':
                                                    FieldValue.arrayRemove([
                                                      uid,
                                                    ]),
                                                'admins':
                                                    FieldValue.arrayRemove([
                                                      uid,
                                                    ]),
                                              });
                                              if (mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Removed $name',
                                                    ),
                                                  ),
                                                );
                                              }
                                            } catch (e) {
                                              if (mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Failed to remove member: $e',
                                                    ),
                                                  ),
                                                );
                                              }
                                            }
                                          }
                                        },
                                      );
                                    }

                                    return GroupParticipantTile(
                                      name: name,
                                      photo: photo,
                                      isOnline: isOnline,
                                      lastSeenStr: lastSeenStr,
                                      isAdmin: isAdmin,
                                      fontScale: fontScale,
                                      initials: _initials(name),
                                      trailing: trailingWidget,
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      // Admin sensitive actions
                      if (isCurrentUserAdmin)
                        Card(
                          margin: EdgeInsets.only(bottom: padding),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              ListTile(
                                leading: Icon(
                                  Icons.exit_to_app,
                                  color: Colors.red,
                                  size: 24 * fontScale,
                                ),
                                title: Text(
                                  'Leave group',
                                  style: AppTextStyles.subtitle(
                                    context,
                                  ).copyWith(
                                    fontSize: 16 * fontScale,
                                    color: Colors.red,
                                  ),
                                ),
                                onTap: () => _leaveGroup(context),
                              ),
                              Divider(height: 1),
                              ListTile(
                                leading: Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                  size: 24 * fontScale,
                                ),
                                title: Text(
                                  'Delete group',
                                  style: AppTextStyles.subtitle(
                                    context,
                                  ).copyWith(
                                    fontSize: 16 * fontScale,
                                    color: Colors.red,
                                  ),
                                ),
                                onTap: () => _deleteGroup(context),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
        // Floating action button for voice recording);
      },
    );
  }
}

