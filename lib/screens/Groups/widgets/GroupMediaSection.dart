import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'DocIcon.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

/// Single clean implementation for Group media/documents/voice.
class GroupMediaSection extends StatelessWidget {
  final String groupId;
  final double fontScale;
  final double padding;
  final Future<List<Map<String, dynamic>>> Function(String, String)
  fetchStorageFiles;
  final double fontScaleFactor;

  const GroupMediaSection({
    super.key,
    required this.groupId,
    required this.fontScale,
    required this.padding,
    required this.fetchStorageFiles,
    required this.fontScaleFactor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: padding),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          _buildTile(
            context,
            icon: Icons.photo_library,
            title: 'Media',
            subtitleFuture: fetchStorageFiles(groupId, 'image'),
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => MediaDocumentsScreen(
                          groupId: groupId,
                          initialTab: 0,
                          fontScaleFactor: fontScaleFactor,
                        ),
                  ),
                ),
            fontScale: fontScale,
          ),
          Divider(height: 1, indent: padding),
          _buildTile(
            context,
            icon: Icons.insert_drive_file,
            title: 'Documents',
            subtitleFuture: fetchStorageFiles(groupId, 'document'),
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => MediaDocumentsScreen(
                          groupId: groupId,
                          initialTab: 1,
                          fontScaleFactor: fontScaleFactor,
                        ),
                  ),
                ),
            fontScale: fontScale,
          ),
          Divider(height: 1, indent: padding),
          _buildTile(
            context,
            icon: Icons.audiotrack,
            title: 'Voice Messages',
            subtitleFuture: fetchStorageFiles(groupId, 'voice'),
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => MediaDocumentsScreen(
                          groupId: groupId,
                          initialTab: 2,
                          fontScaleFactor: fontScaleFactor,
                        ),
                  ),
                ),
            fontScale: fontScale,
          ),
        ],
      ),
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Future<List<Map<String, dynamic>>> subtitleFuture,
    required VoidCallback onTap,
    required double fontScale,
  }) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: subtitleFuture,
      builder: (context, snapshot) {
        final count = snapshot.hasData ? snapshot.data!.length : 0;
        final subtitleText =
            title == 'Documents'
                ? '$count files'
                : title == 'Media'
                ? '$count photos and videos'
                : '$count voice messages';

        return ListTile(
          leading: Icon(
            icon,
            color: const Color(0xFF2FA4A0),
            size: 24 * fontScale,
          ),
          title: Text(
            title,
            style: AppTextStyles.heading(
              context,
            ).copyWith(fontSize: 16 * fontScale),
          ),
          subtitle: Text(
            subtitleText,
            style: AppTextStyles.subtitle(
              context,
            ).copyWith(fontSize: 14 * fontScale),
          ),
          trailing: Icon(Icons.chevron_right, size: 24 * fontScale),
          onTap: onTap,
        );
      },
    );
  }
}

class MediaDocumentsScreen extends StatefulWidget {
  final String groupId;
  final int initialTab;
  final double fontScaleFactor;

  const MediaDocumentsScreen({
    super.key,
    required this.groupId,
    this.initialTab = 0,
    required this.fontScaleFactor,
  });

  @override
  State<MediaDocumentsScreen> createState() => _MediaDocumentsScreenState();
}

class _MediaDocumentsScreenState extends State<MediaDocumentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentlyPlayingId;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _audioPlayer.onPlayerStateChanged.listen(
      (_) => mounted ? setState(() {}) : null,
    );
    _audioPlayer.onPositionChanged.listen(
      (pos) => mounted ? setState(() => _currentPosition = pos) : null,
    );
    _audioPlayer.onDurationChanged.listen(
      (d) => mounted ? setState(() => _totalDuration = d) : null,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchStorageFiles(String type) async {
    try {
      final storageRef = FirebaseStorage.instance.ref().child(
        'group_files/${widget.groupId}',
      );
      final listResult = await storageRef.listAll();
      final files = <Map<String, dynamic>>[];

      for (final item in listResult.items) {
        final metadata = await item.getMetadata();
        final fileName = item.name;
        final url = await item.getDownloadURL();
        final ext =
            fileName.contains('.')
                ? fileName.split('.').last.toLowerCase()
                : '';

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

  Future<void> _openUrlSafely(String url) async {
    final safeUrl = url.startsWith('http') ? url : 'https://$url';
    final uri = Uri.tryParse(safeUrl);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _togglePlayPause(String fileName, String url) async {
    try {
      if (_currentlyPlayingId == fileName) {
        if (_audioPlayer.state == PlayerState.playing) {
          await _audioPlayer.pause();
        } else {
          await _audioPlayer.resume();
        }
      } else {
        await _audioPlayer.stop();
        setState(() => _currentlyPlayingId = fileName);
        await _audioPlayer.setSource(UrlSource(url));
        await _audioPlayer.setAudioContext(
          AudioContext(
            android: AudioContextAndroid(
              isSpeakerphoneOn: true,
              stayAwake: true,
              contentType: AndroidContentType.music,
              usageType: AndroidUsageType.media,
              audioFocus: AndroidAudioFocus.gain,
            ),
          ),
        );
        await _audioPlayer.resume();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Playback failed: $e')));
      }
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    final fontScale =
        MediaQuery.of(context).textScaleFactor * widget.fontScaleFactor;

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Media, Documents & Voice',
          style: AppTextStyles.heading(
            context,
          ).copyWith(fontSize: 18 * fontScale),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          unselectedLabelColor: AppColors.primary.withOpacity(0.5),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 15,
          ),
          indicatorColor: AppColors.primary,
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(icon: Icon(Icons.photo_library), text: 'Media'),
            Tab(icon: Icon(Icons.insert_drive_file), text: 'Documents'),
            Tab(icon: Icon(Icons.audiotrack), text: 'Voice'),
          ],
        ),
      ),
      body: Container(
        color: theme.scaffoldBackgroundColor,
        child: TabBarView(
          controller: _tabController,
          children: [
            // Media
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _fetchStorageFiles('image'),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Text(
                      'No media files found',
                      style: AppTextStyles.heading(context).copyWith(
                        fontSize: 16 * fontScale,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                  );
                }
                final mediaItems = snapshot.data!;
                return GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: mediaItems.length,
                  itemBuilder: (context, index) {
                    final media = mediaItems[index];
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(media['Url'], fit: BoxFit.cover),
                    );
                  },
                );
              },
            ),

            // Documents
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _fetchStorageFiles('document'),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Text(
                      'No documents found',
                      style: AppTextStyles.heading(context).copyWith(
                        fontSize: 16 * fontScale,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                  );
                }
                final documents = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: documents.length,
                  itemBuilder: (context, index) {
                    final doc = documents[index];
                    final fileName = doc['Name'] as String;
                    final ext =
                        fileName.contains('.')
                            ? fileName.split('.').last.toLowerCase()
                            : '';
                    return Card(
                      child: ListTile(
                        leading: DocIcon(ext: ext, fontScale: fontScale),
                        title: Text(
                          fileName,
                          style: AppTextStyles.heading(
                            context,
                          ).copyWith(fontSize: 16 * fontScale),
                        ),
                        trailing: Icon(Icons.open_in_new, size: 24 * fontScale),
                        onTap: () => _openUrlSafely(doc['Url']),
                      ),
                    );
                  },
                );
              },
            ),

            // Voice
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _fetchStorageFiles('voice'),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Text(
                      'No voice messages found',
                      style: AppTextStyles.heading(context).copyWith(
                        fontSize: 16 * fontScale,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                  );
                }
                final voiceMessages = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: voiceMessages.length,
                  itemBuilder: (context, index) {
                    final voice = voiceMessages[index];
                    final fileName = voice['Name'] as String;
                    final isPlaying = _currentlyPlayingId == fileName;
                    return Card(
                      child: ListTile(
                        leading: IconButton(
                          icon: Icon(
                            isPlaying &&
                                    _audioPlayer.state == PlayerState.playing
                                ? Icons.pause
                                : Icons.play_arrow,
                            color: const Color(0xFF2FA4A0),
                            size: 24 * fontScale,
                          ),
                          onPressed:
                              () => _togglePlayPause(fileName, voice['Url']),
                        ),
                        title: Text(
                          fileName,
                          style: AppTextStyles.heading(
                            context,
                          ).copyWith(fontSize: 16 * fontScale),
                        ),
                        subtitle: Row(
                          children: [
                            Expanded(
                              child: Slider(
                                value:
                                    isPlaying
                                        ? _currentPosition.inSeconds.toDouble()
                                        : 0,
                                max:
                                    _totalDuration.inSeconds.toDouble() > 0
                                        ? _totalDuration.inSeconds.toDouble()
                                        : 1.0,
                                activeColor: const Color(0xFF2FA4A0),
                                onChanged: (value) {
                                  _audioPlayer.seek(
                                    Duration(seconds: value.toInt()),
                                  );
                                },
                              ),
                            ),
                            Text(
                              isPlaying
                                  ? _formatDuration(_currentPosition)
                                  : _formatDuration(_totalDuration),
                              style: AppTextStyles.muted(context).copyWith(
                                color: Colors.grey,
                                fontSize: 12 * fontScale,
                              ),
                            ),
                          ],
                        ),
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

