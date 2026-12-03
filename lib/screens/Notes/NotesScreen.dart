import 'package:study_sphere_1/screens/Notes/widgets/NotesList.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/screens/Notes/UploadNotesScreen.dart';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';
import 'package:study_sphere_1/providers/User/ThemeProvider.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:share_plus/share_plus.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:study_sphere_1/screens/Notes/widgets/NotesTabBar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  int _selectedTabIndex = 0;
  final List<String> suffixes = ['B', 'KB', 'MB', 'GB', 'TB', 'PB', 'EB'];
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  User? _currentUser;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final String _searchQuery = ''; // Added to fix undefined name error

  // Removed unused tab count fields and notes lists
  List<dynamic> _savedNotes = [];
  final List<String> _selectedFilterTags = []; // Tag filtering

  // Removed unused _updateTabCounts method

  @override
  void initState() {
    super.initState();
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (mounted) {
        setState(() {
          _currentUser = user;
        });
      }
    });
    _currentUser = FirebaseAuth.instance.currentUser;
    _loadSavedNotes();
  }

  Future<void> _loadSavedNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final saved =
        prefs.getStringList('savedNotes_${_currentUser?.uid ?? ""}') ?? [];
    setState(() {
      _savedNotes = saved;
    });
  }

  Future<void> _toggleSaveNoteLocally(String noteId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'savedNotes_${_currentUser?.uid ?? ""}';
    final saved = prefs.getStringList(key) ?? [];
    if (saved.contains(noteId)) {
      saved.remove(noteId);
    } else {
      saved.add(noteId);
    }
    await prefs.setStringList(key, saved);
    setState(() {
      _savedNotes = saved;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _promptSignIn() async {
    await showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Sign In Required'),
            content: const Text('You need to sign in to upload notes.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/sign-in');
                },
                child: const Text('Sign In'),
              ),
            ],
          ),
    );
  }

  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _downloadNote(String fileUrl, [String? fileName]) async {
    try {
      // Download the file to a temporary directory and open it locally.
      final uri = Uri.parse(fileUrl);
      final dir = await getTemporaryDirectory();
      final safeName =
          (fileName != null && fileName.isNotEmpty)
              ? fileName
              : uri.pathSegments.isNotEmpty
              ? uri.pathSegments.last
              : 'downloaded_file';
      final filePath = '${dir.path}/$safeName';
      final dio = Dio();
      await dio.download(fileUrl, filePath);
      final result = await OpenFile.open(filePath);
      if (result.type == ResultType.noAppToOpen) {
        _showSnackBar('No app installed to open this file type');
      } else if (result.type == ResultType.error) {
        _showSnackBar('Could not open file');
      }
    } catch (e) {
      _showSnackBar('Error downloading/opening file: $e');
    }
  }

  Future<void> _shareNote(String fileUrl, String? fileName) async {
    try {
      await Share.share('Check out my note: ${fileName ?? ''}\n$fileUrl');
      // Award points for sharing
      if (_currentUser != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(_currentUser!.uid)
            .update({
              'points': FieldValue.increment(3), // +3 for sharing
            });
      }
    } catch (e) {
      _showSnackBar('Error sharing note: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Study Materials',
          style: AppTextStyles.heading(
            context,
          ).copyWith(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => DashboardPage1(user: _currentUser!),
              ),
              (route) => false,
            );
          },
        ),
        actions: [
          if (_currentUser != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add),
                label: Text(
                  'Upload',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const UploadNoteScreen(),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      body:
          _currentUser == null
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Please sign in to view and upload notes'),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _promptSignIn,
                      child: const Text('Sign In'),
                    ),
                  ],
                ),
              )
              : LayoutBuilder(
                builder: (context, constraints) {
                  final isSmallScreen = constraints.maxWidth < 500;
                  return Container(
                    color: isDarkMode ? Colors.grey[900] : Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmallScreen ? 8 : 16,
                      vertical: isSmallScreen ? 8 : 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // NotesTabBar will be rendered inside StreamBuilder for live tab counts
                        Expanded(
                          child: StreamBuilder<QuerySnapshot>(
                            stream: _firestore.collection('notes').snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }
                              final docs = snapshot.data?.docs ?? [];
                              // Only count public notes for 'All Notes' tab
                              final allNotesCount =
                                  docs
                                      .where(
                                        (doc) => doc['visibility'] == 'public',
                                      )
                                      .length;
                              final myNotesCount =
                                  docs
                                      .where(
                                        (doc) =>
                                            doc['userId'] == _currentUser?.uid,
                                      )
                                      .length;
                              final savedNotesCount =
                                  docs
                                      .where(
                                        (doc) => _savedNotes.contains(doc.id),
                                      )
                                      .length;
                              final tabCounts = [
                                allNotesCount,
                                myNotesCount,
                                savedNotesCount,
                              ];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  NotesTabBar(
                                    selectedIndex: _selectedTabIndex,
                                    onTabSelected: (i) {
                                      setState(() => _selectedTabIndex = i);
                                    },
                                    counts: tabCounts,
                                  ),
                                  const SizedBox(height: 12),
                                  if (_selectedFilterTags.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Wrap(
                                            spacing: 4,
                                            children:
                                                _selectedFilterTags
                                                    .map(
                                                      (tag) => Chip(
                                                        label: Text(
                                                          tag,
                                                          style:
                                                              AppTextStyles.label(
                                                                context,
                                                              ).copyWith(
                                                                fontSize: 11,
                                                                color:
                                                                    Colors
                                                                        .white,
                                                              ),
                                                        ),
                                                        backgroundColor:
                                                            AppColors.primary,
                                                        deleteIconColor:
                                                            Colors.white,
                                                        onDeleted: () {
                                                          setState(() {
                                                            _selectedFilterTags
                                                                .remove(tag);
                                                          });
                                                        },
                                                      ),
                                                    )
                                                    .toList(),
                                          ),
                                          const SizedBox(width: 8),
                                          TextButton.icon(
                                            icon: const Icon(
                                              Icons.clear,
                                              size: 16,
                                              color: Colors.red,
                                            ),
                                            label: const Text(
                                              'Reset',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                            onPressed: () {
                                              setState(() {
                                                _selectedFilterTags.clear();
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  NotesList(
                                    query: _getTabQuery(),
                                    showUploader: true,
                                    isSmallScreen: isSmallScreen,
                                    onDownload: _downloadNote,
                                    onShare: _shareNote,
                                    searchQuery: _searchQuery,
                                    filterTags: _selectedFilterTags,
                                    currentUserId: _currentUser?.uid,
                                    savedNoteIds: _savedNotes.cast<String>(),
                                    onSave: (noteId) async {
                                      await _toggleSaveNoteLocally(noteId);
                                    },
                                    showDelete: _selectedTabIndex == 1,
                                    onDelete: _deleteNote,
                                    onTagClick: (tag) {
                                      setState(() {
                                        if (_selectedFilterTags.contains(tag)) {
                                          _selectedFilterTags.remove(tag);
                                        } else {
                                          _selectedFilterTags.add(tag);
                                        }
                                      });
                                    },
                                    parentContext: context,
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        // NotesTabBar is now only inside StreamBuilder for live tab counts
                      ],
                    ),
                  );
                },
              ),
    );
  }

  Future<void> _deleteNote(String noteId, String? storagePath) async {
    try {
      await FirebaseFirestore.instance.collection('notes').doc(noteId).delete();
      if (storagePath != null && storagePath.isNotEmpty) {
        final ref = _storage.ref().child(storagePath);
        await ref.delete();
      }
      _showSnackBar('Note deleted successfully');
    } catch (e) {
      _showSnackBar('Failed to delete note: $e');
    }
    // Optionally refresh saved notes
    await _loadSavedNotes();
    setState(() {});
  }

  Stream<QuerySnapshot> _getTabQuery() {
    if (_selectedTabIndex == 0) {
      // Show only public notes
      return _firestore
          .collection('notes')
          .where('visibility', isEqualTo: 'public')
          .orderBy('timestamp', descending: true)
          .snapshots();
    } else if (_selectedTabIndex == 1) {
      return _firestore
          .collection('notes')
          .where('userId', isEqualTo: _currentUser?.uid)
          .orderBy('timestamp', descending: true)
          .snapshots();
    } else {
      // Saved notes: only show notes whose IDs are in _savedNotes
      return _firestore
          .collection('notes')
          .where(
            FieldPath.documentId,
            whereIn: _savedNotes.isEmpty ? ['dummy'] : _savedNotes,
          )
          .orderBy('timestamp', descending: true)
          .snapshots();
    }
  }
}


