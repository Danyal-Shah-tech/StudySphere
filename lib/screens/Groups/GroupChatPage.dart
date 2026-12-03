import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:study_sphere_1/screens/Groups/GroupSettingPage.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/widgets/ChatBubble.dart';

class GroupChatPage extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupChatPage({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? currentUser = FirebaseAuth.instance.currentUser;
  final ScrollController _scrollController = ScrollController();
  bool _isUploading = false;
  final RegExp _urlRegex = RegExp(
    r'(https?:\/\/|www\.)[\w\-]+(\.[\w\-]+)+[^\s]*',
  );

  // Voice recording
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  Duration _recordDuration = Duration.zero;
  Timer? _recordTimer;
  String? _recordedFilePath;
  double _slidePosition = 0.0;
  bool _cancelRecording = false;
  bool _isMicPressed = false; // Track mic button press state

  // Reply functionality
  Map<String, dynamic>? _replyingToMessage;
  final FocusNode _messageFocusNode = FocusNode();

  // Audio player
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentlyPlayingId;
  Duration _currentPosition = Duration.zero;

  // Stream subscriptions
  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;

  @override
  void initState() {
    super.initState();
    _setupAudioPlayer();
    _resetUnreadCount();
  }

  /// Reset unread count for this group when page is opened
  Future<void> _resetUnreadCount() async {
    if (currentUser != null) {
      try {
        await _firestore
            .collection('users')
            .doc(currentUser!.uid)
            .collection('group_unread')
            .doc(widget.groupId)
            .set({'unread': 0}, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error resetting unread count: $e');
      }
    }
  }

  void _setupAudioPlayer() {
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((
      state,
    ) {
      if (mounted) setState(() {});
    });

    _positionSubscription = _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
      }
    });

    _durationSubscription = _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _audioRecorder.dispose();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _recordTimer?.cancel();
    _messageController.dispose();
    _messageFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Start voice recording
  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final tempDir = await getTemporaryDirectory();
        _recordedFilePath =
            '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}.m4a';

        await _audioRecorder.start(
          const RecordConfig(
            encoder: AudioEncoder.aacLc,
            bitRate: 128000,
            sampleRate: 44100,
          ),
          path: _recordedFilePath!,
        );
        setState(() {
          _isRecording = true;
          _isMicPressed = true;
          _recordDuration = Duration.zero;
          _slidePosition = 0.0;
          _cancelRecording = false;
        });

        _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (mounted) {
            setState(() {
              _recordDuration += const Duration(seconds: 1);
            });
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission denied')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Recording failed: $e')));
      setState(() {
        _isMicPressed = false;
      });
    }
  }

  /// Stop voice recording
  Future<void> _stopRecording({bool cancel = false}) async {
    _recordTimer?.cancel();
    final path = await _audioRecorder.stop();
    if (mounted) {
      setState(() {
        _isRecording = false;
        _isMicPressed = false;
        _slidePosition = 0.0;
        _cancelRecording = false;
      });
    }

    if (!cancel && path != null && File(path).existsSync()) {
      _recordedFilePath = path;
      await _showAudioPreviewDialog();
    } else if (cancel && path != null && File(path).existsSync()) {
      await File(path).delete();
      setState(() {
        _recordedFilePath = null;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Recording cancelled')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to stop recording or file not found'),
        ),
      );
    }
  }

  /// Show audio preview dialog (WhatsApp-style)
  Future<void> _showAudioPreviewDialog() async {
    if (_recordedFilePath == null || !File(_recordedFilePath!).existsSync()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Audio file not found')));
      return;
    }

    final previewPlayer = AudioPlayer();
    bool isPlaying = false;
    Duration position = Duration.zero;
    Duration totalDuration = Duration.zero;

    StreamSubscription? previewStateSubscription;
    StreamSubscription? previewPositionSubscription;
    StreamSubscription? previewDurationSubscription;

    try {
      previewStateSubscription = previewPlayer.onPlayerStateChanged.listen((
        state,
      ) {
        if (mounted) {
          setState(() {
            isPlaying = state == PlayerState.playing;
          });
        }
      });

      previewPositionSubscription = previewPlayer.onPositionChanged.listen((
        pos,
      ) {
        if (mounted) {
          setState(() {
            position = pos;
          });
        }
      });

      previewDurationSubscription = previewPlayer.onDurationChanged.listen((
        dur,
      ) {
        if (mounted) {
          setState(() {
            totalDuration = dur;
          });
        }
      });

      await previewPlayer.setSource(DeviceFileSource(_recordedFilePath!));
      final duration = await previewPlayer.getDuration();
      if (duration != null) {
        setState(() {
          totalDuration = duration;
        });
      }

      await showDialog(
        context: context,
        builder:
            (context) => StatefulBuilder(
              builder:
                  (context, setDialogState) => AlertDialog(
                    title: const Text('Preview Voice Message'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                isPlaying ? Icons.pause : Icons.play_arrow,
                                color: const Color(0xFF2FA4A0),
                              ),
                              onPressed: () async {
                                try {
                                  if (isPlaying) {
                                    await previewPlayer.pause();
                                  } else {
                                    await previewPlayer.play(
                                      DeviceFileSource(_recordedFilePath!),
                                    );
                                  }
                                  setDialogState(() {
                                    isPlaying = !isPlaying;
                                  });
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Playback failed: $e'),
                                    ),
                                  );
                                }
                              },
                            ),
                            Expanded(
                              child: Slider(
                                value: position.inSeconds.toDouble(),
                                max:
                                    totalDuration.inSeconds.toDouble() > 0
                                        ? totalDuration.inSeconds.toDouble()
                                        : _recordDuration.inSeconds.toDouble() +
                                            1,
                                activeColor: const Color(0xFF2FA4A0),
                                onChanged: (value) async {
                                  await previewPlayer.seek(
                                    Duration(seconds: value.toInt()),
                                  );
                                  setDialogState(() {});
                                },
                              ),
                            ),
                            Text(
                              '${_formatDuration(position)} / ${_formatDuration(totalDuration.inSeconds > 0 ? totalDuration : _recordDuration)}',
                              style: AppTextStyles.muted(
                                context,
                              ).copyWith(color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () async {
                          await previewPlayer.stop();
                          await previewPlayer.dispose();
                          previewStateSubscription?.cancel();
                          previewPositionSubscription?.cancel();
                          previewDurationSubscription?.cancel();
                          setState(() {
                            _recordedFilePath = null;
                          });
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Cancel',
                          style: AppTextStyles.subtitle(context),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await previewPlayer.stop();
                          await previewPlayer.dispose();
                          previewStateSubscription?.cancel();
                          previewPositionSubscription?.cancel();
                          previewDurationSubscription?.cancel();
                          await _sendVoiceMessage();
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Send',
                          style: AppTextStyles.subtitle(context),
                        ),
                      ),
                    ],
                  ),
            ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading audio: $e')));
      await previewPlayer.dispose();
      previewStateSubscription?.cancel();
      previewPositionSubscription?.cancel();
      previewDurationSubscription?.cancel();
    }
  }

  /// Send voice message
  Future<void> _sendVoiceMessage() async {
    if (_recordedFilePath == null || !File(_recordedFilePath!).existsSync()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Audio file not found')));
      return;
    }

    setState(() => _isUploading = true);

    try {
      final fileName =
          'voice_message_${DateTime.now().millisecondsSinceEpoch}.m4a';
      final ref = FirebaseStorage.instance.ref().child(
        'group_voice_messages/${widget.groupId}/$fileName',
      );

      await ref.putFile(File(_recordedFilePath!));
      final url = await ref.getDownloadURL();

      await _sendMessage(
        fileUrl: url,
        fileName: fileName,
        type: 'voice',
        duration: _recordDuration.inSeconds,
        replyTo: _replyingToMessage != null ? _replyingToMessage!['id'] : null,
      );

      setState(() {
        _replyingToMessage = null;
        _recordedFilePath = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Voice message upload failed: $e')),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  /// Play/Pause voice message
  Future<void> _togglePlayPause(String messageId, String url) async {
    try {
      if (_currentlyPlayingId == messageId) {
        if (_audioPlayer.state == PlayerState.playing) {
          await _audioPlayer.pause();
        } else if (_audioPlayer.state == PlayerState.completed) {
          // If audio finished, completely reset and replay from beginning
          await _audioPlayer.release();
          await Future.delayed(const Duration(milliseconds: 100));
          setState(() {
            _currentPosition = Duration.zero;
          });
          await _audioPlayer.setSource(UrlSource(url));
          await _audioPlayer.play(UrlSource(url));
        } else {
          await _audioPlayer.resume();
        }
      } else {
        await _audioPlayer.stop();
        setState(() {
          _currentlyPlayingId = messageId;
          _currentPosition = Duration.zero;
        });
        await _audioPlayer.setSource(UrlSource(url));
        final duration = await _audioPlayer.getDuration();
        if (duration != null) {
          setState(() {});
        }
        await _audioPlayer.play(UrlSource(url));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Playback failed: $e')));
      setState(() {
        _currentlyPlayingId = null;
      });
    }
  }

  /// Format duration for display
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  /// Fetch member details
  Future<List<Map<String, dynamic>>> _getMemberDetails(
    List<String> memberIds,
  ) async {
    if (memberIds.isEmpty) return [];
    final usersSnap =
        await _firestore
            .collection('users')
            .where(
              FieldPath.documentId,
              whereIn:
                  memberIds.length > 10 ? memberIds.sublist(0, 10) : memberIds,
            )
            .get();

    return usersSnap.docs.map((doc) => {"id": doc.id, ...doc.data()}).toList();
  }

  bool _looksLikeUrl(String text) {
    return _urlRegex.hasMatch(text);
  }

  /// Send message
  Future<void> _sendMessage({
    String? text,
    String? fileUrl,
    String? fileName,
    String type = 'text',
    int? duration,
    String? replyTo,
  }) async {
    if ((text?.trim().isEmpty ?? true) && fileUrl == null) return;

    if (text != null && _looksLikeUrl(text)) type = 'link';

    try {
      final messageData = {
        'content': text ?? fileUrl!,
        'fileName': fileName ?? '',
        'senderId': currentUser!.uid,
        'senderName': currentUser!.displayName ?? "You",
        'timestamp': FieldValue.serverTimestamp(),
        'type': type,
        'status': 'sent',
        if (duration != null) 'duration': duration,
        if (replyTo != null) 'replyTo': replyTo,
      };

      final msgRef = await _firestore
          .collection('groups')
          .doc(widget.groupId)
          .collection('messages')
          .add(messageData);

      await Future.delayed(const Duration(seconds: 1));
      await msgRef.update({'status': 'delivered'});

      _messageController.clear();
      setState(() {
        _replyingToMessage = null;
      });

      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error sending message: $e')));
    }
  }

  /// Pick and upload file
  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null) return;

    final file = File(result.files.single.path!);
    final fileName = result.files.single.name;

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.insert_drive_file,
                size: 48,
                color: Color(0xFF2FA4A0),
              ),
              const SizedBox(height: 10),
              Text(
                fileName,
                style: AppTextStyles.heading(
                  context,
                ).copyWith(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    child: Text(
                      "Cancel",
                      style: AppTextStyles.subtitle(context),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                    child: const Text("Send"),
                    onPressed: () async {
                      Navigator.pop(context);
                      setState(() => _isUploading = true);

                      try {
                        final ref = FirebaseStorage.instance.ref().child(
                          'group_files/${widget.groupId}/$fileName',
                        );

                        await ref.putFile(file);
                        final url = await ref.getDownloadURL();
                        final ext = fileName.split('.').last.toLowerCase();
                        final imageExts = [
                          'jpg',
                          'jpeg',
                          'png',
                          'gif',
                          'bmp',
                          'webp',
                        ];
                        final fileType =
                            imageExts.contains(ext) ? 'image' : 'file';

                        await _sendMessage(
                          fileUrl: url,
                          fileName: fileType == 'image' ? '' : fileName,
                          type: fileType,
                          replyTo:
                              _replyingToMessage != null
                                  ? _replyingToMessage!['id']
                                  : null,
                        );

                        setState(() {
                          _replyingToMessage = null;
                        });
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("File upload failed: $e")),
                        );
                      } finally {
                        setState(() => _isUploading = false);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _downloadFile(String url, String fileName) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File("${dir.path}/$fileName");
      final dio = Dio();
      await dio.download(url, file.path);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Downloaded to ${file.path}")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Download failed: $e")));
    }
  }

  Future<void> _openUrl(String url) async {
    final parsedUrl = url.startsWith('http') ? url : 'https://$url';
    final uri = Uri.tryParse(parsedUrl);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Could not launch $url")));
    }
  }

  IconData _getFileIcon(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
        return Icons.image;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return Icons.grid_on;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow;
      case 'mp4':
      case 'mov':
      case 'mkv':
      case 'avi':
        return Icons.movie;
      case 'mp3':
      case 'wav':
      case 'aac':
      case 'm4a':
        return Icons.audiotrack;
      case 'zip':
      case 'rar':
      case '7z':
        return Icons.archive;
      default:
        return Icons.insert_drive_file;
    }
  }

  Color _getFileColor(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Colors.red;
      case 'doc':
      case 'docx':
        return Colors.blue;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
        return Colors.purple;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return Colors.green;
      case 'ppt':
      case 'pptx':
        return Colors.deepOrange;
      case 'mp4':
      case 'mov':
      case 'mkv':
      case 'avi':
        return Colors.indigo;
      case 'mp3':
      case 'wav':
      case 'aac':
      case 'm4a':
        return Colors.teal;
      case 'zip':
      case 'rar':
      case '7z':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }

  String _formatTimestamp(DateTime? time) {
    if (time == null) return '';
    final now = DateTime.now();
    if (time.day == now.day &&
        time.month == now.month &&
        time.year == now.year) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
    return '${time.day}/${time.month}/${time.year}';
  }

  Future<void> _deleteMessage(String messageId) async {
    try {
      await _firestore
          .collection('groups')
          .doc(widget.groupId)
          .collection('messages')
          .doc(messageId)
          .delete();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete message: $e')));
    }
  }

  void _showMessageOptions(Map<String, dynamic> messageData, String messageId) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.reply),
                title: Text('Reply', style: AppTextStyles.subtitle(context)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _replyingToMessage = {...messageData, 'id': messageId};
                  });
                  _messageFocusNode.requestFocus();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text(
                  'Delete',
                  style: AppTextStyles.subtitle(
                    context,
                  ).copyWith(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessage(messageId);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// Build reply preview for message bubble
  Widget _buildReplyPreview(String? replyToId) {
    if (replyToId == null) return const SizedBox.shrink();
    return FutureBuilder<DocumentSnapshot>(
      future:
          _firestore
              .collection('groups')
              .doc(widget.groupId)
              .collection('messages')
              .doc(replyToId)
              .get(),
      builder: (context, snap) {
        if (!snap.hasData || !snap.data!.exists) return const SizedBox.shrink();
        final replyData = snap.data!.data() as Map<String, dynamic>;
        final replyType = replyData['type'] ?? 'text';
        String previewText = '';

        if (replyType == 'text' || replyType == 'link') {
          previewText = replyData['content'] ?? '';
        } else if (replyType == 'image') {
          previewText = 'Photo';
        } else if (replyType == 'voice') {
          previewText = 'Voice message';
        } else {
          previewText = 'File';
        }

        return Container(
          padding: const EdgeInsets.all(8),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                replyData['senderName'] ?? 'Unknown',
                style: AppTextStyles.label(context).copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                previewText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.muted(
                  context,
                ).copyWith(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReplyUI() {
    if (_replyingToMessage == null) return const SizedBox.shrink();

    final replyContent = _replyingToMessage!['content'] ?? '';
    final replySender = _replyingToMessage!['senderName'] ?? 'Unknown';
    final replyType = _replyingToMessage!['type'] ?? 'text';

    String previewText = '';
    if (replyType == 'text' || replyType == 'link') {
      previewText = replyContent;
    } else if (replyType == 'image') {
      previewText = 'Photo';
    } else if (replyType == 'voice') {
      previewText = 'Voice message';
    } else {
      previewText = 'File';
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
      ),
      child: Row(
        children: [
          Container(width: 4, height: 40, color: const Color(0xFF2FA4A0)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to $replySender',
                  style: AppTextStyles.label(
                    context,
                  ).copyWith(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  previewText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.subtitle(context).copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              setState(() {
                _replyingToMessage = null;
              });
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    final padding = screenWidth * 0.03;
    var fontScale = mediaQuery.textScaler.scale(1.0);

    final theme = Theme.of(context);
    final bg = theme.scaffoldBackgroundColor;
    final textColor = theme.textTheme.bodyLarge?.color ?? Colors.black;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: textColor,
        elevation: 1,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 26 * fontScale),
          onPressed: () => Navigator.pop(context),
        ),
        title: StreamBuilder<DocumentSnapshot>(
          stream:
              _firestore.collection('groups').doc(widget.groupId).snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Text(
                widget.groupName,
                style: AppTextStyles.heading(
                  context,
                ).copyWith(fontSize: 18 * fontScale),
                overflow: TextOverflow.ellipsis,
              );
            }

            final data = snapshot.data!.data() as Map<String, dynamic>;
            final members = (data['members'] as List?)?.cast<String>() ?? [];
            final groupImageUrl = data['profileImage'];

            return Row(
              children: [
                if (groupImageUrl != null)
                  CircleAvatar(
                    backgroundImage: NetworkImage(groupImageUrl),
                    radius: screenWidth * 0.05,
                  ),
                SizedBox(width: padding),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'] ?? widget.groupName,
                        style: AppTextStyles.heading(context).copyWith(
                          fontSize: 16 * fontScale,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: _getMemberDetails(members),
                        builder: (context, memberSnap) {
                          if (!memberSnap.hasData) {
                            return const SizedBox.shrink();
                          }
                          final memberDetails = memberSnap.data!;
                          final memberNames = memberDetails
                              .take(3)
                              .map((m) => m['displayName'] ?? 'Member')
                              .join(', ');
                          final moreCount =
                              members.length > 3
                                  ? ' +${members.length - 3}'
                                  : '';
                          return Text(
                            "$memberNames$moreCount",
                            style: AppTextStyles.muted(context).copyWith(
                              fontSize: 12 * fontScale,
                              color: Colors.grey,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'settings') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => GroupSettingPage(
                          groupId: widget.groupId,
                          groupName: widget.groupName,
                          groupDesc: '',
                          groupImage: '',
                          currentUserId: currentUser?.uid ?? '',
                          fontScaleFactor: fontScale,
                          onFontScaleChanged: (double newFontScale) {
                            setState(() {
                              fontScale = newFontScale;
                            });
                          },
                        ),
                  ),
                );
              } else if (value == 'leave') {
                final uid = currentUser?.uid;
                if (uid != null) {
                  final groupRef = _firestore
                      .collection('groups')
                      .doc(widget.groupId);
                  await groupRef.update({
                    'members': FieldValue.arrayRemove([uid]),
                  });
                  // Optionally, show a confirmation and pop the page
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('You have left the group.')),
                    );
                    Navigator.pop(context);
                  }
                }
              }
            },
            itemBuilder:
                (context) => [
                  PopupMenuItem(
                    value: 'settings',
                    child: Text(
                      "Group settings",
                      style: AppTextStyles.subtitle(
                        context,
                      ).copyWith(fontSize: 14 * fontScale),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'leave',
                    child: Text(
                      "Leave group",
                      style: AppTextStyles.subtitle(
                        context,
                      ).copyWith(fontSize: 14 * fontScale, color: Colors.red),
                    ),
                  ),
                ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  _firestore
                      .collection('groups')
                      .doc(widget.groupId)
                      .collection('messages')
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data!.docs;

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: EdgeInsets.symmetric(
                    horizontal: padding,
                    vertical: padding * 0.5,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final data = msg.data() as Map<String, dynamic>;
                    final isMe = data['senderId'] == currentUser!.uid;
                    final type = data['type'] ?? 'text';
                    final fileName = data['fileName'] ?? '';
                    final content = data['content'] ?? '';
                    final time = (data['timestamp'] as Timestamp?)?.toDate();
                    final timeStr = _formatTimestamp(time);
                    final status = data['status'] ?? 'sent';
                    final senderName = data['senderName'] ?? 'Unknown';
                    final ext =
                        fileName.isNotEmpty
                            ? fileName.split('.').last.toLowerCase()
                            : '';
                    final duration =
                        data['duration'] != null
                            ? Duration(seconds: data['duration'])
                            : Duration.zero;
                    final replyTo = data['replyTo'];

                    bool showName = false;
                    if (!isMe) {
                      showName =
                          index == messages.length - 1 ||
                          (messages[index + 1].data()
                                  as Map<String, dynamic>)['senderId'] !=
                              data['senderId'];
                    }

                    Widget messageContent;
                    if (type == 'text') {
                      messageContent = Text(
                        content,
                        style: AppTextStyles.subtitle(context).copyWith(
                          color:
                              isMe
                                  ? theme.colorScheme.onPrimary
                                  : theme.textTheme.bodyLarge?.color,
                          fontSize: 14 * fontScale,
                        ),
                      );
                    } else if (type == 'link') {
                      messageContent = GestureDetector(
                        onTap: () => _openUrl(content),
                        child: Text(
                          content,
                          style: AppTextStyles.link(context).copyWith(
                            color:
                                isMe
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.secondary,
                            fontSize: 14 * fontScale,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      );
                    } else if (type == 'image') {
                      messageContent = GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder:
                                (ctx) => Dialog(
                                  child: InteractiveViewer(
                                    child: Image.network(
                                      content,
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (
                                            context,
                                            error,
                                            stackTrace,
                                          ) => Padding(
                                            padding: const EdgeInsets.all(24.0),
                                            child: Icon(
                                              Icons.broken_image,
                                              size: 48,
                                              color: theme.colorScheme.error,
                                            ),
                                          ),
                                    ),
                                  ),
                                ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            content,
                            fit: BoxFit.cover,
                            width: screenWidth * 0.55,
                            height: screenWidth * 0.55,
                            errorBuilder:
                                (context, error, stackTrace) => Icon(
                                  Icons.broken_image,
                                  size: 50,
                                  color: theme.colorScheme.error,
                                ),
                          ),
                        ),
                      );
                    } else if (type == 'voice') {
                      final isPlaying = _currentlyPlayingId == msg.id;
                      final isCurrentlyPlaying =
                          isPlaying &&
                          _audioPlayer.state == PlayerState.playing;

                      messageContent = Container(
                        constraints: BoxConstraints(
                          minWidth: screenWidth * 0.45,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                isCurrentlyPlaying
                                    ? Icons.pause
                                    : Icons.play_arrow,
                                color:
                                    isMe
                                        ? theme.colorScheme.onPrimary
                                        : theme.colorScheme.primary,
                                size: 24 * fontScale,
                              ),
                              onPressed:
                                  () => _togglePlayPause(msg.id, content),
                            ),
                            Expanded(
                              child: Slider(
                                value:
                                    isPlaying
                                        ? _currentPosition.inSeconds
                                            .toDouble()
                                            .clamp(
                                              0.0,
                                              duration.inSeconds.toDouble(),
                                            )
                                        : 0,
                                max:
                                    duration.inSeconds.toDouble() > 0
                                        ? duration.inSeconds.toDouble()
                                        : 1.0,
                                activeColor:
                                    isMe
                                        ? theme.colorScheme.onPrimary
                                            .withOpacity(0.7)
                                        : theme.colorScheme.primary,
                                inactiveColor:
                                    isMe
                                        ? theme.colorScheme.onPrimary
                                            .withOpacity(0.3)
                                        : theme.cardColor,
                                onChanged: (value) async {
                                  if (isPlaying) {
                                    await _audioPlayer.seek(
                                      Duration(seconds: value.toInt()),
                                    );
                                    setState(() {});
                                  }
                                },
                              ),
                            ),
                            Text(
                              isPlaying
                                  ? '${_formatDuration(_currentPosition)} / ${_formatDuration(duration)}'
                                  : _formatDuration(duration),
                              style: AppTextStyles.subtitle(context).copyWith(
                                fontSize: 12 * fontScale,
                                color:
                                    isMe
                                        ? theme.colorScheme.onPrimary
                                            .withOpacity(0.7)
                                        : theme.textTheme.bodyLarge?.color
                                            ?.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      );
                    } else {
                      messageContent = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => _openUrl(content),
                            child: Row(
                              children: [
                                Container(
                                  width: screenWidth * 0.08,
                                  height: screenWidth * 0.08,
                                  decoration: BoxDecoration(
                                    color: _getFileColor(ext),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    _getFileIcon(ext),
                                    color: Colors.white,
                                    size: 24 * fontScale,
                                  ),
                                ),
                                SizedBox(width: padding),
                                Expanded(
                                  child: Text(
                                    fileName,
                                    style: AppTextStyles.link(context).copyWith(
                                      fontSize: 14 * fontScale,
                                      color:
                                          isMe
                                              ? theme.colorScheme.onPrimary
                                              : theme.colorScheme.primary,
                                      decoration: TextDecoration.underline,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _downloadFile(content, fileName),
                            icon: Icon(
                              Icons.download,
                              size: 20 * fontScale,
                              color: theme.iconTheme.color,
                            ),
                            label: Text(
                              "Download",
                              style: AppTextStyles.subtitle(context).copyWith(
                                fontSize: 12 * fontScale,
                                color: theme.textTheme.bodyLarge?.color,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: padding * 0.5),
                      child: Column(
                        crossAxisAlignment:
                            isMe
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                        children: [
                          if (showName && !isMe)
                            Padding(
                              padding: EdgeInsets.only(bottom: padding * 0.5),
                              child: Text(
                                senderName,
                                style: AppTextStyles.label(context).copyWith(
                                  fontSize: 12 * fontScale,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      theme.textTheme.bodySmall?.color ??
                                      Colors.grey,
                                ),
                              ),
                            ),
                          GestureDetector(
                            onLongPress:
                                () => _showMessageOptions(data, msg.id),
                            onHorizontalDragEnd: (details) {
                              if (details.primaryVelocity! > 0) {
                                setState(() {
                                  _replyingToMessage = {...data, 'id': msg.id};
                                });
                                _messageFocusNode.requestFocus();
                              }
                            },
                            child: ChatBubble(
                              isMe: isMe,
                              maxWidth: screenWidth * 0.75,
                              padding: EdgeInsets.symmetric(
                                horizontal: padding * 0.9,
                                vertical: padding * 0.6,
                              ),
                              replyPreview:
                                  replyTo != null
                                      ? _buildReplyPreview(replyTo)
                                      : null,
                              child: messageContent,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.only(top: padding * 0.5),
                            child: Row(
                              mainAxisAlignment:
                                  isMe
                                      ? MainAxisAlignment.end
                                      : MainAxisAlignment.start,
                              children: [
                                Text(
                                  timeStr,
                                  style: AppTextStyles.subtitle(
                                    context,
                                  ).copyWith(
                                    fontSize: 10 * fontScale,
                                    color:
                                        theme.textTheme.bodySmall?.color
                                            ?.withOpacity(0.6) ??
                                        textColor.withOpacity(0.6),
                                  ),
                                ),
                                if (isMe) ...[
                                  SizedBox(width: padding * 0.5),
                                  Icon(
                                    status == 'sent'
                                        ? Icons.check
                                        : status == 'delivered'
                                        ? Icons.done_all
                                        : Icons.done_all,
                                    color:
                                        status == 'seen'
                                            ? theme.colorScheme.secondary
                                            : theme.textTheme.bodySmall?.color
                                                    ?.withOpacity(0.6) ??
                                                textColor.withOpacity(0.6),
                                    size: 16 * fontScale,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_isUploading)
            Padding(
              padding: EdgeInsets.all(padding),
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            ),
          _buildReplyUI(),
          Container(
            padding: EdgeInsets.all(padding),
            decoration: BoxDecoration(
              color:
                  theme.inputDecorationTheme.fillColor ??
                  theme.scaffoldBackgroundColor,
              border: Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.attach_file,
                      color: theme.colorScheme.primary,
                      size: 24 * fontScale,
                    ),
                    onPressed: _isRecording ? null : _pickFile,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  Expanded(
                    child:
                        _isRecording
                            ? Container(
                              height: screenHeight * 0.06,
                              decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  AnimatedPositioned(
                                    duration: const Duration(milliseconds: 100),
                                    left: _slidePosition,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.mic,
                                          color: theme.colorScheme.error,
                                          size: 24 * fontScale,
                                        ),
                                        SizedBox(width: padding),
                                        Text(
                                          _formatDuration(_recordDuration),
                                          style: AppTextStyles.subtitle(
                                            context,
                                          ).copyWith(
                                            color:
                                                theme
                                                    .textTheme
                                                    .bodyLarge
                                                    ?.color ??
                                                Colors.black,
                                            fontSize: 14 * fontScale,
                                          ),
                                        ),
                                        SizedBox(width: padding),
                                        Icon(
                                          Icons.arrow_back,
                                          color: theme.iconTheme.color
                                              ?.withOpacity(0.6),
                                          size: 20 * fontScale,
                                        ),
                                        SizedBox(width: padding * 0.5),
                                        Text(
                                          'Slide to cancel',
                                          style: AppTextStyles.subtitle(
                                            context,
                                          ).copyWith(
                                            color:
                                                theme
                                                    .textTheme
                                                    .bodySmall
                                                    ?.color ??
                                                Colors.grey[600],
                                            fontSize: 14 * fontScale,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : TextField(
                              controller: _messageController,
                              focusNode: _messageFocusNode,
                              maxLines: 4,
                              minLines: 1,
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              decoration: InputDecoration(
                                hintText: 'Type a message...',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: padding,
                                  vertical: padding * 0.75,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                    color: theme.colorScheme.primary,
                                    width: 2,
                                  ),
                                ),
                                filled: true,
                                fillColor:
                                    theme.inputDecorationTheme.fillColor ??
                                    Colors.grey[100],
                              ),
                              style: AppTextStyles.input(context).copyWith(
                                fontSize: 14 * fontScale,
                                color: theme.textTheme.bodyLarge?.color,
                              ),
                              onChanged: (value) {
                                setState(() {});
                              },
                            ),
                  ),
                  SizedBox(width: padding),
                  _isRecording
                      ? GestureDetector(
                        onPanStart: (_) {
                          if (!_isRecording) _startRecording();
                        },
                        onPanUpdate: (details) {
                          setState(() {
                            _slidePosition = (_slidePosition + details.delta.dx)
                                .clamp(-screenWidth * 0.3, 0.0);
                            _cancelRecording =
                                _slidePosition <= -screenWidth * 0.2;
                          });
                        },
                        onPanEnd: (details) {
                          if (_cancelRecording) {
                            _stopRecording(cancel: true);
                          } else {
                            _stopRecording();
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 100),
                          padding: EdgeInsets.all(padding * 0.5),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          transform:
                              Matrix4.identity()
                                ..scale(_isMicPressed ? 1.1 : 1.0),
                          child: Icon(
                            Icons.mic,
                            color: theme.colorScheme.onPrimary,
                            size: 24 * fontScale,
                          ),
                        ),
                      )
                      : _messageController.text.trim().isEmpty
                      ? GestureDetector(
                        onLongPressStart: (_) {
                          setState(() {
                            _isMicPressed = true;
                          });
                          _startRecording();
                        },
                        onLongPressEnd: (_) {
                          setState(() {
                            _isMicPressed = false;
                          });
                          _stopRecording();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 100),
                          padding: EdgeInsets.all(padding * 0.5),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          transform:
                              Matrix4.identity()
                                ..scale(_isMicPressed ? 1.1 : 1.0),
                          child: Icon(
                            Icons.mic_none,
                            color: theme.colorScheme.onPrimary,
                            size: 24 * fontScale,
                          ),
                        ),
                      )
                      : CircleAvatar(
                        radius: screenWidth * 0.045,
                        backgroundColor: theme.colorScheme.primary,
                        child: IconButton(
                          icon: Icon(
                            Icons.send,
                            color: theme.colorScheme.onPrimary,
                            size: 20 * fontScale,
                          ),
                          onPressed:
                              () => _sendMessage(
                                text: _messageController.text,
                                replyTo:
                                    _replyingToMessage != null
                                        ? _replyingToMessage!['id']
                                        : null,
                              ),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

