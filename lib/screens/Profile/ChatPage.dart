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
import 'package:camera/camera.dart';
import 'package:study_sphere_1/screens/Notes/widgets/PdfViewerScreen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:study_sphere_1/widgets/ChatBubble.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'widgets/UserMediaSection.dart';
import 'package:video_player/video_player.dart';
import 'package:photo_view/photo_view.dart';
import 'package:open_file/open_file.dart';

class ChatPage extends StatefulWidget {
  final String userId;
  final String friendId;
  final String friendName;
  final String? friendPhotoUrl;

  const ChatPage({
    super.key,
    required this.userId,
    required this.friendId,
    required this.friendName,
    this.friendPhotoUrl,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final TextEditingController _messageController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? currentUser = FirebaseAuth.instance.currentUser;
  final ScrollController _scrollController = ScrollController();
  bool _isUploading = false;
  final RegExp _urlRegex = RegExp(
    r'(https?:\/\/|www\.)[\w\-]+(\.[\w\-]+)+[^\s]*',
  );

  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  bool _isLocked = false;
  Duration _recordDuration = Duration.zero;
  Timer? _recordTimer;
  String? _recordedFilePath;
  bool _showAudioPreview = false;
  bool _showCancelButton = false;
  double _dragDistance = 0.0;
  bool _cancelRecording = false;

  final AudioPlayer _previewPlayer = AudioPlayer();
  bool _isPreviewPlaying = false;
  Duration _previewPosition = Duration.zero;
  Duration _previewDuration = Duration.zero;

  Map<String, dynamic>? _replyingToMessage;
  final FocusNode _messageFocusNode = FocusNode();
  VoidCallback? _messageListener;

  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentlyPlayingId;

  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  StreamSubscription? _previewStateSubscription;
  StreamSubscription? _previewPositionSubscription;
  StreamSubscription? _previewDurationSubscription;

  bool _canMessage = true;

  late AnimationController _amplitudeController;
  late Animation<double> _amplitudeAnimation;

  CameraController? _cameraController;
  bool _isRecordingVideo = false;
  Duration _videoDuration = Duration.zero;
  Timer? _videoTimer;
  List<CameraDescription> _cameras = [];
  int _currentCameraIndex = 0;
  FlashMode _currentFlashMode = FlashMode.off;
  bool _isCameraInitialized = false;
  double _recordButtonSize = 70.0;

  VideoPlayerController? _videoPlayerController;

  bool _isSelecting = false;
  final Map<String, bool> _selectedMessages = {};
  int _selectedCount = 0;

  String? _previewMediaUrl;
  String? _previewMediaType;
  bool _showMediaPreview = false;

  String get _chatId {
    final ids = [widget.userId, widget.friendId]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupAudioPlayer();
    _setupPreviewPlayer();
    _checkFriendshipStatus();
    _setupFriendshipListener();
    _initializeCamera();

    // Keep the send/mic button state in sync with programmatic changes
    _messageListener = () {
      if (mounted) setState(() {});
    };
    _messageController.addListener(_messageListener!);

    _amplitudeController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _amplitudeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _amplitudeController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeSpecificCamera(_currentCameraIndex);
    }
  }

  void _setupAudioPlayer() {
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((
      state,
    ) {
      if (mounted) setState(() {});
    });
    _positionSubscription = _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) setState(() {});
    });
    _durationSubscription = _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) setState(() {});
    });
  }

  void _setupPreviewPlayer() {
    _previewStateSubscription = _previewPlayer.onPlayerStateChanged.listen((
      state,
    ) {
      if (mounted) {
        setState(() => _isPreviewPlaying = state == PlayerState.playing);
      }
    });
    _previewPositionSubscription = _previewPlayer.onPositionChanged.listen((
      position,
    ) {
      if (mounted) setState(() => _previewPosition = position);
    });
    _previewDurationSubscription = _previewPlayer.onDurationChanged.listen((
      duration,
    ) {
      if (mounted) setState(() => _previewDuration = duration);
    });
  }

  void _setupFriendshipListener() {
    _firestore.collection('users').doc(currentUser!.uid).snapshots().listen((
      snapshot,
    ) {
      if (snapshot.exists) {
        final userData = snapshot.data() as Map<String, dynamic>;
        final following = List<String>.from(userData['following'] ?? []);
        final canMessageNow = following.contains(widget.friendId);
        if (mounted && _canMessage != canMessageNow) {
          setState(() => _canMessage = canMessageNow);
          if (!canMessageNow) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('You have unfollowed. Messaging is disabled.'),
              ),
            );
          }
        }
      }
    });
  }

  Future<void> _checkFriendshipStatus() async {
    try {
      final currentUserDoc =
          await _firestore.collection('users').doc(currentUser!.uid).get();
      final friendDoc =
          await _firestore.collection('users').doc(widget.friendId).get();
      if (currentUserDoc.exists && friendDoc.exists) {
        final currentUserData = currentUserDoc.data() as Map<String, dynamic>;
        final friendData = friendDoc.data() as Map<String, dynamic>;
        final currentUserFollowing = List<String>.from(
          currentUserData['following'] ?? [],
        );
        final friendFollowing = List<String>.from(
          friendData['following'] ?? [],
        );
        final isMutual =
            currentUserFollowing.contains(widget.friendId) &&
            friendFollowing.contains(currentUser!.uid);
        if (mounted) setState(() => _canMessage = isMutual);
      }
    } catch (e) {
      debugPrint('Error checking friendship status: $e');
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        debugPrint('No cameras available');
        return;
      }
      _currentCameraIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );
      if (_currentCameraIndex == -1) _currentCameraIndex = 0;
      await _initializeSpecificCamera(_currentCameraIndex);
    } catch (e) {
      debugPrint('Camera initialization failed: $e');
    }
  }

  Future<void> _initializeSpecificCamera(int cameraIndex) async {
    if (_cameras.isEmpty) return;
    if (_cameraController != null) await _cameraController!.dispose();
    _cameraController = CameraController(
      _cameras[cameraIndex],
      ResolutionPreset.high,
      enableAudio: true,
    );
    try {
      await _cameraController!.initialize();
      await _cameraController!.setFlashMode(_currentFlashMode);
      if (mounted) setState(() => _isCameraInitialized = true);
    } catch (e) {
      debugPrint('Camera controller initialization failed: $e');
      if (mounted) setState(() => _isCameraInitialized = false);
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    final newCameraIndex = (_currentCameraIndex + 1) % _cameras.length;
    setState(() => _isCameraInitialized = false);
    await _initializeSpecificCamera(newCameraIndex);
    if (mounted) setState(() => _currentCameraIndex = newCameraIndex);
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    FlashMode newFlashMode =
        _currentFlashMode == FlashMode.off
            ? FlashMode.auto
            : _currentFlashMode == FlashMode.auto
            ? FlashMode.always
            : FlashMode.off;
    try {
      await _cameraController!.setFlashMode(newFlashMode);
      setState(() => _currentFlashMode = newFlashMode);
    } catch (e) {
      debugPrint('Failed to toggle flash: $e');
    }
  }

  void _toggleMessageSelection(String messageId) {
    setState(() {
      _selectedMessages[messageId] = !_selectedMessages.containsKey(messageId);
      _selectedCount = _selectedMessages.length;
      _isSelecting = _selectedCount > 0;
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedMessages.clear();
      _selectedCount = 0;
      _isSelecting = false;
    });
  }

  Future<void> _deleteSelectedMessages() async {
    if (_selectedMessages.isEmpty) return;
    try {
      final batch = _firestore.batch();
      for (final messageId in _selectedMessages.keys) {
        batch.delete(
          _firestore
              .collection('chats')
              .doc(_chatId)
              .collection('messages')
              .doc(messageId),
        );
      }
      await batch.commit();
      _clearSelection();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted $_selectedCount messages')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete messages: $e')));
    }
  }

  void _replyToSelectedMessage() {
    if (_selectedMessages.length == 1) {
      final messageId = _selectedMessages.keys.first;
      _firestore
          .collection('chats')
          .doc(_chatId)
          .collection('messages')
          .doc(messageId)
          .get()
          .then((doc) {
            if (doc.exists) {
              setState(
                () => _replyingToMessage = {...doc.data()!, 'id': messageId},
              );
              _messageFocusNode.requestFocus();
            }
          });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioRecorder.dispose();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    _previewPlayer.stop();
    _previewPlayer.dispose();
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _previewStateSubscription?.cancel();
    _previewPositionSubscription?.cancel();
    _previewDurationSubscription?.cancel();
    _recordTimer?.cancel();
    _videoTimer?.cancel();
    _cameraController?.dispose();
    _videoPlayerController?.dispose();
    _amplitudeController.dispose();
    if (_messageListener != null) {
      _messageController.removeListener(_messageListener!);
    }
    _messageController.dispose();
    _messageFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (!_canMessage) return;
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
        _isLocked = false;
        _showAudioPreview = false;
        _showCancelButton = false;
        _cancelRecording = false;
        _recordDuration = Duration.zero;
        _dragDistance = 0.0;
      });
      _amplitudeController.repeat(reverse: true);
      _recordTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
        if (mounted) {
          setState(() => _recordDuration += const Duration(milliseconds: 100));
        }
      });
    }
  }

  Future<void> _stopRecording({bool cancel = false}) async {
    _recordTimer?.cancel();
    _amplitudeController.stop();
    final path = await _audioRecorder.stop();
    if (mounted) {
      setState(() {
        _isRecording = false;
        _isLocked = false;
        _dragDistance = 0.0;
        _cancelRecording = false;
      });
    }
    if (!cancel && path != null && File(path).existsSync()) {
      _recordedFilePath = path;
      await _previewPlayer.setSource(DeviceFileSource(_recordedFilePath!));
      final duration = await _previewPlayer.getDuration();
      if (duration != null) {
        setState(() {
          _previewDuration = duration;
          _showAudioPreview = true;
          _showCancelButton = true;
        });
      }
    } else if (cancel && path != null && File(path).existsSync()) {
      await File(path).delete();
      setState(() {
        _recordedFilePath = null;
        _showAudioPreview = false;
        _showCancelButton = false;
        _recordDuration = Duration.zero;
      });
    }
  }

  void _lockRecording() {
    setState(() {
      _isLocked = true;
      _showCancelButton = false;
      _dragDistance = 0.0;
    });
  }

  Future<void> _togglePreviewPlayPause() async {
    if (_isPreviewPlaying) {
      await _previewPlayer.pause();
    } else {
      await _previewPlayer.play(DeviceFileSource(_recordedFilePath!));
    }
  }

  Future<void> _sendVoiceMessage() async {
    if (!_canMessage ||
        _recordedFilePath == null ||
        !File(_recordedFilePath!).existsSync()) {
      return;
    }
    setState(() => _isUploading = true);
    try {
      await _previewPlayer.stop();
      final fileName =
          'voice_message_${DateTime.now().millisecondsSinceEpoch}.m4a';
      final ref = FirebaseStorage.instance.ref().child(
        'chat_voice_messages/$_chatId/$fileName',
      );
      await ref.putFile(File(_recordedFilePath!));
      final url = await ref.getDownloadURL();
      await _sendMessage(
        fileUrl: url,
        fileName: fileName,
        type: 'voice',
        duration: _recordDuration.inSeconds,
        replyTo: _replyingToMessage?['id'],
      );
      setState(() {
        _replyingToMessage = null;
        _recordedFilePath = null;
        _showAudioPreview = false;
        _showCancelButton = false;
        _recordDuration = Duration.zero;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Voice message upload failed: $e')),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  void _deleteRecording() {
    if (_recordedFilePath != null && File(_recordedFilePath!).existsSync()) {
      File(_recordedFilePath!).delete();
    }
    _previewPlayer.stop();
    setState(() {
      _recordedFilePath = null;
      _showAudioPreview = false;
      _showCancelButton = false;
      _recordDuration = Duration.zero;
    });
  }

  Future<void> _togglePlayPause(String messageId, String url) async {
    try {
      if (_currentlyPlayingId == messageId) {
        if (_audioPlayer.state == PlayerState.playing) {
          await _audioPlayer.pause();
        } else if (_audioPlayer.state == PlayerState.completed) {
          // If audio finished, completely reset and replay from beginning
          await _audioPlayer.release();
          await Future.delayed(const Duration(milliseconds: 100));
          setState(() {});
          await _audioPlayer.setSource(UrlSource(url));
          await _audioPlayer.play(UrlSource(url));
        } else {
          await _audioPlayer.resume();
        }
      } else {
        await _audioPlayer.stop();
        setState(() {
          _currentlyPlayingId = messageId;
        });
        await _audioPlayer.setSource(UrlSource(url));
        final duration = await _audioPlayer.getDuration();
        if (duration != null) setState(() {});
        await _audioPlayer.play(UrlSource(url));
      }
    } catch (e) {
      debugPrint('Playback error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Playback failed: $e')));
      setState(() {
        _currentlyPlayingId = null;
      });
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  bool _looksLikeUrl(String text) => _urlRegex.hasMatch(text);

  Future<void> _takePicture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      debugPrint('Camera not initialized');
      return;
    }
    try {
      setState(() => _recordButtonSize = 60.0);
      await Future.delayed(const Duration(milliseconds: 100));
      final XFile picture = await _cameraController!.takePicture();
      setState(() => _recordButtonSize = 70.0);
      if (File(picture.path).existsSync()) {
        setState(() {
          _previewMediaUrl = picture.path;
          _previewMediaType = 'image';
          _showMediaPreview = true;
        });
      } else {
        debugPrint('Captured image does not exist: ${picture.path}');
      }
    } catch (e) {
      debugPrint('Failed to take picture: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to take picture: $e')));
    }
  }

  Future<void> _startVideoRecording() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      await _cameraController!.startVideoRecording();
      setState(() {
        _isRecordingVideo = true;
        _videoDuration = Duration.zero;
        _recordButtonSize = 90.0;
      });
      _videoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) {
          setState(() => _videoDuration += const Duration(seconds: 1));
        }
      });
    } catch (e) {
      debugPrint('Failed to start recording: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to start recording: $e')));
    }
  }

  Future<void> _stopVideoRecording() async {
    if (_cameraController == null ||
        !_cameraController!.value.isRecordingVideo) {
      return;
    }
    try {
      final XFile videoFile = await _cameraController!.stopVideoRecording();
      _videoTimer?.cancel();
      setState(() {
        _isRecordingVideo = false;
        _recordButtonSize = 70.0;
      });
      if (File(videoFile.path).existsSync()) {
        setState(() {
          _previewMediaUrl = videoFile.path;
          _previewMediaType = 'video';
          _showMediaPreview = true;
        });
      } else {
        debugPrint('Captured video does not exist: ${videoFile.path}');
      }
    } catch (e) {
      debugPrint('Failed to stop recording: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to stop recording: $e')));
    }
  }

  // Removed duplicate _showMediaPreview definition

  Future<void> _sendMedia() async {
    if (_previewMediaUrl == null || _previewMediaType == null) return;
    setState(() => _isUploading = true);
    try {
      final file = File(_previewMediaUrl!);
      if (!file.existsSync()) {
        debugPrint('File does not exist: $_previewMediaUrl');
        return;
      }
      final fileName =
          '${_previewMediaType}_${DateTime.now().millisecondsSinceEpoch}.${_previewMediaType == 'image' ? 'jpg' : 'mp4'}';
      final ref = FirebaseStorage.instance.ref().child(
        'chat_${_previewMediaType}s/$_chatId/$fileName',
      );
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      await _sendMessage(
        fileUrl: url,
        fileName: fileName,
        type: _previewMediaType!,
        replyTo: _replyingToMessage?['id'],
      );
      _closeMediaPreview();
    } catch (e) {
      debugPrint('Failed to send media: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to send media: $e')));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  void _closeMediaPreview() {
    _videoPlayerController?.pause();
    _videoPlayerController?.dispose();
    _videoPlayerController = null;
    setState(() {
      _previewMediaUrl = null;
      _previewMediaType = null;
      _showMediaPreview = false;
    });
    _closeCameraAndReturn();
  }

  void _closeCameraAndReturn() {
    _cameraController?.dispose();
    _cameraController = null;
    setState(() {
      _isRecordingVideo = false;
      _videoDuration = Duration.zero;
      _isCameraInitialized = false;
    });
    if (Navigator.canPop(context)) Navigator.pop(context);
  }

  Future<void> _pickFile() async {
    if (!_canMessage) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'jpg',
        'jpeg',
        'png',
        'gif',
        'pdf',
        'doc',
        'docx',
        'mp4',
        'mov',
        'avi',
      ],
    );
    if (result == null) return;
    final file = File(result.files.single.path!);
    final fileName = result.files.single.name;
    final fileExtension = fileName.split('.').last.toLowerCase();
    String fileType = 'file';
    if (['jpg', 'jpeg', 'png', 'gif'].contains(fileExtension)) {
      fileType = 'image';
    } else if (['mp4', 'mov', 'avi'].contains(fileExtension))
      fileType = 'video';
    _uploadFile(file, fileName, type: fileType);
  }

  Future<void> _uploadFile(
    File file,
    String fileName, {
    String type = 'file',
  }) async {
    setState(() => _isUploading = true);
    try {
      final ref = FirebaseStorage.instance.ref().child(
        'chat_files/$_chatId/$fileName',
      );
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      await _sendMessage(
        fileUrl: url,
        fileName: fileName,
        type: type,
        replyTo: _replyingToMessage?['id'],
      );
      setState(() => _replyingToMessage = null);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("File upload failed: $e")));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _sendMessage({
    String? text,
    String? fileUrl,
    String? fileName,
    String type = 'text',
    int? duration,
    String? replyTo,
  }) async {
    if (!_canMessage || (text?.trim().isEmpty ?? true) && fileUrl == null) {
      return;
    }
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
          .collection('chats')
          .doc(_chatId)
          .collection('messages')
          .add(messageData);
      await Future.delayed(const Duration(seconds: 1));
      await msgRef.update({'status': 'delivered'});
      await _firestore.collection('chats').doc(_chatId).set({
        'lastMessage':
            text ??
            (type == 'image'
                ? 'Photo'
                : type == 'voice'
                ? 'Voice message'
                : type == 'video'
                ? 'Video'
                : 'File'),
        'lastMessageTime': FieldValue.serverTimestamp(),
        'participants': [widget.userId, widget.friendId],
      }, SetOptions(merge: true));
      _messageController.clear();
      setState(() => _replyingToMessage = null);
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

  void _showImagePreview(String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => Scaffold(
              backgroundColor: Colors.black,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              body: Center(
                child: PhotoView(
                  imageProvider: CachedNetworkImageProvider(imageUrl),
                  backgroundDecoration: const BoxDecoration(
                    color: Colors.black,
                  ),
                ),
              ),
            ),
      ),
    );
  }

  Future<void> _playVideo(String videoUrl) async {
    _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(videoUrl),
      )
      ..initialize().then((_) {
        setState(() {});
        _videoPlayerController!.setLooping(true);
        _videoPlayerController!.play();
      });
    await showDialog(
      context: context,
      builder:
          (context) => Dialog(
            backgroundColor: Colors.black,
            insetPadding: const EdgeInsets.all(20),
            child: Stack(
              children: [
                AspectRatio(
                  aspectRatio: _videoPlayerController!.value.aspectRatio,
                  child: VideoPlayer(_videoPlayerController!),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 30,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: VideoProgressIndicator(
                    _videoPlayerController!,
                    allowScrubbing: true,
                    colors: const VideoProgressColors(
                      playedColor: Colors.red,
                      bufferedColor: Colors.grey,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Future<void> _openDocument(String url, String fileName) async {
    final ext = fileName.split('.').last.toLowerCase();
    if (ext == 'pdf') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (context) => PDFViewerScreen(fileUrl: url, fileName: fileName),
        ),
      );
    } else {
      await _downloadAndOpenFile(url, fileName);
    }
  }

  Future<void> _downloadAndOpenFile(String url, String fileName) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File("${dir.path}/$fileName");
      final dio = Dio();
      await dio.download(url, file.path);
      await OpenFile.open(file.path);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to open file: $e")));
    }
  }

  IconData _getFileIcon(String ext) =>
      {
        'pdf': Icons.picture_as_pdf,
        'doc': Icons.description,
        'docx': Icons.description,
        'jpg': Icons.image,
        'jpeg': Icons.image,
        'png': Icons.image,
        'gif': Icons.image,
        'webp': Icons.image,
        'xls': Icons.grid_on,
        'xlsx': Icons.grid_on,
        'csv': Icons.grid_on,
        'ppt': Icons.slideshow,
        'pptx': Icons.slideshow,
        'mp4': Icons.movie,
        'mov': Icons.movie,
        'mkv': Icons.movie,
        'avi': Icons.movie,
        'mp3': Icons.audiotrack,
        'wav': Icons.audiotrack,
        'aac': Icons.audiotrack,
        'm4a': Icons.audiotrack,
        'zip': Icons.archive,
        'rar': Icons.archive,
        '7z': Icons.archive,
      }[ext.toLowerCase()] ??
      Icons.insert_drive_file;

  String _formatTimestamp(DateTime? time) {
    if (time == null) return '';
    final now = DateTime.now();
    return time.day == now.day &&
            time.month == now.month &&
            time.year == now.year
        ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
        : '${time.day}/${time.month}/${time.year} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildAudioPreview() {
    if (!_showAudioPreview || _recordedFilePath == null) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _isPreviewPlaying ? Icons.pause : Icons.play_arrow,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: _togglePreviewPlayPause,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Voice message',
                  style: AppTextStyles.label(context).copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Slider(
                  value: _previewPosition.inSeconds.toDouble(),
                  max:
                      _previewDuration.inSeconds.toDouble() > 0
                          ? _previewDuration.inSeconds.toDouble()
                          : _recordDuration.inSeconds.toDouble(),
                  onChanged: (value) async {
                    await _previewPlayer.seek(Duration(seconds: value.toInt()));
                  },
                  activeColor: Theme.of(context).colorScheme.primary,
                  inactiveColor: Colors.grey[300],
                ),
                Text(
                  '${_formatDuration(_previewPosition)} / ${_formatDuration(_previewDuration.inSeconds > 0 ? _previewDuration : _recordDuration)}',
                  style: AppTextStyles.muted(
                    context,
                  ).copyWith(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          if (_showCancelButton)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _deleteRecording,
            ),
          IconButton(
            icon: Icon(
              Icons.send,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: _sendVoiceMessage,
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingUI() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: _cancelRecording ? Colors.red[50] : Colors.grey[50],
        borderRadius: BorderRadius.circular(30),
      ),
      child: Stack(
        children: [
          if (!_isLocked)
            Positioned(
              left: 20,
              top: 0,
              bottom: 0,
              child: AnimatedOpacity(
                opacity: _dragDistance > 50 ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Row(
                  children: [
                    Icon(Icons.arrow_back, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Slide to cancel',
                      style: AppTextStyles.label(context).copyWith(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _amplitudeAnimation,
                  builder:
                      (context, child) => Container(
                        width: 24 + (_amplitudeAnimation.value * 8),
                        height: 24 + (_amplitudeAnimation.value * 8),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.mic, color: Colors.white, size: 16),
                      ),
                ),
                const SizedBox(width: 12),
                Text(
                  _formatDuration(_recordDuration),
                  style: AppTextStyles.heading(context).copyWith(
                    color: _cancelRecording ? Colors.red : Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (_isLocked) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.lock, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Locked',
                    style: AppTextStyles.label(context).copyWith(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!_isLocked && _dragDistance < -50)
            Positioned(
              right: 20,
              top: 0,
              bottom: 0,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_open, color: Colors.grey[600], size: 20),
                  Text(
                    'Lock',
                    style: AppTextStyles.muted(
                      context,
                    ).copyWith(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReplyPreview(String? replyToId) {
    if (replyToId == null) return const SizedBox.shrink();
    return FutureBuilder<DocumentSnapshot>(
      future:
          _firestore
              .collection('chats')
              .doc(_chatId)
              .collection('messages')
              .doc(replyToId)
              .get(),
      builder: (context, snap) {
        if (!snap.hasData || !snap.data!.exists) return const SizedBox.shrink();
        final replyData = snap.data!.data() as Map<String, dynamic>;
        final replyType = replyData['type'] ?? 'text';
        String previewText =
            replyType == 'text' || replyType == 'link'
                ? replyData['content'] ?? ''
                : replyType == 'image'
                ? 'Photo'
                : replyType == 'voice'
                ? 'Voice message'
                : replyType == 'video'
                ? 'Video'
                : 'File';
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
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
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
    final replyType = _replyingToMessage!['type'] ?? 'text';
    String previewText =
        replyType == 'text' || replyType == 'link'
            ? replyContent
            : replyType == 'image'
            ? 'Photo'
            : replyType == 'voice'
            ? 'Voice message'
            : replyType == 'video'
            ? 'Video'
            : 'File';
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
          Container(width: 4, height: 40, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to ${_replyingToMessage!['senderId'] == currentUser!.uid ? 'yourself' : widget.friendName}',
                  style: AppTextStyles.label(
                    context,
                  ).copyWith(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                Text(
                  previewText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.input(context).copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => _replyingToMessage = null),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInputFields() {
    final theme = Theme.of(context);
    return Column(
      children: [
        _buildAudioPreview(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!_isRecording && !_showAudioPreview) ...[
              IconButton(
                icon: Icon(Icons.camera_alt, color: theme.colorScheme.primary),
                onPressed: _showCameraScreen,
              ),
              IconButton(
                icon: Icon(Icons.attach_file, color: theme.colorScheme.primary),
                onPressed: _pickFile,
              ),
              Flexible(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeInOut,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 140),
                    child: TextField(
                      controller: _messageController,
                      focusNode: _messageFocusNode,
                      maxLines: 4,
                      minLines: 1,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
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
                    ),
                  ),
                ),
              ),
            ],
            if (_isRecording) Expanded(child: _buildRecordingUI()),
            const SizedBox(width: 8),
            if (_showAudioPreview)
              const SizedBox()
            else if (!_isRecording && _messageController.text.trim().isNotEmpty)
              CircleAvatar(
                radius: 24,
                backgroundColor: theme.colorScheme.primary,
                child: IconButton(
                  icon: Icon(Icons.send, color: theme.colorScheme.onPrimary),
                  onPressed:
                      () => _sendMessage(
                        text: _messageController.text,
                        replyTo: _replyingToMessage?['id'],
                      ),
                ),
              )
            else
              GestureDetector(
                onLongPressStart: (_) {
                  setState(() {});
                  _startRecording();
                },
                onLongPressEnd: (_) {
                  setState(() {});
                  if (!_isLocked) _stopRecording();
                },
                onPanUpdate:
                    (details) =>
                        !_isLocked
                            ? setState(() {
                              _dragDistance = details.delta.dx;
                              _cancelRecording =
                                  details.delta.dx > 50
                                      ? true
                                      : details.delta.dx < -50
                                      ? false
                                      : _cancelRecording;
                              if (details.delta.dy < -100) _lockRecording();
                            })
                            : null,
                onPanEnd:
                    (details) =>
                        !_isLocked
                            ? (_cancelRecording
                                ? _stopRecording(cancel: true)
                                : _stopRecording())
                            : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:
                        _isRecording ? Colors.red : theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isRecording ? Icons.mic : Icons.mic_none,
                    color: theme.colorScheme.onPrimary,
                    size: 24,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDisabledMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(Icons.block, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'You cannot message ${widget.friendName} as you are not friends',
              style: AppTextStyles.muted(
                context,
              ).copyWith(color: Colors.grey[600], fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaPreviewScreen() {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: _closeMediaPreview,
        ),
        actions: [
          if (!_isUploading)
            IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _sendMedia,
            ),
          if (_isUploading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(color: Colors.white),
            ),
        ],
      ),
      body: Center(
        child:
            _previewMediaType == 'image'
                ? Image.file(File(_previewMediaUrl!), fit: BoxFit.contain)
                : _previewMediaType == 'video' &&
                    _videoPlayerController != null &&
                    _videoPlayerController!.value.isInitialized
                ? Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: _videoPlayerController!.value.aspectRatio,
                      child: VideoPlayer(_videoPlayerController!),
                    ),
                    Center(
                      child: IconButton(
                        icon: Icon(
                          _videoPlayerController!.value.isPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                          color: Colors.white,
                          size: 60,
                        ),
                        onPressed: () {
                          setState(() {
                            if (_videoPlayerController!.value.isPlaying) {
                              _videoPlayerController!.pause();
                            } else {
                              _videoPlayerController!.play();
                            }
                          });
                        },
                      ),
                    ),
                  ],
                )
                : const CircularProgressIndicator(),
      ),
    );
  }

  void _showCameraScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => Scaffold(
              backgroundColor: Colors.black,
              body: _WhatsAppCameraScreen(
                cameraController: _cameraController,
                isCameraInitialized: _isCameraInitialized,
                isRecordingVideo: _isRecordingVideo,
                videoDuration: _videoDuration,
                currentFlashMode: _currentFlashMode,
                recordButtonSize: _recordButtonSize,
                onClose: _closeCameraAndReturn,
                onSwitchCamera: _switchCamera,
                onToggleFlash: _toggleFlash,
                onTakePicture: _takePicture,
                onStartVideoRecording: _startVideoRecording,
                onStopVideoRecording: _stopVideoRecording,
              ),
            ),
        fullscreenDialog: true,
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final mediaQuery = MediaQuery.of(context);
    final fontScale = mediaQuery.textScaler.scale(1.0);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isSelecting) {
      return AppBar(
        backgroundColor: isDark ? AppColors.darkCard : AppColors.card,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _clearSelection,
        ),
        title: Text('$_selectedCount selected'),
        actions: [
          if (_selectedCount == 1)
            IconButton(
              icon: const Icon(Icons.reply),
              onPressed: _replyToSelectedMessage,
            ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _deleteSelectedMessages,
          ),
        ],
      );
    }

    return AppBar(
      backgroundColor: isDark ? AppColors.darkCard : AppColors.card,
      foregroundColor: isDark ? AppColors.darkForeground : Colors.black,
      elevation: 1,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, size: 26 * fontScale),
        onPressed: () => Navigator.pop(context),
      ),
      title: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (_) => UserMediaSection(
                    userId: widget.friendId,
                    userName: widget.friendName,
                    photoUrl: widget.friendPhotoUrl,
                    fontScaleFactor: fontScale * 1.0,
                    onUnfollow: () {
                      _checkFriendshipStatus();
                    },
                  ),
            ),
          );
        },
        child: Row(
          children: [
            CircleAvatar(
              backgroundImage:
                  widget.friendPhotoUrl != null
                      ? CachedNetworkImageProvider(widget.friendPhotoUrl!)
                      : null,
              radius: 20,
              child:
                  widget.friendPhotoUrl == null
                      ? const Icon(Icons.person)
                      : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.friendName,
                style: AppTextStyles.label(context).copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 16 * fontScale,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () {
            // Add more options here
          },
        ),
      ],
    );
  }

  Widget _buildMessageBubble(
    String messageId,
    Map<String, dynamic> data,
    bool isMe,
    String type,
    String fileName,
    String content,
    String timeStr,
    String status,
    String ext,
    Duration duration,
    String? replyTo,
    bool isSelected,
  ) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final maxBubbleWidth = screenWidth * 0.75;

    Widget messageContent;

    switch (type) {
      case 'text':
        messageContent = Text(
          content,
          style: AppTextStyles.input(context).copyWith(
            color:
                isMe
                    ? theme.colorScheme.onPrimary
                    : theme.textTheme.bodyLarge?.color,
            fontSize: 16,
          ),
        );
      case 'image':
        messageContent = GestureDetector(
          onTap: () => _showImagePreview(content),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: content,
              width: maxBubbleWidth * 0.8,
              height: maxBubbleWidth * 0.8,
              fit: BoxFit.cover,
              placeholder:
                  (c, u) => Container(
                    color: Colors.grey[300],
                    child: const Icon(Icons.image, size: 40),
                  ),
              errorWidget:
                  (c, u, e) => Container(
                    color: Colors.grey[300],
                    child: const Icon(Icons.broken_image, size: 40),
                  ),
            ),
          ),
        );
      case 'video':
        messageContent = GestureDetector(
          onTap: () => _playVideo(content),
          child: Container(
            width: maxBubbleWidth * 0.8,
            height: maxBubbleWidth * 0.6,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              children: [
                CachedNetworkImage(
                  imageUrl: content,
                  width: maxBubbleWidth * 0.8,
                  height: maxBubbleWidth * 0.6,
                  fit: BoxFit.cover,
                ),
                const Center(
                  child: Icon(Icons.play_arrow, color: Colors.white, size: 50),
                ),
              ],
            ),
          ),
        );
      case 'voice':
        final isPlaying = _currentlyPlayingId == messageId;
        messageContent = _buildVoiceMessage(
          content,
          duration,
          isPlaying,
          isMe,
          theme,
        );
      default:
        messageContent = _buildFileMessage(content, fileName, ext, isMe, theme);
    }

    return GestureDetector(
      onLongPress: () {
        if (!_isSelecting) {
          _toggleMessageSelection(messageId);
        }
      },
      onTap: () {
        if (_isSelecting) {
          _toggleMessageSelection(messageId);
        }
      },
      child: Container(
        color: isSelected ? Colors.blue.withOpacity(0.1) : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isSelecting)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 8),
                  child: Icon(
                    isSelected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: isSelected ? theme.primaryColor : Colors.grey,
                  ),
                ),
              Expanded(
                child: Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment:
                        isMe
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                    children: [
                      ChatBubble(
                        isMe: isMe,
                        maxWidth: maxBubbleWidth,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        replyPreview:
                            replyTo != null
                                ? _buildReplyPreview(replyTo)
                                : null,
                        child: messageContent,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          top: 4,
                          right: 8,
                          left: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              timeStr,
                              style: AppTextStyles.muted(
                                context,
                              ).copyWith(fontSize: 12, color: Colors.grey),
                            ),
                            if (isMe) ...[
                              const SizedBox(width: 4),
                              Icon(
                                status == 'sent' ? Icons.check : Icons.done_all,
                                color:
                                    status == 'delivered'
                                        ? Colors.grey
                                        : Colors.blue,
                                size: 12,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceMessage(
    String content,
    Duration duration,
    bool isPlaying,
    bool isMe,
    ThemeData theme,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(
            isPlaying ? Icons.pause : Icons.play_arrow,
            color: isMe ? theme.colorScheme.onPrimary : theme.primaryColor,
          ),
          onPressed: () => _togglePlayPause("temp_id", content),
        ),
        Text(
          _formatDuration(duration),
          style: AppTextStyles.muted(context).copyWith(
            color:
                isMe
                    ? theme.colorScheme.onPrimary
                    : theme.textTheme.bodyLarge?.color,
          ),
        ),
      ],
    );
  }

  Widget _buildFileMessage(
    String content,
    String fileName,
    String ext,
    bool isMe,
    ThemeData theme,
  ) {
    return GestureDetector(
      onTap: () => _openDocument(content, fileName),
      child: Row(
        children: [
          Icon(
            _getFileIcon(ext),
            color: isMe ? theme.colorScheme.onPrimary : theme.primaryColor,
            size: 40,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: AppTextStyles.label(context).copyWith(
                    color:
                        isMe
                            ? theme.colorScheme.onPrimary
                            : theme.textTheme.bodyLarge?.color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Tap to open',
                  style: AppTextStyles.muted(context).copyWith(
                    color:
                        isMe
                            ? theme.colorScheme.onPrimary.withOpacity(0.7)
                            : Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_showMediaPreview) {
      return _buildMediaPreviewScreen();
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  _firestore
                      .collection('chats')
                      .doc(_chatId)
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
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
                    final ext = fileName.split('.').last.toLowerCase();
                    final duration =
                        data['duration'] != null
                            ? Duration(seconds: data['duration'])
                            : Duration.zero;
                    final replyTo = data['replyTo'];

                    final isSelected = _selectedMessages.containsKey(msg.id);

                    return _buildMessageBubble(
                      msg.id,
                      data,
                      isMe,
                      type,
                      fileName,
                      content,
                      timeStr,
                      status,
                      ext,
                      duration,
                      replyTo,
                      isSelected,
                    );
                  },
                );
              },
            ),
          ),
          if (_isUploading) const LinearProgressIndicator(),
          _buildReplyUI(),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:
                  theme.inputDecorationTheme.fillColor ??
                  theme.scaffoldBackgroundColor,
              border: Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: SafeArea(
              top: false,
              child:
                  _canMessage
                      ? _buildMessageInputFields()
                      : _buildDisabledMessageInput(),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhatsAppCameraScreen extends StatelessWidget {
  final CameraController? cameraController;
  final bool isCameraInitialized;
  final bool isRecordingVideo;
  final Duration videoDuration;
  final FlashMode currentFlashMode;
  final double recordButtonSize;
  final VoidCallback onClose;
  final VoidCallback onSwitchCamera;
  final VoidCallback onToggleFlash;
  final VoidCallback onTakePicture;
  final VoidCallback onStartVideoRecording;
  final VoidCallback onStopVideoRecording;

  const _WhatsAppCameraScreen({
    required this.cameraController,
    required this.isCameraInitialized,
    required this.isRecordingVideo,
    required this.videoDuration,
    required this.currentFlashMode,
    required this.recordButtonSize,
    required this.onClose,
    required this.onSwitchCamera,
    required this.onToggleFlash,
    required this.onTakePicture,
    required this.onStartVideoRecording,
    required this.onStopVideoRecording,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SizedBox(
          width: double.infinity,
          height: double.infinity,
          child:
              isCameraInitialized && cameraController != null
                  ? CameraPreview(cameraController!)
                  : Container(
                    color: Colors.black,
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
        ),

        Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 16,
          right: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CameraControlButton(icon: Icons.close, onPressed: onClose),
              _CameraControlButton(
                icon: _getFlashIcon(currentFlashMode),
                onPressed: onToggleFlash,
              ),
              _CameraControlButton(
                icon: Icons.flip_camera_ios,
                onPressed: onSwitchCamera,
              ),
            ],
          ),
        ),

        Positioned(
          bottom: MediaQuery.of(context).padding.bottom + 30,
          left: 0,
          right: 0,
          child: Column(
            children: [
              if (isRecordingVideo)
                Text(
                  _formatDuration(videoDuration),
                  style: AppTextStyles.heading(context).copyWith(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  const SizedBox(width: 50),
                  GestureDetector(
                    onTap:
                        isRecordingVideo ? onStopVideoRecording : onTakePicture,
                    onLongPress: onStartVideoRecording,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: recordButtonSize,
                      height: recordButtonSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        color:
                            isRecordingVideo ? Colors.red : Colors.transparent,
                      ),
                      child: Container(
                        margin: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isRecordingVideo ? Colors.red : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 50),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                isRecordingVideo
                    ? 'Release to stop recording'
                    : 'Tap for photo • Hold for video',
                style: AppTextStyles.subtitle(
                  context,
                ).copyWith(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _getFlashIcon(FlashMode mode) {
    switch (mode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.torch:
        return Icons.highlight;
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(duration.inMinutes)}:${twoDigits(duration.inSeconds.remainder(60))}";
  }
}

class _CameraControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _CameraControlButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

