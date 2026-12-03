import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;

  QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  factory QuizQuestion.fromMap(Map<String, dynamic> map) {
    // Defensive parsing for Firestore data
    final question = map['question']?.toString() ?? '';
    final optionsRaw = map['options'];
    List<String> options = [];
    if (optionsRaw is List) {
      options = optionsRaw.map((e) => e.toString()).toList();
    }
    int correctIndex = 0;
    final correctRaw = map['correctIndex'];
    if (correctRaw is int) {
      correctIndex = correctRaw;
    } else if (correctRaw is String) {
      correctIndex = int.tryParse(correctRaw) ?? 0;
    }
    return QuizQuestion(
      question: question,
      options: options,
      correctIndex: correctIndex,
    );
  }
}

class QuizProvider extends ChangeNotifier {
  bool _progressUpdated = false;
  bool get progressUpdated => _progressUpdated;
  set progressUpdated(bool value) {
    _progressUpdated = value;
    notifyListeners();
  }

  List<QuizQuestion> _questions = [];
  int _currentIndex = 0;
  Map<int, int> _userAnswers = {}; // questionIndex -> selectedOption
  bool _isLoading = false;
  bool _isError = false;
  String _errorMessage = '';
  int _timer = 0;
  int _timeLeft = 0;
  bool _quizStarted = false;
  bool _quizFinished = false;

  List<QuizQuestion> get questions => _questions;
  int get currentIndex => _currentIndex;
  Map<int, int> get userAnswers => _userAnswers;
  bool get isLoading => _isLoading;
  bool get isError => _isError;
  String get errorMessage => _errorMessage;
  int get timer => _timer;
  int get timeLeft => _timeLeft;
  bool get quizStarted => _quizStarted;
  bool get quizFinished => _quizFinished;

  void setQuestions(List<QuizQuestion> questions, {int timer = 60}) {
    _questions = questions;
    _currentIndex = 0;
    _userAnswers = {};
    _timer = timer;
    _timeLeft = timer;
    _quizStarted = true;
    _quizFinished = false;
    _isLoading = false;
    _isError = false;
    notifyListeners();
    _progressUpdated = false;
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setError(String message) {
    _isError = true;
    _errorMessage = message;
    _isLoading = false;
    notifyListeners();
  }

  void answerCurrent(int selectedIndex) {
    _userAnswers[_currentIndex] = selectedIndex;
    notifyListeners();
  }

  void nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      _currentIndex++;
      notifyListeners();
    }
  }

  void prevQuestion() {
    if (_currentIndex > 0) {
      _currentIndex--;
      notifyListeners();
    }
  }

  void finishQuiz() async {
    _quizFinished = true;
    _quizStarted = false;
    notifyListeners();

    // Record quiz attempt in Firestore for analytics
    try {
      final user = await getCurrentUser();
      if (user != null) {
        final now = DateTime.now();
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('quizAttempts')
            .add({
              // Always set a date field for activity tracking
              'date': Timestamp.fromDate(now),
              'score': calculateScore(), // Optional: add score if available
            });

        // Increment quizzesTaken in user document for overview tab
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'quizzesTaken': FieldValue.increment(1),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      // Optionally handle error (e.g., log or show message)
    }
  }

  // Helper to get current user (FirebaseAuth)
  Future<dynamic> getCurrentUser() async {
    try {
      // Import inside method to avoid issues if not used elsewhere
      final firebaseAuth = await importFirebaseAuth();
      return firebaseAuth.currentUser;
    } catch (_) {
      return null;
    }
  }

  // Helper to import FirebaseAuth (for web/desktop compatibility)
  Future<dynamic> importFirebaseAuth() async {
    // ignore: import_of_legacy_library_into_null_safe
    return await Future.value(FirebaseAuth.instance);
  }

  // Optional: calculate quiz score
  int calculateScore() {
    int score = 0;
    for (var i = 0; i < _questions.length; i++) {
      if (_userAnswers[i] == _questions[i].correctIndex) {
        score++;
      }
    }
    return score;
  }

  void resetQuiz() {
    _questions = [];
    _currentIndex = 0;
    _userAnswers = {};
    _timer = 0;
    _timeLeft = 0;
    _quizStarted = false;
    _quizFinished = false;
    _isLoading = false;
    _isError = false;
    _errorMessage = '';
    notifyListeners();
    _progressUpdated = false;
  }

  void tick() {
    if (_timeLeft > 0) {
      _timeLeft--;
      notifyListeners();
    } else {
      finishQuiz();
    }
  }
}
