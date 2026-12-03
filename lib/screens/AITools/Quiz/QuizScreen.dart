import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/User/QuizProvider.dart';
import 'widgets/QuizInputCard.dart';
import 'TakeQuizScreen.dart';
import 'widgets/RecentQuizList.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'QuizGenerationService.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class QuizScreen extends StatefulWidget {
  final String? initialText;
  const QuizScreen({super.key, this.initialText});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  // String _estimateDifficulty(int count) {
  //   if (count <= 5) return 'easy';
  //   if (count <= 8) return 'medium';
  //   return 'hard';
  // }

  List<RecentQuiz> _recentQuizzes = [];
  final TextEditingController _textController = TextEditingController();
  String? _fileName;
  String? _fileContent;
  bool _isLoading = false;
  String _error = '';
  Timer? _timer;
  int _timerDuration = 60;
  QuizGenerationService? _quizService;
  String _selectedDifficulty = 'Medium';
  int _selectedNumQuestions = 5;

  @override
  void initState() {
    super.initState();
    _initQuizService();
    _loadRecentQuizzes();
    if (widget.initialText != null) {
      _textController.text = widget.initialText!;
    }
  }

  Future<void> _loadRecentQuizzes() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('recent_quizzes') ?? [];
    if (mounted) {
      setState(() {
        _recentQuizzes = data.map((e) => _recentQuizFromJson(e)).toList();
      });
    }
  }

  Future<void> _saveRecentQuizzes() async {
    final prefs = await SharedPreferences.getInstance();
    final data = _recentQuizzes.map((e) => _recentQuizToJson(e)).toList();
    await prefs.setStringList('recent_quizzes', data);
  }

  String _recentQuizToJson(RecentQuiz quiz) {
    return jsonEncode(quiz.toJson());
  }

  RecentQuiz _recentQuizFromJson(String s) {
    final map = jsonDecode(s);
    return RecentQuiz.fromJson(map);
  }

  Future<void> _initQuizService() async {
    try {
      _quizService = await QuizGenerationService.create();
      setState(() {});
    } catch (e) {
      setState(() {
        _error = 'Failed to initialize quiz service: $e';
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _textController.dispose();
    super.dispose();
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
          print('[File Upload] ERROR: File exceeds 10MB limit');
          setState(() {
            _error =
                'File size exceeds 10MB limit. Please select a smaller file.';
          });
          return;
        }
        // Handle PDF files
        if (file.extension == 'pdf') {
          try {
            final PdfDocument document = PdfDocument(inputBytes: file.bytes!);
            content = PdfTextExtractor(document).extractText();
            document.dispose();
          } catch (e) {
            print('[File Upload] ERROR: PDF extraction failed: $e');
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
            print('[File Upload] ERROR: TXT file has no data');
            setState(() {
              _error = 'Failed to read TXT file.';
            });
            return;
          }
          // TXT content loaded
        }
        // DOC/DOCX file handling - Binary files, not supported for text extraction
        else if (file.extension == 'doc' || file.extension == 'docx') {
          print('[File Upload] ERROR: DOC/DOCX files are not supported');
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
            print('[File Upload] ERROR: File has no readable data');
            setState(() {
              _error = 'Failed to read file. No data available.';
            });
            return;
          }
          // Unknown file type content loaded
        }

        // Validate content is not null and not empty
        if (content.isEmpty) {
          print('[File Upload] WARNING: File content is empty');
          setState(() {
            _error = 'File is empty. Please select a file with content.';
          });
          return;
        }

        // Success: Update UI with file content
        setState(() {
          _fileName = file.name;
          _fileContent = content;
          _textController.text = content!;
          _error = '';
        });
      } catch (e) {
        print('[File Upload] ERROR: Unexpected error: $e');
        setState(() {
          _error = 'Failed to upload file: $e';
        });
      }
    } else {
      // File picker cancelled or no file selected
    }
  }

  Future<void> _startQuiz(BuildContext context) async {
    final quizProvider = Provider.of<QuizProvider>(context, listen: false);
    setState(() {
      _isLoading = true;
      _error = '';
    });
    try {
      final inputText =
          _textController.text.isNotEmpty
              ? _textController.text
              : (_fileContent ?? '');
      if (inputText.isEmpty) {
        setState(() {
          _isLoading = false;
          _error = 'Please enter text or upload a document.';
        });
        quizProvider.setLoading(false);
        return;
      }
      final subject = '';
      final difficulty = _selectedDifficulty.toLowerCase();
      final numQuestions = _selectedNumQuestions;

      // Timer logic unchanged...
      int baseTimePerQuestion;
      switch (difficulty) {
        case 'easy':
          baseTimePerQuestion = 20;
          break;
        case 'medium':
          baseTimePerQuestion = 35;
          break;
        case 'hard':
          baseTimePerQuestion = 50;
          break;
        default:
          baseTimePerQuestion = 30;
      }
      _timerDuration = baseTimePerQuestion * numQuestions;

      if (_quizService == null) {
        setState(() {
          _isLoading = false;
          _error = 'Quiz generation service not initialized.';
        });
        quizProvider.setLoading(false);
        return;
      }

      final output = await _quizService!.generateQuiz(
        inputText: inputText,
        subject: subject,
        difficulty: difficulty,
        numQuestions: numQuestions,
      );
      if (output.isEmpty) {
        throw Exception('No quiz generated.');
      }

      List<dynamic> data = [];
      try {
        String jsonStr = output.trim();
        if (jsonStr.startsWith('```')) {
          jsonStr = jsonStr.replaceAll(RegExp(r'^```[a-zA-Z]*|```'), '').trim();
        }
        final startIdx = jsonStr.indexOf('[');
        final endIdx = jsonStr.lastIndexOf(']');
        if (startIdx != -1 && endIdx != -1 && endIdx > startIdx) {
          jsonStr = jsonStr.substring(startIdx, endIdx + 1);
        }
        jsonStr = jsonStr.replaceAll(RegExp(r',\s*]'), ']');
        data = jsonDecode(jsonStr);
      } catch (e) {
        throw Exception('Failed to parse quiz: $e\nRaw output: $output');
      }
      final questions = <QuizQuestion>[];
      for (final q in data) {
        if (q is Map<String, dynamic> || q is Map) {
          questions.add(
            QuizQuestion(
              question: q['question'] ?? '',
              options: List<String>.from(q['options'] ?? []),
              correctIndex:
                  q['correctIndex'] is int
                      ? q['correctIndex']
                      : int.tryParse(q['correctIndex'].toString()) ?? 0,
            ),
          );
        }
      }
      if (questions.length != numQuestions) {
        throw Exception(
          'AI did not generate the requested number of questions.',
        );
      }
      quizProvider.setQuestions(questions, timer: _timerDuration);
      _timer = Timer.periodic(Duration(seconds: 1), (_) {
        quizProvider.tick();
      });
      // Store recent quiz
      final recent = RecentQuiz(
        subject: subject,
        questionCount: questions.length,
        difficulty: difficulty,
        score: 0,
        questions:
            questions
                .map(
                  (q) => {
                    'question': q.question,
                    'options': q.options,
                    'correctIndex': q.correctIndex,
                  },
                )
                .toList(),
      );
      setState(() {
        _recentQuizzes.insert(0, recent);
        if (_recentQuizzes.length > 5) {
          _recentQuizzes = _recentQuizzes.sublist(0, 5);
        }
      });
      await _saveRecentQuizzes();
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
      quizProvider.setError(_error);
    } finally {
      setState(() {
        _isLoading = false;
      });
      quizProvider.setLoading(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<QuizProvider>(
      builder: (context, quiz, child) {
        final theme = Theme.of(context);
        // Quiz not started: show input UI
        if (!quiz.quizStarted) {
          return Scaffold(
            appBar: AppBar(
              title: Text('AI Quiz Generator'),
              backgroundColor: theme.scaffoldBackgroundColor,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: theme.textTheme.bodyLarge?.color,
                ),
                onPressed: () {
                  // Simply pop back to the previous route (should be AIToolsScreen)
                  Navigator.of(context).pop();
                },
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card-like container for input, matching screenshot
                  Container(
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              color: theme.colorScheme.secondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Generate New Quiz',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Paste your study material and let AI create questions',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        QuizInputCard(
                          controller: _textController,
                          fileName: _fileName,
                          isLoading: _isLoading,
                          onPickFile: _pickFile,
                          onRemoveFile:
                              _isLoading
                                  ? null
                                  : () {
                                    setState(() {
                                      _fileName = null;
                                      _fileContent = null;
                                      _textController.clear();
                                    });
                                  },
                          onGenerateQuiz:
                              (_isLoading || _quizService == null)
                                  ? () {}
                                  : () async {
                                    await _startQuiz(context);
                                    if (context.mounted) {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder:
                                              (context) => TakeQuizScreen(),
                                        ),
                                      );
                                    }
                                  },
                          serviceInitialized: _quizService != null,
                          error: _error.isNotEmpty ? _error : null,
                          selectedDifficulty: _selectedDifficulty,
                          onDifficultyChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedDifficulty = val);
                            }
                          },
                          selectedNumQuestions: _selectedNumQuestions,
                          onNumQuestionsChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedNumQuestions = val);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  // Recent quizzes below input card
                  if (_recentQuizzes.isNotEmpty)
                    RecentQuizList(
                      quizzes: _recentQuizzes,
                      onRetake: (quiz) async {
                        if (quiz.retakeCount >= 3) return;
                        final quizProvider = Provider.of<QuizProvider>(
                          context,
                          listen: false,
                        );
                        final questions =
                            (quiz.questions)
                                .map(
                                  (q) => QuizQuestion(
                                    question: q['question'] ?? '',
                                    options: List<String>.from(
                                      q['options'] ?? [],
                                    ),
                                    correctIndex:
                                        q['correctIndex'] is int
                                            ? q['correctIndex']
                                            : int.tryParse(
                                                  q['correctIndex'].toString(),
                                                ) ??
                                                0,
                                  ),
                                )
                                .toList();
                        int baseTimePerQuestion;
                        switch (quiz.difficulty.toLowerCase()) {
                          case 'easy':
                            baseTimePerQuestion = 20;
                            break;
                          case 'medium':
                            baseTimePerQuestion = 35;
                            break;
                          case 'hard':
                            baseTimePerQuestion = 50;
                            break;
                          default:
                            baseTimePerQuestion = 30;
                        }
                        final timer = baseTimePerQuestion * quiz.questionCount;
                        quizProvider.setQuestions(questions, timer: timer);
                        _timer?.cancel();
                        _timer = Timer.periodic(Duration(seconds: 1), (_) {
                          quizProvider.tick();
                        });
                        setState(() {
                          quiz.retakeCount++;
                        });
                        await _saveRecentQuizzes();
                        if (context.mounted) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => TakeQuizScreen(),
                            ),
                          );
                        }
                      },
                    ),
                ],
              ),
            ),
          );
        }
        // If quiz is started, redirect to TakeQuizScreen (should not happen, but fallback)
        return TakeQuizScreen();
      },
    );
  }
}


