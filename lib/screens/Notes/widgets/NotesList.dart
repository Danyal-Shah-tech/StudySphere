import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:study_sphere_1/screens/Notes/widgets/PdfViewerScreen.dart';

import 'package:study_sphere_1/utils/AppConstants.dart';

class NotesList extends StatelessWidget {
  final BuildContext parentContext;
  final Stream<QuerySnapshot> query;
  final List<String> savedNoteIds;
  final Function(String noteId) onSave;
  final bool showUploader;
  final bool isSmallScreen;
  final Function(String url, String? name) onDownload;
  final Function(String url, String? name) onShare;
  final Function(String noteId)? onShareToConnections;
  final String searchQuery;
  final String? currentUserId;
  final bool showDelete;
  final Future<void> Function(String noteId, String? storagePath)? onDelete;
  final List<String> filterTags;
  final Function(String tag)? onTagClick;

  const NotesList({
    super.key,
    required this.parentContext,
    required this.query,
    required this.savedNoteIds,
    required this.onSave,
    required this.showUploader,
    required this.isSmallScreen,
    required this.onDownload,
    required this.onShare,
    this.onShareToConnections,
    required this.searchQuery,
    required this.currentUserId,
    this.showDelete = false,
    this.onDelete,
    this.filterTags = const [],
    this.onTagClick,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: StreamBuilder<QuerySnapshot>(
        stream: query,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: {snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [const Text('No notes available')],
              ),
            );
          }
          final notes =
              snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final fileName =
                    (data['fileName'] ?? '').toString().toLowerCase();
                // Only allow pdf, jpg, png
                if (!(fileName.endsWith('.pdf') ||
                    fileName.endsWith('.jpg') ||
                    fileName.endsWith('.jpeg') ||
                    fileName.endsWith('.png'))) {
                  return false;
                }
                final title = (data['title'] ?? '').toString().toLowerCase();
                final description =
                    (data['description'] ?? '').toString().toLowerCase();
                final tags =
                    List<String>.from(
                      data['tags'] ?? [],
                    ).map((t) => t.toLowerCase()).toList();
                // Tag filtering: if tags are selected, note must have at least one matching tag
                if (filterTags.isNotEmpty) {
                  final hasMatchingTag = filterTags.any(
                    (selectedTag) => tags.contains(selectedTag.toLowerCase()),
                  );
                  if (!hasMatchingTag) return false;
                }
                if (searchQuery.isNotEmpty) {
                  final query = searchQuery;
                  final matches =
                      title.contains(query) ||
                      description.contains(query) ||
                      tags.any((tag) => tag.contains(query));
                  if (!matches) return false;
                }
                return true;
              }).toList();
          return ListView.builder(
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final note = notes[index];
              final data = note.data() as Map<String, dynamic>;
              final fileName = data['fileName']?.toString() ?? 'Unnamed Note';
              final fileUrl = data['fileUrl']?.toString() ?? '';
              final title = data['title']?.toString() ?? fileName;
              final description = data['description']?.toString() ?? '';
              final tags = List<String>.from(data['tags'] ?? []);
              final userId = data['userId']?.toString() ?? '';
              final username =
                  data['userName']?.toString() ??
                  data['userEmail']?.toString() ??
                  'Anonymous';
              final displayName =
                  currentUserId != null && userId == currentUserId
                      ? 'You'
                      : username;
              final visibility = data['visibility']?.toString() ?? 'private';
              final timestamp =
                  (data['timestamp'] is Timestamp)
                      ? (data['timestamp'] as Timestamp).toDate()
                      : DateTime.now();
              final noteId = note.id;
              final isSaved = savedNoteIds.contains(noteId);
              final storagePath = data['storagePath']?.toString();
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                margin: const EdgeInsets.symmetric(vertical: 10),
                elevation: 1,
                child: Padding(
                  padding: EdgeInsets.all(isSmallScreen ? 10 : 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: () {
                              final lower = fileName.toLowerCase();
                              if (lower.endsWith('.pdf')) {
                                return Icon(
                                  Icons.picture_as_pdf,
                                  color: Colors.white,
                                );
                              } else if (lower.endsWith('.jpg') ||
                                  lower.endsWith('.jpeg') ||
                                  lower.endsWith('.png')) {
                                return Icon(Icons.image, color: Colors.white);
                              } else {
                                return Icon(
                                  Icons.insert_drive_file,
                                  color: Colors.white,
                                );
                              }
                            }(),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              title,
                              style: AppTextStyles.heading(context).copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: isSmallScreen ? 14 : 16,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              isSaved ? Icons.bookmark : Icons.bookmark_border,
                              color: AppColors.primary,
                            ),
                            onPressed: () => onSave(noteId),
                          ),
                          if (showDelete &&
                              onDelete != null &&
                              currentUserId != null &&
                              data['userId'] == currentUserId)
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              tooltip: 'Delete Note',
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: parentContext,
                                  builder:
                                      (ctx) => AlertDialog(
                                        title: const Text('Delete Note'),
                                        content: const Text(
                                          'Are you sure you want to delete this note? This cannot be undone.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed:
                                                () => Navigator.of(
                                                  ctx,
                                                ).pop(false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed:
                                                () =>
                                                    Navigator.of(ctx).pop(true),
                                            child: Text(
                                              'Delete',
                                              style: AppTextStyles.label(
                                                context,
                                              ).copyWith(color: Colors.red),
                                            ),
                                          ),
                                        ],
                                      ),
                                );
                                if (confirm == true) {
                                  await onDelete!(noteId, storagePath);
                                }
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (description.isNotEmpty)
                        Text(
                          description,
                          style: AppTextStyles.subtitle(
                            context,
                          ).copyWith(fontSize: isSmallScreen ? 12 : 14),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...tags.map(
                            (tag) => GestureDetector(
                              onTap: () {
                                onTagClick?.call(tag);
                              },
                              child: Chip(
                                label: Text(
                                  tag,
                                  style: AppTextStyles.label(context).copyWith(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                side: BorderSide(
                                  color: AppColors.primary,
                                  width: 1.5,
                                ),
                                backgroundColor: AppColors.primary,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                labelPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      isSmallScreen
                          ? Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.visibility, size: 16),
                                label: Text(
                                  'View',
                                  style: AppTextStyles.label(context).copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () {
                                  final urlLower = fileUrl.toLowerCase();
                                  final nameLower = fileName.toLowerCase();
                                  final isPdf =
                                      RegExp(
                                        r'\.pdf(\?|$)',
                                      ).hasMatch(urlLower) ||
                                      nameLower.endsWith('.pdf');
                                  final isImage =
                                      RegExp(
                                        r'\.(jpg|jpeg|png)(\?|$)',
                                      ).hasMatch(urlLower) ||
                                      nameLower.endsWith('.jpg') ||
                                      nameLower.endsWith('.jpeg') ||
                                      nameLower.endsWith('.png');
                                  if (isPdf) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (context) => PDFViewerScreen(
                                              fileUrl: fileUrl,
                                              fileName: fileName,
                                            ),
                                      ),
                                    );
                                  } else if (isImage) {
                                    showDialog(
                                      context: context,
                                      builder:
                                          (ctx) => Dialog(
                                            child: InteractiveViewer(
                                              child: Image.network(
                                                fileUrl,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ),
                                    );
                                  } else {
                                    onDownload(fileUrl, fileName);
                                  }
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.download, size: 16),
                                label: Text(
                                  'Download',
                                  style: AppTextStyles.label(context).copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () => onDownload(fileUrl, fileName),
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.share, size: 16),
                                label: Text(
                                  'Share',
                                  style: AppTextStyles.label(context).copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () {
                                  showModalBottomSheet(
                                    context: context,
                                    builder:
                                        (ctx) => SafeArea(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              ListTile(
                                                leading: const Icon(
                                                  Icons.share,
                                                ),
                                                title: const Text('Share'),
                                                onTap: () {
                                                  Navigator.pop(ctx);
                                                  onShare(fileUrl, fileName);
                                                },
                                              ),
                                              ListTile(
                                                leading: const Icon(
                                                  Icons.group,
                                                ),
                                                title: const Text(
                                                  'Share to connections',
                                                ),
                                                onTap: () async {
                                                  Navigator.pop(ctx);
                                                  // small delay to ensure the first sheet is dismissed
                                                  await Future.delayed(
                                                    const Duration(
                                                      milliseconds: 120,
                                                    ),
                                                  );
                                                  // Handler fired for sharing to connections
                                                  ScaffoldMessenger.of(
                                                    parentContext,
                                                  ).showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Opening connections...',
                                                      ),
                                                    ),
                                                  );
                                                  if (onShareToConnections !=
                                                      null) {
                                                    onShareToConnections!(
                                                      noteId,
                                                    );
                                                    return;
                                                  }

                                                  final uid = currentUserId;
                                                  if (uid == null) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'You must be signed in to share.',
                                                        ),
                                                      ),
                                                    );
                                                    return;
                                                  }

                                                  final userDoc =
                                                      await FirebaseFirestore
                                                          .instance
                                                          .collection('users')
                                                          .doc(uid)
                                                          .get();
                                                  final rawFollowing =
                                                      userDoc
                                                          .data()?['following'] ??
                                                      [];
                                                  final following = List<
                                                    String
                                                  >.from(
                                                    (rawFollowing as List)
                                                        .map(
                                                          (e) =>
                                                              e?.toString() ??
                                                              '',
                                                        )
                                                        .where(
                                                          (s) =>
                                                              s
                                                                  .trim()
                                                                  .isNotEmpty,
                                                        ),
                                                  );
                                                  if (following.isEmpty) {
                                                    showDialog(
                                                      context: context,
                                                      builder:
                                                          (dctx) => AlertDialog(
                                                            title: const Text(
                                                              'No connections',
                                                            ),
                                                            content: const Text(
                                                              'You are not following anyone yet.',
                                                            ),
                                                            actions: [
                                                              TextButton(
                                                                onPressed:
                                                                    () =>
                                                                        Navigator.pop(
                                                                          dctx,
                                                                        ),
                                                                child:
                                                                    const Text(
                                                                      'OK',
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                    );
                                                    return;
                                                  }

                                                  final docs =
                                                      await Future.wait(
                                                        following.map(
                                                          (id) =>
                                                              FirebaseFirestore
                                                                  .instance
                                                                  .collection(
                                                                    'users',
                                                                  )
                                                                  .doc(id)
                                                                  .get(),
                                                        ),
                                                      );

                                                  // Only include users who also follow the current user (mutual)
                                                  final connections =
                                                      docs.where((d) {
                                                        if (!d.exists) {
                                                          return false;
                                                        }
                                                        final dataMap =
                                                            d.data();
                                                        final otherFollowing =
                                                            List<String>.from(
                                                              (dataMap?['following']) ??
                                                                  [],
                                                            );
                                                        return otherFollowing
                                                            .contains(uid);
                                                      }).toList();
                                                  if (connections.isEmpty) {
                                                    showDialog(
                                                      context: context,
                                                      builder:
                                                          (dctx) => AlertDialog(
                                                            title: const Text(
                                                              'No connections',
                                                            ),
                                                            content: const Text(
                                                              'No mutual connections found.',
                                                            ),
                                                            actions: [
                                                              TextButton(
                                                                onPressed:
                                                                    () =>
                                                                        Navigator.pop(
                                                                          dctx,
                                                                        ),
                                                                child:
                                                                    const Text(
                                                                      'OK',
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                    );
                                                    return;
                                                  }

                                                  showModalBottomSheet(
                                                    context: parentContext,
                                                    builder: (listCtx) {
                                                      final selected =
                                                          <String>{};
                                                      return StatefulBuilder(
                                                        builder: (
                                                          cctx,
                                                          setModalState,
                                                        ) {
                                                          return SafeArea(
                                                            child: SizedBox(
                                                              height:
                                                                  MediaQuery.of(
                                                                        context,
                                                                      )
                                                                      .size
                                                                      .height *
                                                                  0.6,
                                                              child: Column(
                                                                children: [
                                                                  Padding(
                                                                    padding:
                                                                        const EdgeInsets.all(
                                                                          12.0,
                                                                        ),
                                                                    child: Text(
                                                                      'Share to connections',
                                                                      style: AppTextStyles.heading(
                                                                        context,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  Expanded(
                                                                    child: ListView.builder(
                                                                      itemCount:
                                                                          connections
                                                                              .length,
                                                                      itemBuilder: (
                                                                        cctx,
                                                                        i,
                                                                      ) {
                                                                        final d =
                                                                            connections[i];
                                                                        final data =
                                                                            d.data()
                                                                                as Map<
                                                                                  String,
                                                                                  dynamic
                                                                                >;
                                                                        final displayName =
                                                                            data['displayName'] ??
                                                                            data['userEmail'] ??
                                                                            'User';
                                                                        final friendId =
                                                                            d.id;
                                                                        final photo =
                                                                            data['photoURL']
                                                                                as String?;
                                                                        final isSelected =
                                                                            selected.contains(
                                                                              friendId,
                                                                            );
                                                                        return CheckboxListTile(
                                                                          value:
                                                                              isSelected,
                                                                          onChanged:
                                                                              (v) => setModalState(
                                                                                () =>
                                                                                    v!
                                                                                        ? selected.add(
                                                                                          friendId,
                                                                                        )
                                                                                        : selected.remove(
                                                                                          friendId,
                                                                                        ),
                                                                              ),
                                                                          title: Text(
                                                                            displayName,
                                                                          ),
                                                                          secondary: CircleAvatar(
                                                                            backgroundImage:
                                                                                photo !=
                                                                                        null
                                                                                    ? NetworkImage(
                                                                                      photo,
                                                                                    )
                                                                                    : null,
                                                                            backgroundColor:
                                                                                AppColors.muted,
                                                                          ),
                                                                        );
                                                                      },
                                                                    ),
                                                                  ),
                                                                  Padding(
                                                                    padding:
                                                                        const EdgeInsets.all(
                                                                          12.0,
                                                                        ),
                                                                    child: Row(
                                                                      children: [
                                                                        Expanded(
                                                                          child: ElevatedButton(
                                                                            onPressed:
                                                                                selected.isEmpty
                                                                                    ? null
                                                                                    : () async {
                                                                                      // send to all selected
                                                                                      final currentUser =
                                                                                          FirebaseAuth.instance.currentUser;
                                                                                      final senderName =
                                                                                          currentUser?.displayName ??
                                                                                          currentUser?.email ??
                                                                                          'You';
                                                                                      final ext =
                                                                                          fileName.contains(
                                                                                                '.',
                                                                                              )
                                                                                              ? fileName
                                                                                                  .split(
                                                                                                    '.',
                                                                                                  )
                                                                                                  .last
                                                                                                  .toLowerCase()
                                                                                              : '';
                                                                                      final imageExts = [
                                                                                        'jpg',
                                                                                        'jpeg',
                                                                                        'png',
                                                                                        'gif',
                                                                                        'bmp',
                                                                                        'webp',
                                                                                      ];
                                                                                      final type =
                                                                                          imageExts.contains(
                                                                                                ext,
                                                                                              )
                                                                                              ? 'image'
                                                                                              : 'file';

                                                                                      try {
                                                                                        for (final friendId in selected.toList()) {
                                                                                          final ids = [
                                                                                            uid,
                                                                                            friendId,
                                                                                          ]..sort();
                                                                                          final chatId =
                                                                                              '${ids[0]}_${ids[1]}';
                                                                                          final messageData = {
                                                                                            'content':
                                                                                                fileUrl,
                                                                                            'fileName':
                                                                                                fileName,
                                                                                            'senderId':
                                                                                                uid,
                                                                                            'senderName':
                                                                                                senderName,
                                                                                            'timestamp':
                                                                                                FieldValue.serverTimestamp(),
                                                                                            'type':
                                                                                                type,
                                                                                            'status':
                                                                                                'sent',
                                                                                            'noteId':
                                                                                                noteId,
                                                                                          };
                                                                                          await FirebaseFirestore.instance
                                                                                              .collection(
                                                                                                'chats',
                                                                                              )
                                                                                              .doc(
                                                                                                chatId,
                                                                                              )
                                                                                              .collection(
                                                                                                'messages',
                                                                                              )
                                                                                              .add(
                                                                                                messageData,
                                                                                              );
                                                                                          await FirebaseFirestore.instance
                                                                                              .collection(
                                                                                                'chats',
                                                                                              )
                                                                                              .doc(
                                                                                                chatId,
                                                                                              )
                                                                                              .set(
                                                                                                {
                                                                                                  'lastMessage':
                                                                                                      type ==
                                                                                                              'image'
                                                                                                          ? 'Photo'
                                                                                                          : (fileName.isNotEmpty
                                                                                                              ? fileName
                                                                                                              : 'File'),
                                                                                                  'lastMessageTime':
                                                                                                      FieldValue.serverTimestamp(),
                                                                                                  'participants': [
                                                                                                    uid,
                                                                                                    friendId,
                                                                                                  ],
                                                                                                },
                                                                                                SetOptions(
                                                                                                  merge:
                                                                                                      true,
                                                                                                ),
                                                                                              );
                                                                                        }

                                                                                        // Award points for sharing (3 points per share action)
                                                                                        await FirebaseFirestore.instance
                                                                                            .collection(
                                                                                              'users',
                                                                                            )
                                                                                            .doc(
                                                                                              uid,
                                                                                            )
                                                                                            .update(
                                                                                              {
                                                                                                'points': FieldValue.increment(
                                                                                                  3,
                                                                                                ),
                                                                                              },
                                                                                            );

                                                                                        Navigator.pop(
                                                                                          listCtx,
                                                                                        );
                                                                                        ScaffoldMessenger.of(
                                                                                          context,
                                                                                        ).showSnackBar(
                                                                                          SnackBar(
                                                                                            content: Text(
                                                                                              'Shared with ${selected.length} connection(s) - Earned 3 points!',
                                                                                            ),
                                                                                          ),
                                                                                        );
                                                                                      } catch (
                                                                                        e
                                                                                      ) {
                                                                                        ScaffoldMessenger.of(
                                                                                          context,
                                                                                        ).showSnackBar(
                                                                                          SnackBar(
                                                                                            content: Text(
                                                                                              'Failed to share: $e',
                                                                                            ),
                                                                                          ),
                                                                                        );
                                                                                      }
                                                                                    },
                                                                            child: Text(
                                                                              selected.isEmpty
                                                                                  ? 'Send'
                                                                                  : 'Send to ${selected.length}',
                                                                            ),
                                                                          ),
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              8,
                                                                        ),
                                                                        TextButton(
                                                                          onPressed:
                                                                              () => Navigator.pop(
                                                                                listCtx,
                                                                              ),
                                                                          child: const Text(
                                                                            'Cancel',
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      );
                                                    },
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                  );
                                },
                              ),
                              if (visibility == 'public' &&
                                  data['userId'] != currentUserId)
                                OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.flag,
                                    size: 16,
                                    color: Colors.red,
                                  ),
                                  label: Text(
                                    'Report',
                                    style: AppTextStyles.label(
                                      context,
                                    ).copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.red,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final reasonController =
                                        TextEditingController();
                                    final reason = await showDialog<String>(
                                      context: parentContext,
                                      builder:
                                          (ctx) => AlertDialog(
                                            title: const Text('Report Note'),
                                            content: TextField(
                                              controller: reasonController,
                                              decoration: const InputDecoration(
                                                labelText: 'Reason for report',
                                              ),
                                              maxLines: 3,
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed:
                                                    () =>
                                                        Navigator.of(ctx).pop(),
                                                child: const Text('Cancel'),
                                              ),
                                              ElevatedButton(
                                                onPressed:
                                                    () => Navigator.of(ctx).pop(
                                                      reasonController.text
                                                          .trim(),
                                                    ),
                                                child: const Text('Next'),
                                              ),
                                            ],
                                          ),
                                    );
                                    if (reason != null && reason.isNotEmpty) {
                                      final confirm = await showDialog<bool>(
                                        context: parentContext,
                                        builder:
                                            (ctx) => AlertDialog(
                                              title: const Text(
                                                'Confirm Report',
                                              ),
                                              content: SingleChildScrollView(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'You are reporting the following note:',
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      'Title: $title',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    if (description
                                                        .isNotEmpty) ...[
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        'Description: $description',
                                                      ),
                                                    ],
                                                    const SizedBox(height: 12),
                                                    Text(
                                                      'Reason:',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(reason),
                                                  ],
                                                ),
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed:
                                                      () => Navigator.of(
                                                        ctx,
                                                      ).pop(false),
                                                  child: const Text('Cancel'),
                                                ),
                                                ElevatedButton(
                                                  onPressed:
                                                      () => Navigator.of(
                                                        ctx,
                                                      ).pop(true),
                                                  child: const Text(
                                                    'Submit Report',
                                                  ),
                                                ),
                                              ],
                                            ),
                                      );
                                      if (confirm == true) {
                                        await FirebaseFirestore.instance
                                            .collection('reports')
                                            .add({
                                              'noteId': noteId,
                                              'noteTitle': title,
                                              'description': description,
                                              'reportedBy': currentUserId,
                                              'reason': reason,
                                              'timestamp': Timestamp.now(),
                                            });
                                        showDialog(
                                          context: parentContext,
                                          builder:
                                              (ctx) => AlertDialog(
                                                title: const Text(
                                                  'Report Submitted',
                                                ),
                                                content: const Text(
                                                  'Thank you for your report. The admin will review this content.',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed:
                                                        () =>
                                                            Navigator.of(
                                                              ctx,
                                                            ).pop(),
                                                    child: const Text('OK'),
                                                  ),
                                                ],
                                              ),
                                        );
                                      }
                                    }
                                  },
                                ),
                            ],
                          )
                          : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.visibility, size: 16),
                                label: Text(
                                  'View',
                                  style: AppTextStyles.label(context).copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () {
                                  final urlLower = fileUrl.toLowerCase();
                                  final nameLower = fileName.toLowerCase();
                                  final isPdf =
                                      RegExp(
                                        r'\.pdf(\?|$)',
                                      ).hasMatch(urlLower) ||
                                      nameLower.endsWith('.pdf');
                                  final isImage =
                                      RegExp(
                                        r'\.(jpg|jpeg|png)(\?|$)',
                                      ).hasMatch(urlLower) ||
                                      nameLower.endsWith('.jpg') ||
                                      nameLower.endsWith('.jpeg') ||
                                      nameLower.endsWith('.png');
                                  if (isPdf) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (context) => PDFViewerScreen(
                                              fileUrl: fileUrl,
                                              fileName: fileName,
                                            ),
                                      ),
                                    );
                                  } else if (isImage) {
                                    showDialog(
                                      context: context,
                                      builder:
                                          (ctx) => Dialog(
                                            child: InteractiveViewer(
                                              child: Image.network(
                                                fileUrl,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ),
                                    );
                                  } else {
                                    onDownload(fileUrl, fileName);
                                  }
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.download, size: 16),
                                label: Text(
                                  'Download',
                                  style: AppTextStyles.label(context).copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () => onDownload(fileUrl, fileName),
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.share, size: 16),
                                label: Text(
                                  'Share',
                                  style: AppTextStyles.label(context).copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () {
                                  showModalBottomSheet(
                                    context: context,
                                    builder:
                                        (ctx) => SafeArea(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              ListTile(
                                                leading: const Icon(
                                                  Icons.share,
                                                ),
                                                title: const Text('Share'),
                                                onTap: () {
                                                  Navigator.pop(ctx);
                                                  onShare(fileUrl, fileName);
                                                },
                                              ),
                                              ListTile(
                                                leading: const Icon(
                                                  Icons.group,
                                                ),
                                                title: const Text(
                                                  'Share to connections',
                                                ),
                                                onTap: () async {
                                                  Navigator.pop(ctx);
                                                  // short delay so UI has time to dismiss the options sheet
                                                  await Future.delayed(
                                                    const Duration(
                                                      milliseconds: 120,
                                                    ),
                                                  );
                                                  // Handler fired for sharing to connections
                                                  ScaffoldMessenger.of(
                                                    parentContext,
                                                  ).showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Opening connections...',
                                                      ),
                                                    ),
                                                  );
                                                  if (onShareToConnections !=
                                                      null) {
                                                    onShareToConnections!(
                                                      noteId,
                                                    );
                                                    return;
                                                  }

                                                  final uid = currentUserId;
                                                  if (uid == null) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'You must be signed in to share.',
                                                        ),
                                                      ),
                                                    );
                                                    return;
                                                  }

                                                  final userDoc =
                                                      await FirebaseFirestore
                                                          .instance
                                                          .collection('users')
                                                          .doc(uid)
                                                          .get();
                                                  final rawFollowing =
                                                      userDoc
                                                          .data()?['following'] ??
                                                      [];
                                                  final following = List<
                                                    String
                                                  >.from(
                                                    (rawFollowing as List)
                                                        .map(
                                                          (e) =>
                                                              e?.toString() ??
                                                              '',
                                                        )
                                                        .where(
                                                          (s) =>
                                                              s
                                                                  .trim()
                                                                  .isNotEmpty,
                                                        ),
                                                  );
                                                  if (following.isEmpty) {
                                                    showDialog(
                                                      context: context,
                                                      builder:
                                                          (dctx) => AlertDialog(
                                                            title: const Text(
                                                              'No connections',
                                                            ),
                                                            content: const Text(
                                                              'You are not following anyone yet.',
                                                            ),
                                                            actions: [
                                                              TextButton(
                                                                onPressed:
                                                                    () =>
                                                                        Navigator.pop(
                                                                          dctx,
                                                                        ),
                                                                child:
                                                                    const Text(
                                                                      'OK',
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                    );
                                                    return;
                                                  }

                                                  final docs =
                                                      await Future.wait(
                                                        following.map(
                                                          (id) =>
                                                              FirebaseFirestore
                                                                  .instance
                                                                  .collection(
                                                                    'users',
                                                                  )
                                                                  .doc(id)
                                                                  .get(),
                                                        ),
                                                      );

                                                  // Only include users who also follow the current user (mutual)
                                                  final connections =
                                                      docs.where((d) {
                                                        if (!d.exists) {
                                                          return false;
                                                        }
                                                        final dataMap =
                                                            d.data();
                                                        final otherFollowing =
                                                            List<String>.from(
                                                              (dataMap?['following']) ??
                                                                  [],
                                                            );
                                                        return otherFollowing
                                                            .contains(uid);
                                                      }).toList();
                                                  if (connections.isEmpty) {
                                                    showDialog(
                                                      context: context,
                                                      builder:
                                                          (dctx) => AlertDialog(
                                                            title: const Text(
                                                              'No connections',
                                                            ),
                                                            content: const Text(
                                                              'No mutual connections found.',
                                                            ),
                                                            actions: [
                                                              TextButton(
                                                                onPressed:
                                                                    () =>
                                                                        Navigator.pop(
                                                                          dctx,
                                                                        ),
                                                                child:
                                                                    const Text(
                                                                      'OK',
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                    );
                                                    return;
                                                  }

                                                  showModalBottomSheet(
                                                    context: parentContext,
                                                    builder: (listCtx) {
                                                      final selected =
                                                          <String>{};
                                                      return StatefulBuilder(
                                                        builder: (
                                                          cctx,
                                                          setModalState,
                                                        ) {
                                                          return SafeArea(
                                                            child: SizedBox(
                                                              height:
                                                                  MediaQuery.of(
                                                                        context,
                                                                      )
                                                                      .size
                                                                      .height *
                                                                  0.6,
                                                              child: Column(
                                                                children: [
                                                                  Padding(
                                                                    padding:
                                                                        const EdgeInsets.all(
                                                                          12.0,
                                                                        ),
                                                                    child: Text(
                                                                      'Share to connections',
                                                                      style: AppTextStyles.heading(
                                                                        context,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  Expanded(
                                                                    child: ListView.builder(
                                                                      itemCount:
                                                                          connections
                                                                              .length,
                                                                      itemBuilder: (
                                                                        cctx,
                                                                        i,
                                                                      ) {
                                                                        final d =
                                                                            connections[i];
                                                                        final data =
                                                                            d.data()
                                                                                as Map<
                                                                                  String,
                                                                                  dynamic
                                                                                >;
                                                                        final displayName =
                                                                            data['displayName'] ??
                                                                            data['userEmail'] ??
                                                                            'User';
                                                                        final friendId =
                                                                            d.id;
                                                                        final photo =
                                                                            data['photoURL']
                                                                                as String?;
                                                                        final isSelected =
                                                                            selected.contains(
                                                                              friendId,
                                                                            );
                                                                        return CheckboxListTile(
                                                                          value:
                                                                              isSelected,
                                                                          onChanged:
                                                                              (v) => setModalState(
                                                                                () =>
                                                                                    v!
                                                                                        ? selected.add(
                                                                                          friendId,
                                                                                        )
                                                                                        : selected.remove(
                                                                                          friendId,
                                                                                        ),
                                                                              ),
                                                                          title: Text(
                                                                            displayName,
                                                                          ),
                                                                          secondary: CircleAvatar(
                                                                            backgroundImage:
                                                                                photo !=
                                                                                        null
                                                                                    ? NetworkImage(
                                                                                      photo,
                                                                                    )
                                                                                    : null,
                                                                            backgroundColor:
                                                                                AppColors.muted,
                                                                          ),
                                                                        );
                                                                      },
                                                                    ),
                                                                  ),
                                                                  Padding(
                                                                    padding:
                                                                        const EdgeInsets.all(
                                                                          12.0,
                                                                        ),
                                                                    child: Row(
                                                                      children: [
                                                                        Expanded(
                                                                          child: ElevatedButton(
                                                                            onPressed:
                                                                                selected.isEmpty
                                                                                    ? null
                                                                                    : () async {
                                                                                      final currentUser =
                                                                                          FirebaseAuth.instance.currentUser;
                                                                                      final senderName =
                                                                                          currentUser?.displayName ??
                                                                                          currentUser?.email ??
                                                                                          'You';
                                                                                      final ext =
                                                                                          fileName.contains(
                                                                                                '.',
                                                                                              )
                                                                                              ? fileName
                                                                                                  .split(
                                                                                                    '.',
                                                                                                  )
                                                                                                  .last
                                                                                                  .toLowerCase()
                                                                                              : '';
                                                                                      final imageExts = [
                                                                                        'jpg',
                                                                                        'jpeg',
                                                                                        'png',
                                                                                        'gif',
                                                                                        'bmp',
                                                                                        'webp',
                                                                                      ];
                                                                                      final type =
                                                                                          imageExts.contains(
                                                                                                ext,
                                                                                              )
                                                                                              ? 'image'
                                                                                              : 'file';

                                                                                      try {
                                                                                        for (final friendId in selected.toList()) {
                                                                                          final ids = [
                                                                                            uid,
                                                                                            friendId,
                                                                                          ]..sort();
                                                                                          final chatId =
                                                                                              '${ids[0]}_${ids[1]}';
                                                                                          final messageData = {
                                                                                            'content':
                                                                                                fileUrl,
                                                                                            'fileName':
                                                                                                fileName,
                                                                                            'senderId':
                                                                                                uid,
                                                                                            'senderName':
                                                                                                senderName,
                                                                                            'timestamp':
                                                                                                FieldValue.serverTimestamp(),
                                                                                            'type':
                                                                                                type,
                                                                                            'status':
                                                                                                'sent',
                                                                                            'noteId':
                                                                                                noteId,
                                                                                          };
                                                                                          await FirebaseFirestore.instance
                                                                                              .collection(
                                                                                                'chats',
                                                                                              )
                                                                                              .doc(
                                                                                                chatId,
                                                                                              )
                                                                                              .collection(
                                                                                                'messages',
                                                                                              )
                                                                                              .add(
                                                                                                messageData,
                                                                                              );
                                                                                          await FirebaseFirestore.instance
                                                                                              .collection(
                                                                                                'chats',
                                                                                              )
                                                                                              .doc(
                                                                                                chatId,
                                                                                              )
                                                                                              .set(
                                                                                                {
                                                                                                  'lastMessage':
                                                                                                      type ==
                                                                                                              'image'
                                                                                                          ? 'Photo'
                                                                                                          : (fileName.isNotEmpty
                                                                                                              ? fileName
                                                                                                              : 'File'),
                                                                                                  'lastMessageTime':
                                                                                                      FieldValue.serverTimestamp(),
                                                                                                  'participants': [
                                                                                                    uid,
                                                                                                    friendId,
                                                                                                  ],
                                                                                                },
                                                                                                SetOptions(
                                                                                                  merge:
                                                                                                      true,
                                                                                                ),
                                                                                              );
                                                                                        }

                                                                                        // Award points for sharing (3 points per share action)
                                                                                        await FirebaseFirestore.instance
                                                                                            .collection(
                                                                                              'users',
                                                                                            )
                                                                                            .doc(
                                                                                              uid,
                                                                                            )
                                                                                            .update(
                                                                                              {
                                                                                                'points': FieldValue.increment(
                                                                                                  3,
                                                                                                ),
                                                                                              },
                                                                                            );

                                                                                        Navigator.pop(
                                                                                          listCtx,
                                                                                        );
                                                                                        ScaffoldMessenger.of(
                                                                                          context,
                                                                                        ).showSnackBar(
                                                                                          SnackBar(
                                                                                            content: Text(
                                                                                              'Shared with ${selected.length} connection(s) - Earned 3 points!',
                                                                                            ),
                                                                                          ),
                                                                                        );
                                                                                      } catch (
                                                                                        e
                                                                                      ) {
                                                                                        ScaffoldMessenger.of(
                                                                                          context,
                                                                                        ).showSnackBar(
                                                                                          SnackBar(
                                                                                            content: Text(
                                                                                              'Failed to share: $e',
                                                                                            ),
                                                                                          ),
                                                                                        );
                                                                                      }
                                                                                    },
                                                                            child: Text(
                                                                              selected.isEmpty
                                                                                  ? 'Send'
                                                                                  : 'Send to ${selected.length}',
                                                                            ),
                                                                          ),
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              8,
                                                                        ),
                                                                        TextButton(
                                                                          onPressed:
                                                                              () => Navigator.pop(
                                                                                listCtx,
                                                                              ),
                                                                          child: const Text(
                                                                            'Cancel',
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      );
                                                    },
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                  );
                                },
                              ),
                              if (visibility == 'public' &&
                                  data['userId'] != currentUserId)
                                OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.flag,
                                    size: 16,
                                    color: Colors.red,
                                  ),
                                  label: Text(
                                    'Report',
                                    style: AppTextStyles.label(
                                      context,
                                    ).copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.red,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final reasonController =
                                        TextEditingController();
                                    final reason = await showDialog<String>(
                                      context: parentContext,
                                      builder:
                                          (ctx) => AlertDialog(
                                            title: const Text('Report Note'),
                                            content: TextField(
                                              controller: reasonController,
                                              decoration: const InputDecoration(
                                                labelText: 'Reason for report',
                                              ),
                                              maxLines: 3,
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed:
                                                    () =>
                                                        Navigator.of(ctx).pop(),
                                                child: const Text('Cancel'),
                                              ),
                                              ElevatedButton(
                                                onPressed:
                                                    () => Navigator.of(ctx).pop(
                                                      reasonController.text
                                                          .trim(),
                                                    ),
                                                child: const Text('Next'),
                                              ),
                                            ],
                                          ),
                                    );
                                    if (reason != null && reason.isNotEmpty) {
                                      final confirm = await showDialog<bool>(
                                        context: parentContext,
                                        builder:
                                            (ctx) => AlertDialog(
                                              title: const Text(
                                                'Confirm Report',
                                              ),
                                              content: SingleChildScrollView(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'You are reporting the following note:',
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      'Title: $title',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    if (description
                                                        .isNotEmpty) ...[
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        'Description: $description',
                                                      ),
                                                    ],
                                                    const SizedBox(height: 12),
                                                    Text(
                                                      'Reason:',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(reason),
                                                  ],
                                                ),
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed:
                                                      () => Navigator.of(
                                                        ctx,
                                                      ).pop(false),
                                                  child: const Text('Cancel'),
                                                ),
                                                ElevatedButton(
                                                  onPressed:
                                                      () => Navigator.of(
                                                        ctx,
                                                      ).pop(true),
                                                  child: const Text(
                                                    'Submit Report',
                                                  ),
                                                ),
                                              ],
                                            ),
                                      );
                                      if (confirm == true) {
                                        await FirebaseFirestore.instance
                                            .collection('reports')
                                            .add({
                                              'noteId': noteId,
                                              'noteTitle': title,
                                              'noteDescription': description,
                                              'reportedBy': currentUserId,
                                              'reason': reason,
                                              'timestamp': Timestamp.now(),
                                            });
                                        showDialog(
                                          context: parentContext,
                                          builder:
                                              (ctx) => AlertDialog(
                                                title: const Text(
                                                  'Report Submitted',
                                                ),
                                                content: const Text(
                                                  'Thank you for your report. The admin will review this content.',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed:
                                                        () =>
                                                            Navigator.of(
                                                              ctx,
                                                            ).pop(),
                                                    child: const Text('OK'),
                                                  ),
                                                ],
                                              ),
                                        );
                                      }
                                    }
                                  },
                                ),
                            ],
                          ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person, size: isSmallScreen ? 14 : 18),
                          const SizedBox(width: 4),
                          Text(
                            displayName,
                            style: AppTextStyles.subtitle(
                              context,
                            ).copyWith(fontSize: isSmallScreen ? 9 : 10),
                          ),
                          const SizedBox(width: 16),
                          Icon(
                            Icons.calendar_today,
                            size: isSmallScreen ? 10 : 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${timestamp.day.toString().padLeft(2, '0')}/${timestamp.month.toString().padLeft(2, '0')}/${timestamp.year}',
                            style: AppTextStyles.subtitle(
                              context,
                            ).copyWith(fontSize: isSmallScreen ? 9 : 10),
                          ),
                          const SizedBox(width: 16),
                          // Removed file size icon and text
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

