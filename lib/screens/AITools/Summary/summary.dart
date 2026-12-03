import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:intl/intl.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:file_picker/file_picker.dart';
import 'package:study_sphere_1/screens/AITools/Summary/SummaryResultCard.dart';
import 'package:study_sphere_1/screens/AITools/Summary/SummaryInputCard.dart';
import 'package:study_sphere_1/screens/AITools/Summary/SummaryOptionsCard.dart';
import 'package:study_sphere_1/screens/AITools/Summary/SummaryRecentList.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SummarizationService {
  final GenerativeModel _model;

  SummarizationService(String apiKey)
    : _model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);

  static Future<SummarizationService> create() async {
    await dotenv.load(fileName: 'key.env');
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('Gemini API key not found in key.env');
    }
    return SummarizationService(apiKey);
  }

  Future<String?> getCachedSummary(String inputText, int maxWords) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('summary_${inputText.hashCode}_$maxWords');
  }

  Future<void> cacheSummary(
    String inputText,
    String summary,
    int maxWords,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('summary_${inputText.hashCode}_$maxWords', summary);
  }

  Future<String> summarizeText(String inputText, {int maxWords = 50}) async {
    final cached = await getCachedSummary(inputText, maxWords);
    if (cached != null) {
      return cached;
    }

    // Anonymize email addresses
    final anonymizedText = inputText.replaceAll(
      RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b'),
      '[EMAIL]',
    );

    try {
      // Generating summary (removed verbose logs in production)

      final prompt =
          '''Summarize this text in $maxWords words or less, tailored for a student. Keep it clear and concise:

$anonymizedText''';

      final response = await _model.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        print('[Summary] ERROR: Empty response from API');
        throw Exception('Empty response from Gemini API');
      }

      final summary = response.text!;
      await cacheSummary(inputText, summary, maxWords);
      // Summary received and cached

      return summary;
    } catch (e) {
      print('[Summary] ERROR: $e');
      throw Exception('Failed to summarize: $e');
    }
  }
}

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  @override
  void initState() {
    super.initState();
    _initService();
    _loadRecentSummaries();
  }

  // --- Local storage helpers ---
  Future<void> _saveRecentSummaries() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
        _recentSummaries.isEmpty ? '' : jsonEncode(_recentSummaries);
    prefs.setString('recent_summaries', encoded);
  }

  Future<void> _loadRecentSummaries() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('recent_summaries');
    if (data != null && data.isNotEmpty) {
      setState(() {
        final decoded = jsonDecode(data);
        _recentSummaries =
            List<Map<String, dynamic>>.from(
              decoded,
            ).map((e) => e.map((k, v) => MapEntry(k, v.toString()))).toList();
      });
    }
  }

  final TextEditingController _controller = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  String _summary = '';
  bool _isLoading = false;
  bool _isServiceInitializing = true;
  String _error = '';
  int _maxWords = 100;
  SummarizationService? _service;
  String? _fileName;
  String? _fileContent;
  int _tabIndex = 0;
  bool _titleAttempted = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  List<Map<String, String>> _recentSummaries = [];

  Future<void> _initService() async {
    setState(() => _isServiceInitializing = true);
    try {
      _service = await SummarizationService.create();
    } catch (e) {
      print('[Summary] ERROR: Failed to initialize service: $e');
      _error = 'Failed to initialize service: $e';
    } finally {
      setState(() => _isServiceInitializing = false);
    }
  }

  Future<void> _pickFile() async {
    setState(() {
      _fileName = null;
      _fileContent = null;
      _error = '';
    });
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'pdf', 'doc', 'docx'],
      allowMultiple: false,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      String? content;
      try {
        // Check file size (limit to 10MB)
        final fileSizeInMB = (file.size / (1024 * 1024));

        if (fileSizeInMB > 10) {
          print('[Summary File Upload] ERROR: File exceeds 10MB limit');
          setState(() {
            _error =
                'File size exceeds 10MB limit. Please select a smaller file.';
          });
          return;
        }

        // PDF file handling
        if (file.extension == 'pdf') {
          if (file.bytes == null || file.bytes!.isEmpty) {
            print('[Summary File Upload] ERROR: PDF file has no data');
            setState(() {
              _error = 'Failed to read PDF file. Please try again.';
            });
            return;
          }
          try {
            final PdfDocument document = PdfDocument(inputBytes: file.bytes!);
            content = PdfTextExtractor(document).extractText();
            document.dispose();
          } catch (e) {
            print('[Summary File Upload] ERROR: PDF extraction failed: $e');
            setState(() {
              _error = 'Failed to extract text from PDF. Please try again.';
            });
            return;
          }
        }
        // TXT file handling
        else if (file.extension == 'txt') {
          if (file.bytes != null && file.bytes!.isNotEmpty) {
            content = String.fromCharCodes(file.bytes!);
          } else if (file.path != null) {
            final fileFromPath = File(file.path!);
            content = await fileFromPath.readAsString();
          } else {
            print('[Summary File Upload] ERROR: TXT file has no data');
            setState(() {
              _error = 'Failed to read TXT file.';
            });
            return;
          }
          // TXT content loaded
        }
        // DOC/DOCX file handling - Binary files, not supported for text extraction
        else if (file.extension == 'doc' || file.extension == 'docx') {
          print(
            '[Summary File Upload] ERROR: DOC/DOCX files are not supported',
          );
          setState(() {
            _error =
                'DOC/DOCX files are not supported. Please use PDF or TXT files.';
          });
          return;
        }
        // Fallback for unknown file types
        else {
          if (file.bytes != null && file.bytes!.isNotEmpty) {
            content = String.fromCharCodes(file.bytes!);
          } else if (file.path != null) {
            final fileFromPath = File(file.path!);
            content = await fileFromPath.readAsString();
          } else {
            print('[Summary File Upload] ERROR: File has no readable data');
            setState(() {
              _error = 'Failed to read file. No data available.';
            });
            return;
          }
          // Unknown file type content loaded
        }

        // Validate content is not empty
        if (content.isEmpty) {
          print('[Summary File Upload] WARNING: File content is empty');
          setState(() {
            _error = 'File is empty. Please select a file with content.';
          });
          return;
        }

        // Success: Update UI with file content
        setState(() {
          _fileName = file.name;
          _fileContent = content;
          _controller.text = content!;
          _error = '';
        });
      } catch (e) {
        print('[Summary File Upload] ERROR: Unexpected error: $e');
        setState(() {
          _error = 'Failed to upload file: $e';
        });
      }
    } else {
      // File picker cancelled or no file selected
    }
  }

  void _summarize() async {
    if (_subjectController.text.trim().isEmpty) {
      setState(() {
        _error = '';
        _titleAttempted = true;
      });
      return;
    }
    if (_controller.text.isEmpty &&
        (_fileContent == null || _fileContent!.isEmpty)) {
      setState(() => _error = 'Please enter text or upload a document');
      return;
    }
    if (_service == null) {
      setState(() => _error = 'Service not initialized');
      return;
    }
    setState(() {
      _isLoading = true;
      _error = '';
      _summary = '';
    });
    try {
      final inputText =
          _controller.text.isNotEmpty ? _controller.text : (_fileContent ?? '');
      final result = await _service!.summarizeText(
        inputText,
        maxWords: _maxWords,
      );
      final now = DateTime.now().toIso8601String();
      setState(() {
        _summary = result;
        _recentSummaries.insert(0, {
          'summary': result,
          'input': inputText,
          'subject': _subjectController.text,
          'length': _maxWords.toString(),
          'createdAt': now,
        });
      });
      await _saveRecentSummaries();
      // --- Update user progress in Firestore ---
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userId = user.uid;
        FirebaseFirestore.instance.collection('users').doc(userId).update({
          'summariesGenerated': FieldValue.increment(1),
          'points': FieldValue.increment(10), // overall points
          'aiPoints': FieldValue.increment(10), // AI tools points
        });
        // Refresh Provider data if available
        try {
          final appDataProvider = Provider.of<AppDataProvider>(
            context,
            listen: false,
          );
          appDataProvider.fetchAllData();
        } catch (_) {}
        // Log summary generation as recent activity
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('activityLog')
            .add({
              'type': 'summary',
              // Always set a timestamp field for activity tracking
              'timestamp': Timestamp.now(),
              'input': inputText,
              'subject': _subjectController.text,
              'length': _maxWords,
            });
      }
    } catch (e) {
      _error = e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_error), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _subjectController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSmall = MediaQuery.of(context).size.width < 500;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.textTheme.bodyLarge?.color),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'AI Summary Generator',
          style: AppTextStyles.heading(context).copyWith(
            color: theme.textTheme.bodyLarge?.color,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: theme.cardColor,
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tabIndex = 0),
                    child: Container(
                      height: 36,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color:
                            _tabIndex == 0
                                ? theme.colorScheme.secondary.withOpacity(0.15)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Text(
                          'Create Summary',
                          style: AppTextStyles.label(
                            context,
                          ).copyWith(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tabIndex = 1),
                    child: Container(
                      height: 36,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color:
                            _tabIndex == 1
                                ? theme.colorScheme.secondary.withOpacity(0.15)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Text(
                          'Recent (${_recentSummaries.length})',
                          style: AppTextStyles.label(
                            context,
                          ).copyWith(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body:
          _tabIndex == 0
              ? _buildCreateSummary(isSmall)
              : _buildRecentSummaries(isSmall),
    );
  }

  Widget _buildCreateSummary(bool isSmall) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? 8 : 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _subjectController,
            style: AppTextStyles.input(context).copyWith(
              color:
                  theme.brightness == Brightness.dark
                      ? AppColors.primary
                      : null,
            ),
            decoration: InputDecoration(
              label: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Summary Title',
                      style: AppTextStyles.label(context).copyWith(
                        color:
                            theme.brightness == Brightness.dark
                                ? AppColors.primary
                                : null,
                      ),
                    ),
                    TextSpan(
                      text: ' *',
                      style: AppTextStyles.label(context).copyWith(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              hintText: 'e.g., Physics, Chemistry, Biology',
              hintStyle: AppTextStyles.subtitle(context).copyWith(
                color:
                    theme.brightness == Brightness.dark
                        ? AppColors.darkMutedForeground
                        : AppColors.subtitle,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              filled: true,
              fillColor: theme.cardColor,
              errorText:
                  _titleAttempted && _subjectController.text.trim().isEmpty
                      ? 'Title is required'
                      : null,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color:
                      _titleAttempted && _subjectController.text.trim().isEmpty
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                ),
              ),
            ),
            onChanged: (_) {
              if (_titleAttempted) setState(() {});
            },
          ),
          if (_titleAttempted && _subjectController.text.trim().isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 2),
              child: Text(
                'Title is required',
                style: AppTextStyles.error(
                  context,
                ).copyWith(color: theme.colorScheme.error, fontSize: 13),
              ),
            ),
          const SizedBox(height: 18),
          SummaryInputCard(
            controller: _controller,
            fileName: _fileName,
            fileContent: _fileContent,
            onPickFile: _pickFile,
            onRemoveFile: () {
              setState(() {
                _fileName = null;
                _fileContent = null;
                _controller.clear();
              });
            },
          ),
          const SizedBox(height: 18),
          SummaryOptionsCard(
            maxWords: _maxWords,
            onMaxWordsChanged: (val) => setState(() => _maxWords = val!),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    (_isLoading || _isServiceInitializing)
                        ? theme.colorScheme.primary.withOpacity(0.6)
                        : theme.colorScheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon:
                  (_isLoading || _isServiceInitializing)
                      ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.onPrimary,
                          ),
                        ),
                      )
                      : Icon(
                        Icons.flash_on,
                        color: theme.colorScheme.onPrimary,
                      ),
              label: Builder(
                builder:
                    (context) => Text(
                      (_isLoading || _isServiceInitializing)
                          ? 'Generating...'
                          : 'Generate Summary',
                      style: AppTextStyles.button(
                        context,
                      ).copyWith(color: theme.colorScheme.onPrimary),
                    ),
              ),
              onPressed:
                  (_isLoading ||
                          _isServiceInitializing ||
                          _subjectController.text.trim().isEmpty)
                      ? null
                      : () {
                        setState(() {
                          _titleAttempted = true;
                        });
                        _summarize();
                      },
            ),
          ),
          if (_isLoading || _isServiceInitializing)
            const Padding(
              padding: EdgeInsets.only(top: 20),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                '⚠️ $_error',
                style: AppTextStyles.error(
                  context,
                ).copyWith(color: theme.colorScheme.error, fontSize: 16),
              ),
            ),
          if (_summary.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: SummaryResultCard(
                summary: _summary,
                textColor: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentSummaries(bool isSmall) {
    final theme = Theme.of(context);
    final searchedSummaries =
        _searchQuery.isEmpty
            ? _recentSummaries
            : _recentSummaries
                .where(
                  (s) => (s['subject'] ?? '').toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  ),
                )
                .toList();
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isSmall ? 8 : 24,
            vertical: 8,
          ),
          child: TextField(
            controller: _searchController,
            style: AppTextStyles.input(context).copyWith(
              color:
                  theme.brightness == Brightness.dark
                      ? AppColors.primary
                      : null,
            ),
            decoration: InputDecoration(
              labelText: 'Search by Title',
              labelStyle: AppTextStyles.label(context).copyWith(
                color:
                    theme.brightness == Brightness.dark
                        ? AppColors.primary
                        : null,
              ),
              hintText: 'Type to search summaries by title...',
              hintStyle: AppTextStyles.subtitle(context).copyWith(
                color:
                    theme.brightness == Brightness.dark
                        ? AppColors.darkMutedForeground
                        : AppColors.subtitle,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              filled: true,
              fillColor: theme.cardColor,
              prefixIcon: Icon(Icons.search, color: theme.colorScheme.primary),
            ),
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
              });
            },
          ),
        ),
        Expanded(
          child:
              searchedSummaries.isEmpty
                  ? Center(
                    child: Text(
                      'No summaries found for "$_searchQuery"',
                      style: AppTextStyles.subtitle(
                        context,
                      ).copyWith(color: theme.colorScheme.error),
                    ),
                  )
                  : SummaryRecentList(
                    recentSummaries: searchedSummaries,
                    getCategory: _getCategory,
                    getLengthLabel: _getLengthLabel,
                    getDateString: _getDateString,
                  ),
        ),
      ],
    );
  }

  String _getCategory(String subject) {
    // Simple mapping for demo; you can expand this
    final lower = subject.toLowerCase();
    if (lower.contains('physics')) return 'Physics';
    if (lower.contains('chemistry')) return 'Chemistry';
    if (lower.contains('biology')) return 'Biology';
    if (lower.contains('math')) return 'Math';
    return '';
  }

  String _getLengthLabel(String summary) {
    final wordCount = summary.trim().split(RegExp(r'\s+')).length;
    if (wordCount < 60) return 'short';
    if (wordCount < 120) return 'medium';
    return 'long';
  }

  String _getDateString(int index) {
    // Use the createdAt field if available
    if (index < _recentSummaries.length &&
        _recentSummaries[index]['createdAt'] != null) {
      try {
        final dt = DateTime.parse(_recentSummaries[index]['createdAt']!);
        return DateFormat('dd/MM/yyyy').format(dt);
      } catch (_) {}
    }
    return '';
  }
}


