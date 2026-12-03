import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:flutter/services.dart';

class UploadNoteScreen extends StatefulWidget {
  const UploadNoteScreen({super.key});

  @override
  State<UploadNoteScreen> createState() => _UploadNoteScreenState();
}

class _UploadNoteScreenState extends State<UploadNoteScreen> {
  File? _selectedFile;
  String? _fileName;
  String _visibility = 'public';
  bool _isUploading = false;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final List<String> _tags = [];
  final List<String> _popularTags = [
    'midterm',
    'final',
    'chapter1',
    'equations',
    'summary',
    'practice',
  ];

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        _showSnackBar('No file selected');
        return;
      }
      final picked = result.files.first;
      // If platform returned a path, prefer it (local file)
      if (picked.path != null) {
        final file = File(picked.path!);
        if (await file.exists()) {
          setState(() {
            _selectedFile = file;
            _fileName = picked.name;
          });
          return;
        } else {
          _showSnackBar('Selected file does not exist');
          return;
        }
      }
      // Some providers (Drive, cloud) return no path but provide bytes when withData=true
      if (picked.bytes != null) {
        final temp = File('${Directory.systemTemp.path}/${picked.name}');
        await temp.writeAsBytes(picked.bytes!);
        setState(() {
          _selectedFile = temp;
          _fileName = picked.name;
        });
        return;
      }
      // If we reach here, we couldn't access the file
      _showSnackBar('Unable to access selected file');
    } on PlatformException catch (e) {
      _showErrorDetails('Failed to pick file', e.toString());
    } catch (e) {
      _showErrorDetails('Failed to pick file', e.toString());
    }
  }

  Future<void> _uploadNote() async {
    if (_selectedFile == null || _fileName == null) {
      _showSnackBar('Please select a file');
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      _showSnackBar('Please enter a title');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnackBar('Please sign in to upload notes');
      return;
    }
    // File size limit: 25MB
    final fileSize = await _selectedFile!.length();
    const maxBytes = 25 * 1024 * 1024;
    if (fileSize > maxBytes) {
      _showSnackBar('File size must be less than 25MB');
      return;
    }
    setState(() => _isUploading = true);
    // Build file names and metadata
    final sanitizedFileName =
        _fileName!
            .replaceAll(RegExp(r'[^\w\.]'), '-')
            .replaceAll(' ', '-')
            .toLowerCase();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final uniqueFileName = '${user.uid}_${timestamp}_$sanitizedFileName';
    final storageRef = _storage.ref().child('notes/$uniqueFileName');
    // Set correct content type
    String ext = sanitizedFileName.split('.').last;
    String contentType;
    switch (ext) {
      case 'pdf':
        contentType = 'application/pdf';
        break;
      case 'jpg':
      case 'jpeg':
        contentType = 'image/jpeg';
        break;
      case 'png':
        contentType = 'image/png';
        break;
      default:
        contentType = 'application/octet-stream';
    }

    TaskSnapshot? taskSnapshot;
    String? fileUrl;
    final notesRef = FirebaseFirestore.instance.collection('notes').doc();
    final usersRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);
    final batch = FirebaseFirestore.instance.batch();
    final noteData = {
      'userId': user.uid,
      'userEmail': user.email ?? '',
      'userName': user.displayName ?? user.email?.split('@')[0] ?? 'Anonymous',
      'title': _titleController.text.trim(),
      'description': _descController.text.trim(),
      'fileName': sanitizedFileName,
      'fileUrl': null,
      'visibility': _visibility,
      'timestamp': FieldValue.serverTimestamp(),
      'storagePath': 'notes/$uniqueFileName',
      'tags': _tags,
      'fileSize': fileSize,
    };
    batch.set(notesRef, noteData);
    batch.set(usersRef, {
      'notesUploaded': FieldValue.increment(1),
      'points': FieldValue.increment(5),
    }, SetOptions(merge: true));

    try {
      // Step 1: upload file
      try {
        final uploadTask = storageRef.putFile(
          _selectedFile!,
          SettableMetadata(contentType: contentType),
        );
        taskSnapshot = await uploadTask;
      } catch (e) {
        final details = e.toString();
        _showErrorDetails('Upload failed during file transfer', details);
        return;
      }

      // Step 2: get download URL
      try {
        fileUrl = await taskSnapshot.ref.getDownloadURL();
      } catch (e) {
        final details = e.toString();
        // Attempt to delete partially uploaded file
        try {
          await taskSnapshot.ref.delete();
        } catch (_) {}
        _showErrorDetails('Upload failed while retrieving file URL', details);
        return;
      }

      // Update noteData with fileUrl and commit batch
      batch.set(notesRef, {...noteData, 'fileUrl': fileUrl});
      try {
        await batch.commit();
      } catch (e) {
        final details = e.toString();
        // If Firestore write fails, delete the uploaded file to avoid orphaned storage
        try {
          await taskSnapshot.ref.delete();
        } catch (_) {}
        _showErrorDetails('Upload failed while saving metadata', details);
        return;
      }

      _showSnackBar('Note uploaded successfully!');
      _resetSelection();
      // Close upload screen and return success to caller so UI can navigate or refresh
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _showErrorDetails(String message, String details) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Details',
          onPressed: () {
            showDialog(
              context: context,
              builder:
                  (ctx) => AlertDialog(
                    title: Text('Error details'),
                    content: SizedBox(
                      width: double.maxFinite,
                      child: SingleChildScrollView(
                        child: SelectableText(details),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: details));
                          Navigator.of(ctx).pop();
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Copied details to clipboard'),
                            ),
                          );
                        },
                        child: const Text('Copy'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
            );
          },
        ),
      ),
    );
  }

  void _resetSelection() {
    setState(() {
      _selectedFile = null;
      _fileName = null;
      _titleController.clear();
      _descController.clear();
      _tags.clear();
      _tagController.clear();
      _visibility = 'public';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Upload Note',
          style: AppTextStyles.heading(
            context,
          ).copyWith(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Select Files Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.upload_file, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Select Files',
                          style: AppTextStyles.heading(
                            context,
                          ).copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Upload PDFs or images',
                      style: AppTextStyles.subtitle(context),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _pickFile,
                      child: Container(
                        height: 100,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.divider),
                          borderRadius: BorderRadius.circular(12),
                          color:
                              Theme.of(context).brightness == Brightness.dark
                                  ? AppColors.darkInputBackground
                                  : AppColors.muted,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.cloud_upload,
                                size: 32,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _fileName ?? 'Tap to upload files',
                                style: AppTextStyles.subtitle(context).copyWith(
                                  color:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? AppColors.primary
                                          : null,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Supports PDF, JPG, PNG',
                                style: AppTextStyles.subtitle(context).copyWith(
                                  fontSize: 12,
                                  color:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? AppColors.darkMutedForeground
                                          : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            // Note Details Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.description, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Note Details',
                          style: AppTextStyles.heading(
                            context,
                          ).copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _titleController,
                      style: AppTextStyles.input(context).copyWith(
                        color:
                            Theme.of(context).brightness == Brightness.dark
                                ? AppColors.primary
                                : null,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Title *',
                        labelStyle: AppTextStyles.label(context).copyWith(
                          color:
                              Theme.of(context).brightness == Brightness.dark
                                  ? AppColors.primary
                                  : null,
                        ),
                        hintStyle: AppTextStyles.subtitle(context).copyWith(
                          color:
                              Theme.of(context).brightness == Brightness.dark
                                  ? AppColors.darkMutedForeground
                                  : AppColors.subtitle,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? AppColors.darkInputBackground
                                : AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descController,
                      style: AppTextStyles.input(context).copyWith(
                        color:
                            Theme.of(context).brightness == Brightness.dark
                                ? AppColors.primary
                                : null,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Description',
                        labelStyle: AppTextStyles.label(context).copyWith(
                          color:
                              Theme.of(context).brightness == Brightness.dark
                                  ? AppColors.primary
                                  : null,
                        ),
                        hintStyle: AppTextStyles.subtitle(context).copyWith(
                          color:
                              Theme.of(context).brightness == Brightness.dark
                                  ? AppColors.darkMutedForeground
                                  : AppColors.subtitle,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? AppColors.darkInputBackground
                                : AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            // Tags Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.tag, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Tags',
                          style: AppTextStyles.heading(
                            context,
                          ).copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _tagController,
                            style: AppTextStyles.input(context).copyWith(
                              color:
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppColors.primary
                                      : null,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Add tag...',
                              labelStyle: AppTextStyles.label(context).copyWith(
                                color:
                                    Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppColors.primary
                                        : null,
                              ),
                              hintStyle: AppTextStyles.subtitle(
                                context,
                              ).copyWith(
                                color:
                                    Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppColors.darkMutedForeground
                                        : AppColors.subtitle,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              filled: true,
                              fillColor:
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppColors.darkInputBackground
                                      : AppColors.muted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            final tag = _tagController.text.trim();
                            if (tag.isNotEmpty && !_tags.contains(tag)) {
                              setState(() => _tags.add(tag));
                              _tagController.clear();
                            }
                          },
                          child: const Icon(Icons.add, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_tags.isNotEmpty) ...[
                      Text(
                        'Added Tags',
                        style: AppTextStyles.label(
                          context,
                        ).copyWith(fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ..._tags.map(
                            (tag) => Chip(
                              label: Text(
                                tag,
                                style: AppTextStyles.subtitle(
                                  context,
                                ).copyWith(color: Colors.white),
                              ),
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              onDeleted: () {
                                setState(() => _tags.remove(tag));
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      'Popular Tags',
                      style: AppTextStyles.label(
                        context,
                      ).copyWith(fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ..._popularTags
                            .where((tag) => !_tags.contains(tag))
                            .map(
                              (tag) => GestureDetector(
                                onTap: () {
                                  setState(() => _tags.add(tag));
                                },
                                child: Chip(
                                  label: Text(
                                    tag,
                                    style: AppTextStyles.subtitle(
                                      context,
                                    ).copyWith(
                                      color:
                                          Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? AppColors.primary
                                              : AppColors.primary,
                                    ),
                                  ),
                                  backgroundColor:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? AppColors.darkInputBackground
                                          : AppColors.muted,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            // Sharing Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Icon(Icons.share, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      'Sharing',
                      style: AppTextStyles.heading(
                        context,
                      ).copyWith(fontSize: 14),
                    ),
                    const Spacer(),
                    Text('Public', style: AppTextStyles.subtitle(context)),
                    Switch(
                      value: _visibility == 'public',
                      activeColor: AppColors.primary,
                      onChanged: (val) {
                        setState(
                          () => _visibility = val ? 'public' : 'private',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed:
                    _isUploading
                        ? null
                        : () async {
                          await _uploadNote();
                        },
                child:
                    _isUploading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Builder(
                          builder:
                              (context) => Text(
                                'Upload Notes',
                                style: AppTextStyles.button(
                                  context,
                                ).copyWith(color: Colors.white),
                              ),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

