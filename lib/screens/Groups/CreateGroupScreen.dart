import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class CreateGroupScreen extends StatefulWidget {
  final User user;
  const CreateGroupScreen({super.key, required this.user});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _subjectCtrl = TextEditingController(
    text: "General",
  );
  bool _isLoading = false;
  File? _groupImage;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<void> _pickImage() async {
    try {
      final pickedImage = await ImagePicker().pickImage(
        source: ImageSource.gallery,
      );
      if (pickedImage != null) {
        setState(() {
          _groupImage = File(pickedImage.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to pick image: $e")));
      }
    }
  }

  void _removeImage() {
    setState(() {
      _groupImage = null;
    });
  }

  Future<void> _createGroup() async {
    final name = _nameCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final subject = _subjectCtrl.text.trim();
    final uid = widget.user.uid;

    if (name.isEmpty || desc.isEmpty || subject.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String imageUrl = "";
      if (_groupImage != null) {
        final ref = _storage
            .ref()
            .child("group_images")
            .child("${DateTime.now().millisecondsSinceEpoch}.jpg");
        await ref.putFile(_groupImage!);
        imageUrl = await ref.getDownloadURL();
      }

      final docRef = await _firestore.collection("groups").add({
        'name': name,
        'description': desc,
        'subject': subject,
        'image': imageUrl,
        'lastMessage': 'Group created',
        'lastTimestamp': FieldValue.serverTimestamp(),
        'members': [uid],
        'memberCount': 1,
        'leader': uid, // creator becomes leader/admin
        'admins': [uid], // maintain admins list
        'createdAt': FieldValue.serverTimestamp(),
      });

      await docRef.update({'id': docRef.id});

      if (!mounted) return;

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Group created successfully!")),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _subjectCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final bgColor = colorScheme.surface;
    final surfaceColor = colorScheme.surface;
    final primary = colorScheme.primary;
    final onPrimary = colorScheme.onPrimary;
    final errorColor = colorScheme.error;
    final iconColor = textTheme.bodyLarge?.color ?? Colors.black;
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: iconColor),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Text(
                    "Create Group",
                    style: AppTextStyles.heading(
                      context,
                    ).copyWith(fontWeight: FontWeight.bold, color: iconColor),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Icon(Icons.info_outline, color: primary),
                  const SizedBox(width: 8),
                  Text(
                    "Basic Information",
                    style: AppTextStyles.label(
                      context,
                    ).copyWith(fontWeight: FontWeight.bold, color: iconColor),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                "Tell us about your study group",
                style: AppTextStyles.subtitle(
                  context,
                ).copyWith(color: iconColor.withOpacity(0.6), fontSize: 14),
              ),
              const SizedBox(height: 20),
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 45,
                        backgroundColor: primary.withOpacity(0.2),
                        backgroundImage:
                            _groupImage != null
                                ? FileImage(_groupImage!)
                                : null,
                        child:
                            _groupImage == null
                                ? Text(
                                  "G",
                                  style: AppTextStyles.heading(
                                    context,
                                  ).copyWith(
                                    fontSize: 32,
                                    color: onPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                                : null,
                      ),
                      Positioned(
                        bottom: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.camera_alt,
                            size: 18,
                            color: onPrimary,
                          ),
                        ),
                      ),
                      if (_groupImage != null)
                        Positioned(
                          top: -8,
                          right: -8,
                          child: GestureDetector(
                            onTap: _removeImage,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: errorColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 3,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.close,
                                size: 18,
                                color: onPrimary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  "Group Photo",
                  style: AppTextStyles.label(
                    context,
                  ).copyWith(fontWeight: FontWeight.bold, color: iconColor),
                ),
              ),
              const SizedBox(height: 2),
              Center(
                child: Text(
                  "Add a photo to make your group more recognizable",
                  style: AppTextStyles.subtitle(
                    context,
                  ).copyWith(color: iconColor.withOpacity(0.6), fontSize: 12),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  label: Text(
                    "Group Name *",
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(color: iconColor),
                  ),
                  hintText: "e.g., Calculus Study Squad",
                  hintStyle: textTheme.bodySmall?.copyWith(
                    color: iconColor.withOpacity(0.5),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: surfaceColor,
                ),
                style: textTheme.bodyLarge?.copyWith(color: iconColor),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  label: Text(
                    "Description *",
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(color: iconColor),
                  ),
                  hintText: "Describe what your group is about...",
                  hintStyle: textTheme.bodySmall?.copyWith(
                    color: iconColor.withOpacity(0.5),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: surfaceColor,
                ),
                style: textTheme.bodyLarge?.copyWith(color: iconColor),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _subjectCtrl,
                decoration: InputDecoration(
                  label: Text(
                    "Subject *",
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(color: iconColor),
                  ),
                  hintText: "e.g. Math, Science, English, etc.",
                  prefixIcon: Icon(Icons.category, color: primary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: surfaceColor,
                ),
                style: textTheme.bodyLarge?.copyWith(color: iconColor),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Subject is required";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _createGroup,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child:
                      _isLoading
                          ? CircularProgressIndicator(color: onPrimary)
                          : Text(
                            "Create",
                            style: AppTextStyles.button(context).copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: onPrimary,
                            ),
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

