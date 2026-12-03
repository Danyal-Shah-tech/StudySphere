import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart'; // For timestamp formatting
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class ChatScreen extends StatefulWidget {
  final String initialContext;
  const ChatScreen({super.key, this.initialContext = ''});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _chatHistory = [];
  bool _isLoading = false;
  String _error = '';
  ChatService? _service;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initService();
    _loadChatHistory();
    if (widget.initialContext.isNotEmpty) {
      _addMessage(
        'System',
        'Based on your recent summary: ${widget.initialContext.substring(0, 100)}...',
        DateTime.now(),
      );
    }
  }

  Future<void> _initService() async {
    try {
      await dotenv.load(fileName: 'key.env');
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        setState(() => _error = 'Gemini API key not found in key.env');
        return;
      }
      _service = ChatService(apiKey);
    } catch (e) {
      setState(() => _error = 'Failed to initialize service: $e');
    }
  }

  Future<void> _loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('chat_history') ?? [];
    setState(() {
      _chatHistory.clear();
      _chatHistory.addAll(
        history.map((msgStr) {
          try {
            final msg = msgStr.split('||');
            return {
              'role': msg[0],
              'text': msg[1],
              'timestamp': msg.length > 2 ? msg[2] : DateTime.now().toString(),
            };
          } catch (_) {
            return {
              'role': 'User',
              'text': msgStr,
              'timestamp': DateTime.now().toString(),
            };
          }
        }),
      );
    });
    // After loading history, ensure the list scrolls to the bottom so the last message
    // is visible above the input field. If the controller isn't ready yet, retry once
    // after a short delay.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        try {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        } catch (_) {}
      } else {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            try {
              _scrollController.jumpTo(
                _scrollController.position.maxScrollExtent,
              );
            } catch (_) {}
          }
        });
      }
    });
  }

  Future<void> _saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history =
        _chatHistory
            .map((msg) => '${msg['role']}||${msg['text']}||${msg['timestamp']}')
            .toList();
    await prefs.setStringList('chat_history', history);
  }

  Future<void> _clearChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('chat_history');
    setState(() {
      _chatHistory.clear();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Chat history cleared')));
  }

  void _addMessage(String role, String text, DateTime timestamp) {
    setState(() {
      _chatHistory.add({
        'role': role,
        'text': text,
        'timestamp': timestamp.toString(),
      });
    });
    _saveChatHistory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  void _sendMessage() async {
    if (_controller.text.isEmpty) {
      setState(() => _error = 'Please enter a question');
      return;
    }

    final now = DateTime.now();
    _addMessage('User', _controller.text, now);
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      if (_service == null) {
        setState(() => _error = 'Service not initialized');
        return;
      }
      final response = await _service!.askQuestion(
        _controller.text,
        widget.initialContext,
      );
      _addMessage('Assistant', response, DateTime.now());
    } catch (e) {
      setState(() => _error = e.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_error), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
      _controller.clear();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.textTheme.bodyLarge?.color),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Clear chat history',
            icon: Icon(
              Icons.delete_outline,
              color: theme.textTheme.bodyLarge?.color,
            ),
            onPressed:
                _chatHistory.isEmpty
                    ? null
                    : () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder:
                            (ctx) => AlertDialog(
                              title: const Text('Clear chat history'),
                              content: const Text(
                                'Are you sure you want to clear the chat history? This cannot be undone.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  child: const Text('Clear'),
                                ),
                              ],
                            ),
                      );
                      if (confirmed == true) {
                        await _clearChatHistory();
                      }
                    },
          ),
        ],
        title: Text(
          'AI Study Assistant',
          style: AppTextStyles.heading(context).copyWith(
            color: theme.textTheme.bodyLarge?.color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Container(
        color: isDark ? AppColors.darkBackground : AppColors.background,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12.0),
                itemCount: _chatHistory.length,
                itemBuilder: (context, index) {
                  final msg = _chatHistory[index];
                  final isUser = msg['role'] == 'User';
                  DateTime? timestamp;
                  try {
                    timestamp = DateTime.parse(msg['timestamp']);
                  } catch (_) {
                    timestamp = DateTime.now();
                  }
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Align(
                      alignment:
                          isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment:
                            isUser
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                isUser
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start,
                            children: [
                              if (!isUser)
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      isDark
                                          ? AppColors.darkAccent
                                          : AppColors.secondary,
                                  child: Icon(
                                    Icons.smart_toy,
                                    color:
                                        isDark
                                            ? AppColors.darkForeground
                                            : Colors.white,
                                    size: 22,
                                  ),
                                ),
                              if (isUser)
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.primary,
                                  child: Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Text(
                                isUser ? 'You' : 'Bot',
                                style: AppTextStyles.label(context).copyWith(
                                  color:
                                      isUser
                                          ? AppColors.primary
                                          : (isDark
                                              ? AppColors.darkAccent
                                              : AppColors.secondary),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.all(14.0),
                            decoration: BoxDecoration(
                              color:
                                  isUser
                                      ? (isDark
                                          ? AppColors.primary.withOpacity(0.7)
                                          : AppColors.primary.withOpacity(0.1))
                                      : (isDark
                                          ? AppColors.darkCard
                                          : AppColors.card),
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                color:
                                    isUser
                                        ? AppColors.primary.withOpacity(0.3)
                                        : (isDark
                                            ? AppColors.darkAccent.withOpacity(
                                              0.3,
                                            )
                                            : AppColors.secondary),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      isUser
                                          ? AppColors.primary.withOpacity(0.08)
                                          : (isDark
                                              ? AppColors.darkAccent
                                                  .withOpacity(0.08)
                                              : AppColors.secondary.withOpacity(
                                                0.08,
                                              )),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child:
                                isUser
                                    ? Text(
                                      msg['text'],
                                      style: AppTextStyles.button(
                                        context,
                                      ).copyWith(
                                        fontSize: 16,
                                        color:
                                            isDark
                                                ? AppColors.darkForeground
                                                : AppColors.foreground,
                                      ),
                                    )
                                    : MarkdownBody(
                                      data: msg['text'],
                                      styleSheet: MarkdownStyleSheet(
                                        p: AppTextStyles.input(
                                          context,
                                        ).copyWith(
                                          fontSize: 16,
                                          color:
                                              isDark
                                                  ? AppColors.darkForeground
                                                  : AppColors.foreground,
                                        ),
                                        strong: AppTextStyles.input(
                                          context,
                                        ).copyWith(fontWeight: FontWeight.bold),
                                        em: AppTextStyles.input(
                                          context,
                                        ).copyWith(fontStyle: FontStyle.italic),
                                      ),
                                    ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('hh:mm a').format(timestamp),
                            style: AppTextStyles.muted(
                              context,
                            ).copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: EdgeInsets.all(
                      MediaQuery.of(context).size.width < 400 ? 8.0 : 12.0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            maxLines: null,
                            textInputAction: TextInputAction.send,
                            style: AppTextStyles.input(context).copyWith(
                              color:
                                  isDark
                                      ? AppColors.darkForeground
                                      : AppColors.foreground,
                              fontSize:
                                  MediaQuery.of(context).size.width < 400
                                      ? 14
                                      : 16,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Ask your study question',
                              hintStyle: AppTextStyles.subtitle(
                                context,
                              ).copyWith(
                                fontSize:
                                    MediaQuery.of(context).size.width < 400
                                        ? 13
                                        : 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(25.0),
                                borderSide: BorderSide(color: AppColors.input),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(25.0),
                                borderSide: BorderSide(color: AppColors.input),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(25.0),
                                borderSide: BorderSide(
                                  color: AppColors.primary,
                                ),
                              ),
                              filled: true,
                              fillColor:
                                  isDark ? AppColors.darkCard : AppColors.card,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal:
                                    MediaQuery.of(context).size.width < 400
                                        ? 16
                                        : 20,
                                vertical:
                                    MediaQuery.of(context).size.width < 400
                                        ? 12
                                        : 15,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  Icons.send,
                                  color: AppColors.primary,
                                  size:
                                      MediaQuery.of(context).size.width < 400
                                          ? 20
                                          : 24,
                                ),
                                onPressed: _isLoading ? null : _sendMessage,
                              ),
                            ),
                            onSubmitted: (_) {
                              if (!_isLoading) {
                                _sendMessage();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isLoading)
                    LinearProgressIndicator(color: AppColors.primary),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Error: $_error',
                        style: AppTextStyles.error(context),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatService {
  late final GenerativeModel _model;

  ChatService(String apiKey) {
    _model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);
  }

  Future<String> askQuestion(String question, String context) async {
    try {
      final isContextRelated =
          question.toLowerCase().contains('this') ||
          question.toLowerCase().contains('explain more') ||
          question.toLowerCase().contains('tell me more');

      final promptText =
          isContextRelated && context.isNotEmpty
              ? 'You are a student study assistant. Using this context: "$context", answer the question: "$question" with a concise explanation, an example if applicable, and a study tip for students (e.g., review notes daily, use flashcards).'
              : 'You are a student study assistant. Answer the question: "$question" with a concise explanation, an example if applicable, and a study tip for students (e.g., review notes daily, use flashcards).';

      final content = Content.text(promptText);
      final response = await _model.generateContent([content]);
      return response.text ?? 'Error: No answer generated';
    } catch (e) {
      throw Exception('Failed to answer: $e');
    }
  }
}

