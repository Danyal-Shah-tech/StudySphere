//

// With Tags

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/User/ThemeProvider.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';

class FeedbackPage extends StatefulWidget {
  final User? user;
  const FeedbackPage({super.key, required this.user});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  int _rating = 0;
  final TextEditingController _suggestionController = TextEditingController();
  bool _isSubmitting = false;
  final List<String> _selectedTags = [];
  final List<String> _availableTags = [
    'UI/UX',
    'Features',
    'Performance',
    'Bugs',
    'Content',
    'Other',
  ];

  Future<void> _submitFeedback() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a star rating')),
      );
      return;
    }

    if (_suggestionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a suggestion')),
      );
      return;
    }

    if (_selectedTags.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one tag')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      await FirebaseFirestore.instance.collection('feedback').add({
        'userId': user.uid,
        'userEmail': user.email ?? '',
        'rating': _rating,
        'suggestion': _suggestionController.text.trim(),
        'tags': _selectedTags,
        'timestamp': FieldValue.serverTimestamp(),
        'adminResponse': null,
        'status': 'pending', // Add status field as pending
      });

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) {
            final theme = Theme.of(context);
            final isDark = theme.brightness == Brightness.dark;
            return AlertDialog(
              backgroundColor:
                  isDark ? theme.colorScheme.surface : Colors.white,
              title: Text(
                'Success',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              content: Text(
                'Your feedback has been submitted successfully!',
                style: theme.textTheme.bodyMedium,
              ),
              actions: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                  ),
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder:
                            (context) => DashboardPage1(user: widget.user!),
                      ),
                      (route) => false,
                    );
                  },
                  child: Text(
                    'OK',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting feedback: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _suggestionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final theme = Theme.of(context);

    InputBorder mainOutline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColors.primary, width: 1.5),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onPrimary),
          onPressed: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => DashboardPage1(user: widget.user!),
              ),
              (route) => false,
            );
          },
          tooltip: 'Back',
        ),
        title: Text(
          'Feedback',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onPrimary,
          ),
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          Builder(
            builder: (context) {
              return IconButton(
                icon: Icon(
                  Icons.forum_rounded,
                  color: theme.colorScheme.onPrimary,
                ),
                tooltip: 'View All Responses',
                onPressed: () async {
                  final snapshot =
                      await FirebaseFirestore.instance
                          .collection('feedback')
                          .where('userId', isEqualTo: widget.user?.uid)
                          .orderBy('timestamp', descending: true)
                          .get();
                  final docs = snapshot.docs;
                  final responses =
                      docs.where((doc) {
                        final data = doc.data();
                        final adminResponse = data['adminResponse'] as String?;
                        return adminResponse != null &&
                            adminResponse.isNotEmpty;
                      }).toList();
                  showModalBottomSheet(
                    context: context,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(18),
                      ),
                    ),
                    backgroundColor: theme.colorScheme.surface,
                    builder: (context) {
                      if (responses.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'No admin responses yet.',
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.all(18),
                        itemCount: responses.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (context, idx) {
                          final data = responses[idx].data();
                          final adminResponse =
                              data['adminResponse'] as String?;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your Feedback:',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text('Rating: ${data['rating'] ?? '-'}'),
                              const SizedBox(height: 2),
                              Text('Suggestion: ${data['suggestion'] ?? ''}'),
                              const SizedBox(height: 2),
                              if ((data['tags'] as List<dynamic>? ?? [])
                                  .isNotEmpty)
                                Wrap(
                                  spacing: 6,
                                  children:
                                      (data['tags'] as List<dynamic>)
                                          .map(
                                            (tag) => Chip(
                                              label: Text(tag.toString()),
                                            ),
                                          )
                                          .toList(),
                                ),
                              const SizedBox(height: 12),
                              Text(
                                'Admin Response:',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.success,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                adminResponse ?? '',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
      body: Container(
        color: isDarkMode ? AppColors.darkBackground : AppColors.background,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 24.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ...existing code...
                Text(
                  'Rate Your Experience',
                  style: AppTextStyles.heading(
                    context,
                  ).copyWith(color: AppColors.primary, fontSize: 22),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        index < _rating ? Icons.star : Icons.star_border,
                        color: AppColors.primary,
                        size: 30,
                      ),
                      onPressed: () {
                        setState(() => _rating = index + 1);
                      },
                    );
                  }),
                ),
                const SizedBox(height: 18),
                Text(
                  'Feedback Category',
                  style: AppTextStyles.heading(
                    context,
                  ).copyWith(color: AppColors.primary, fontSize: 22),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children:
                      _availableTags.map((tag) {
                        final isSelected = _selectedTags.contains(tag);
                        return ChoiceChip(
                          label: Text(
                            tag,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color:
                                  isSelected
                                      ? AppColors.primaryForeground
                                      : AppColors.primary,
                              fontWeight: FontWeight.w500,
                              fontSize: 16,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          backgroundColor:
                              isDarkMode ? AppColors.darkCard : AppColors.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color:
                                  isSelected
                                      ? AppColors.primary
                                      : AppColors.primary.withOpacity(0.5),
                              width: 1.5,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          elevation: isSelected ? 4 : 0,
                          pressElevation: 8,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedTags.add(tag);
                              } else {
                                _selectedTags.remove(tag);
                              }
                            });
                          },
                        );
                      }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your Suggestions',
                  style: AppTextStyles.heading(
                    context,
                  ).copyWith(color: AppColors.primary, fontSize: 22),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _suggestionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Enter your suggestions for improvement',
                    labelStyle: AppTextStyles.label(
                      context,
                    ).copyWith(color: AppColors.primary),
                    border: mainOutline,
                    enabledBorder: mainOutline,
                    focusedBorder: mainOutline.copyWith(
                      borderSide: BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    hintText: 'What can we do to improve Study Sphere?',
                    hintStyle: AppTextStyles.muted(context).copyWith(
                      color:
                          isDarkMode
                              ? AppColors.darkMutedForeground
                              : AppColors.subtitle,
                    ),
                    filled: true,
                    fillColor: isDarkMode ? AppColors.darkCard : AppColors.card,
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                const SizedBox(height: 18),
                _isSubmitting
                    ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                    : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      onPressed: _submitFeedback,
                      child: Text(
                        'Submit Feedback',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


