import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';

class ProfilePage extends StatefulWidget {
  final User user;
  const ProfilePage({super.key, required this.user});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _dobController;
  late final TextEditingController _bioController;
  late final TextEditingController _customFieldOfInterestController;
  late final TextEditingController _customQualificationLevelController;

  String? _profileImageUrl;
  File? _selectedProfileImage;
  DateTime? _selectedDob;
  String? _selectedFieldOfInterest;
  String? _selectedQualificationLevel;
  String? _selectedRank;

  int? _points;
  int? _badges;

  // ignore: unused_field
  bool _isProfileImageLoading = false;
  bool _isSaving = false;

  final List<String> _fieldOfInterestOptions = [
    'Computer Science',
    'Engineering',
    'Business',
    'Art',
    'Science',
    'Mathematics',
    'Other',
  ];

  final List<String> _qualificationLevelOptions = [
    'High School',
    'Associate Degree',
    'Bachelor\'s Degree',
    'Master\'s Degree',
    'PhD',
    'Other',
  ];

  final List<String> _rankOptions = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Expert',
  ];

  Timer? _debounceTimer;
  final _dateFormat = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(
      text: widget.user.displayName ?? '',
    );
    _emailController = TextEditingController(text: widget.user.email ?? '');
    _dobController = TextEditingController();
    _bioController = TextEditingController();
    _customFieldOfInterestController = TextEditingController();
    _customQualificationLevelController = TextEditingController();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    setState(() => _isProfileImageLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedProfileUrl = prefs.getString('profile_image_url');
      final cachedDob = prefs.getString('dob');
      final cachedRank = prefs.getString('rank');
      final cachedBio = prefs.getString('bio');
      final cachedPoints = prefs.getInt('points');
      final cachedBadges = prefs.getInt('badges');

      setState(() {
        _profileImageUrl = cachedProfileUrl;
        _points = cachedPoints;
        _badges = cachedBadges;
        if (cachedDob != null) {
          _selectedDob = DateTime.tryParse(cachedDob);
          _dobController.text =
              _selectedDob != null ? _dateFormat.format(_selectedDob!) : '';
        }
        _selectedRank = cachedRank;
        _bioController.text = cachedBio ?? '';
      });

      final doc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(widget.user.uid)
              .get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _selectedFieldOfInterest = data['fieldOfInterest'] as String?;
          _selectedQualificationLevel = data['qualificationLevel'] as String?;
          _selectedRank = data['rank'] as String? ?? cachedRank;
          _bioController.text = data['bio'] as String? ?? cachedBio ?? '';
          _profileImageUrl =
              data['photoURL'] as String? ??
              cachedProfileUrl ??
              widget.user.photoURL;

          if (_selectedFieldOfInterest != null &&
              !_fieldOfInterestOptions.contains(_selectedFieldOfInterest)) {
            _customFieldOfInterestController.text = _selectedFieldOfInterest!;
            _selectedFieldOfInterest = 'Other';
          }
          if (_selectedQualificationLevel != null &&
              !_qualificationLevelOptions.contains(
                _selectedQualificationLevel,
              )) {
            _customQualificationLevelController.text =
                _selectedQualificationLevel!;
            _selectedQualificationLevel = 'Other';
          }
          if (data['dob'] != null) {
            _selectedDob = (data['dob'] as Timestamp).toDate();
            _dobController.text = _dateFormat.format(_selectedDob!);
          }
          // Handle points field (int or list)
          final pointsRaw = data['points'];
          if (pointsRaw is int) {
            _points = pointsRaw;
          } else if (pointsRaw is List) {
            _points = pointsRaw.length;
          } else {
            _points = 0;
          }

          // Handle badges field (int or list)
          final badgesRaw = data['badges'];
          if (badgesRaw is int) {
            _badges = badgesRaw;
          } else if (badgesRaw is List) {
            _badges = badgesRaw.length;
          } else {
            _badges = 0;
          }
        });

        await prefs.setString('profile_image_url', _profileImageUrl ?? '');
        await prefs.setString('dob', _selectedDob?.toIso8601String() ?? '');
        await prefs.setString('rank', _selectedRank ?? '');
        await prefs.setString('bio', _bioController.text);
        await prefs.setInt('points', _points ?? 0);
        await prefs.setInt('badges', _badges ?? 0);
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading profile: $e')));
      }
    } finally {
      if (context.mounted) setState(() => _isProfileImageLoading = false);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _bioController.dispose();
    _customFieldOfInterestController.dispose();
    _customQualificationLevelController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    try {
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('No image selected')));
        }
        return;
      }

      final file = File(pickedFile.path);
      final sizeInBytes = await file.length();
      if (sizeInBytes > 5 * 1024 * 1024) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image size exceeds 5MB limit')),
          );
        }
        return;
      }

      final compressedFile = await FlutterImageCompress.compressAndGetFile(
        file.path,
        '${file.path}_compressed.jpg',
        quality: 85,
      );

      setState(() {
        _selectedProfileImage =
            compressedFile != null ? File(compressedFile.path) : file;
      });
    } catch (e) {
      debugPrint('Error picking profile image: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting profile image: $e')),
        );
      }
    }
  }

  Future<String?> _uploadImage() async {
    if (_selectedProfileImage == null) {
      return _profileImageUrl;
    }
    final connectivityResult = await Connectivity().checkConnectivity();
    if (!context.mounted) return null;
    if (connectivityResult == ConnectivityResult.none) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No internet connection')));
      return null;
    }
    setState(() => _isProfileImageLoading = true);
    try {
      final path = 'profile_images/${widget.user.uid}/profile.jpg';
      final storageRef = FirebaseStorage.instance.ref().child(path);
      final metadata = SettableMetadata(contentType: 'image/jpeg');
      final uploadTask = storageRef.putFile(_selectedProfileImage!, metadata);
      final snapshot = await uploadTask;
      final url = await snapshot.ref.getDownloadURL();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_image_url', url);
      setState(() {
        _profileImageUrl = '$url?${DateTime.now().millisecondsSinceEpoch}';
        _selectedProfileImage = null;
      });
      return url;
    } catch (e) {
      debugPrint('Error uploading profile image: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload profile image: $e')),
        );
      }
      return null;
    } finally {
      if (context.mounted) setState(() => _isProfileImageLoading = false);
    }
  }

  Future<void> _removeImage() async {
    setState(() => _isProfileImageLoading = true);
    try {
      final path = 'profile_images/${widget.user.uid}/profile.jpg';
      final storageRef = FirebaseStorage.instance.ref().child(path);
      await storageRef.delete();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set({'photoURL': null}, SetOptions(merge: true));
      await widget.user.updatePhotoURL(null);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_image_url', '');
      await _loadProfileData(); // Reload profile data only on success
      // Refresh provider so shared UI displays updated profile immediately
      try {
        Provider.of<AppDataProvider>(context, listen: false).fetchAllData();
      } catch (e) {
        debugPrint('Failed to refresh AppDataProvider after image removal: $e');
      }
      setState(() {
        _selectedProfileImage = null;
        _profileImageUrl = null;
      });
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile image removed')));
      }
    } catch (e) {
      debugPrint('Error removing profile image: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to remove profile image: $e')),
        );
      }
    } finally {
      if (context.mounted) setState(() => _isProfileImageLoading = false);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDob ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.background,
              surface: AppColors.card,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDob) {
      setState(() {
        _selectedDob = picked;
        _dobController.text = _dateFormat.format(picked);
      });
    }
  }

  Future<void> _updateProfile() async {
    if (_usernameController.text.trim().isEmpty) {
      return;
    }
    if (_bioController.text.length > 200) {
      return;
    }

    final fieldOfInterestValue =
        (_selectedFieldOfInterest == 'Other' &&
                _customFieldOfInterestController.text.trim().isNotEmpty)
            ? _customFieldOfInterestController.text.trim()
            : _selectedFieldOfInterest;

    final qualificationLevelValue =
        (_selectedQualificationLevel == 'Other' &&
                _customQualificationLevelController.text.trim().isNotEmpty)
            ? _customQualificationLevelController.text.trim()
            : _selectedQualificationLevel;

    if (fieldOfInterestValue == null || fieldOfInterestValue.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select or enter field of interest'),
          ),
        );
      }
      return;
    }
    if (qualificationLevelValue == null || qualificationLevelValue.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select or enter qualification level'),
          ),
        );
      }
      return;
    }
    if (_selectedDob == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select your date of birth')),
        );
      }
      return;
    }
    if (_selectedRank == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select your rank')),
        );
      }
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final newProfileUrl = await _uploadImage();

      if (_usernameController.text != widget.user.displayName) {
        await widget.user.updateDisplayName(_usernameController.text);
      }
      if (newProfileUrl != null && newProfileUrl != widget.user.photoURL) {
        await widget.user.updatePhotoURL(newProfileUrl);
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set({
            'displayName': _usernameController.text,
            'email': widget.user.email,
            'fieldOfInterest': fieldOfInterestValue,
            'qualificationLevel': qualificationLevelValue,
            'dob': Timestamp.fromDate(_selectedDob!),
            'rank': _selectedRank,
            'bio': _bioController.text.trim(),
            'photoURL':
                newProfileUrl ?? _profileImageUrl ?? widget.user.photoURL,
          }, SetOptions(merge: true));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('dob', _selectedDob!.toIso8601String());
      await prefs.setString('rank', _selectedRank!);
      await prefs.setString('bio', _bioController.text.trim());
      await prefs.setInt('points', _points ?? 0);
      await prefs.setInt('badges', _badges ?? 0);

      await widget.user.reload();
      final updatedUser = FirebaseAuth.instance.currentUser;
      if (context.mounted) {
        setState(() {
          _profileImageUrl =
              newProfileUrl ?? _profileImageUrl ?? updatedUser?.photoURL;
        });
        // Refresh AppDataProvider so other UI (drawer, header) shows updated info
        try {
          Provider.of<AppDataProvider>(context, listen: false).fetchAllData();
        } catch (e) {
          debugPrint(
            'Failed to refresh AppDataProvider after profile update: $e',
          );
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
      }
    } catch (e) {
      debugPrint('Error updating profile: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error updating profile: $e')));
      }
    } finally {
      if (context.mounted) {
        setState(() => _isSaving = false);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardPage1(user: widget.user),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkCard : AppColors.card,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? AppColors.darkForeground : Colors.black,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: Text('Profile', style: AppTextStyles.heading(context)),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              icon: Icon(Icons.save),
              label: Text('Save'),
              onPressed: _isSaving ? null : _updateProfile,
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 600;
          return SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 12 : 32,
                vertical: 16,
              ),
              child: Column(
                children: [
                  Card(
                    color: isDark ? AppColors.darkCard : AppColors.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 2,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: isMobile ? 16 : 32,
                      ),
                      child: Column(
                        children: [
                          Center(
                            child: Column(
                              children: [
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    GestureDetector(
                                      onTap: _pickImage,
                                      child: CircleAvatar(
                                        radius: 56,
                                        backgroundImage:
                                            _selectedProfileImage != null
                                                ? FileImage(
                                                  _selectedProfileImage!,
                                                )
                                                : _profileImageUrl != null
                                                ? NetworkImage(
                                                  _profileImageUrl!,
                                                )
                                                : null,
                                        backgroundColor:
                                            isDark
                                                ? AppColors.darkMuted
                                                : AppColors.muted,
                                        child:
                                            (_selectedProfileImage == null &&
                                                    _profileImageUrl == null)
                                                ? Icon(
                                                  Icons.person,
                                                  size: 56,
                                                  color:
                                                      isDark
                                                          ? AppColors
                                                              .darkForeground
                                                          : Colors.white,
                                                )
                                                : null,
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 4,
                                      right: 4,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: Icon(
                                              Icons.edit,
                                              color: AppColors.primary,
                                            ),
                                            onPressed: _pickImage,
                                            tooltip: 'Change Profile Picture',
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.delete,
                                              color: Colors.red,
                                            ),
                                            onPressed: _removeImage,
                                            tooltip: 'Delete Profile Picture',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 16),
                                SizedBox(
                                  width: 300,
                                  child: TextFormField(
                                    controller: _usernameController,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.heading(context),
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      hintText: 'Enter your name',
                                    ),
                                    onFieldSubmitted: (val) async {
                                      await widget.user.updateDisplayName(val);
                                      setState(() {});
                                    },
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  _emailController.text,
                                  style: AppTextStyles.subtitle(context),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  Card(
                    color: isDark ? AppColors.darkCard : AppColors.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 1,
                    child: Padding(
                      padding: EdgeInsets.all(isMobile ? 16 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'About Me',
                            style: AppTextStyles.heading(context),
                          ),
                          SizedBox(height: 10),
                          Text('Bio', style: AppTextStyles.label(context)),
                          SizedBox(height: 6),
                          Container(
                            decoration: BoxDecoration(
                              color:
                                  isDark
                                      ? AppColors.darkMuted
                                      : AppColors.muted,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: TextField(
                              controller: _bioController,
                              maxLines: 3,
                              style: AppTextStyles.subtitle(context),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.all(12),
                              ),
                            ),
                          ),
                          SizedBox(height: 18),
                          Text(
                            'Date of Birth',
                            style: AppTextStyles.label(context),
                          ),
                          SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => _selectDate(context),
                            child: AbsorbPointer(
                              child: TextFormField(
                                controller: _dobController,
                                style: AppTextStyles.subtitle(context),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor:
                                      isDark
                                          ? AppColors.darkMuted
                                          : AppColors.muted,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding: EdgeInsets.all(12),
                                  suffixIcon: Icon(
                                    Icons.calendar_today,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 18),
                          Text('Interest', style: AppTextStyles.label(context)),
                          SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _selectedFieldOfInterest,
                            items:
                                _fieldOfInterestOptions
                                    .map(
                                      (f) => DropdownMenuItem(
                                        value: f,
                                        child: Text(
                                          f,
                                          style: AppTextStyles.subtitle(
                                            context,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (val) => setState(
                                  () => _selectedFieldOfInterest = val,
                                ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor:
                                  isDark
                                      ? AppColors.darkMuted
                                      : AppColors.muted,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: EdgeInsets.all(12),
                            ),
                          ),
                          SizedBox(height: 18),
                          Text('Degree', style: AppTextStyles.label(context)),
                          SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _selectedQualificationLevel,
                            items:
                                _qualificationLevelOptions
                                    .map(
                                      (m) => DropdownMenuItem(
                                        value: m,
                                        child: Text(
                                          m,
                                          style: AppTextStyles.subtitle(
                                            context,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (val) => setState(
                                  () => _selectedQualificationLevel = val,
                                ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor:
                                  isDark
                                      ? AppColors.darkMuted
                                      : AppColors.muted,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: EdgeInsets.all(12),
                            ),
                          ),
                          SizedBox(height: 18),
                          Text(
                            'Skill Level',
                            style: AppTextStyles.label(context),
                          ),
                          SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value:
                                _rankOptions.contains(_selectedRank)
                                    ? _selectedRank
                                    : null,
                            items:
                                _rankOptions
                                    .map(
                                      (y) => DropdownMenuItem(
                                        value: y,
                                        child: Text(
                                          y,
                                          style: AppTextStyles.subtitle(
                                            context,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (val) =>
                                    setState(() => _selectedRank = val ?? ''),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor:
                                  isDark
                                      ? AppColors.darkMuted
                                      : AppColors.muted,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: EdgeInsets.all(12),
                            ),
                          ),
                          SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                icon: Icon(Icons.close),
                                label: Text('Cancel'),
                                style: TextButton.styleFrom(
                                  foregroundColor:
                                      isDark
                                          ? AppColors.darkForeground
                                          : Colors.black,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => Navigator.pop(context),
                              ),
                              SizedBox(width: 12),
                              ElevatedButton.icon(
                                icon: Icon(Icons.save),
                                label: Text('Save Changes'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: _isSaving ? null : _updateProfile,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}


