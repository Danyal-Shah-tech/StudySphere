import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/User/QuizProvider.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import '../../../utils/AppConstants.dart';
import 'widgets/QuizSolutionCard.dart';

class TakeQuizScreen extends StatelessWidget {
  const TakeQuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<QuizProvider>(
      builder: (context, quiz, child) {
        final theme = Theme.of(context);
        if (quiz.quizFinished) {
          int correct = 0;
          quiz.userAnswers.forEach((i, ans) {
            if (quiz.questions[i].correctIndex == ans) correct++;
          });
          // --- Update user progress in Firestore (only once per completion) ---
          final user = FirebaseAuth.instance.currentUser;
          if (user != null && !quiz.progressUpdated) {
            // Defer the state update to after the build phase
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final userId = user.uid;
              // Only update quiz count and points, not study minutes (session tracker handles time)
              FirebaseFirestore.instance.collection('users').doc(userId).set({
                'quizzesTaken': FieldValue.increment(1),
                'points': FieldValue.increment(10), // overall points
                'aiPoints': FieldValue.increment(10), // AI tools points
              }, SetOptions(merge: true));
              // Optionally, refresh Provider data if available
              try {
                final appDataProvider = Provider.of<AppDataProvider>(
                  context,
                  listen: false,
                );
                appDataProvider.fetchAllData();
              } catch (_) {}
              quiz.progressUpdated = true;
            });
          }
          return Scaffold(
            appBar: AppBar(
              title: Text(
                'Quiz Results',
                style: AppTextStyles.heading(context),
              ),
            ),
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Score Card
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withOpacity(0.8),
                          AppColors.secondary.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Quiz Completed!',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.2),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$correct',
                                  style: theme.textTheme.displaySmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'of ${quiz.questions.length}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Percentage and performance
                        Text(
                          '${((correct / quiz.questions.length) * 100).toStringAsFixed(0)}%',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getPerformanceMessage(
                            correct,
                            quiz.questions.length,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Review heading
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Text(
                      'Review Answers',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  // Solutions list
                  ...List.generate(quiz.questions.length, (index) {
                    final question = quiz.questions[index];
                    final selectedAnswer = quiz.userAnswers[index];
                    final isCorrect = selectedAnswer == question.correctIndex;

                    return QuizSolutionCard(
                      question: question,
                      questionNumber: index + 1,
                      selectedAnswerIndex: selectedAnswer,
                      isCorrect: isCorrect,
                    );
                  }),
                  const SizedBox(height: 16),
                  // Action buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            quiz.resetQuiz();
                            Navigator.of(context).pop();
                          },
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Back to Quiz Generator'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
        if (quiz.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (quiz.questions.isEmpty) {
          return Scaffold(
            appBar: AppBar(
              title: Text('Quiz', style: AppTextStyles.heading(context)),
            ),
            body: const Center(child: Text('No quiz loaded.')),
          );
        }
        final q = quiz.questions[quiz.currentIndex];
        return Scaffold(
          appBar: AppBar(
            title: Text('Quiz', style: AppTextStyles.heading(context)),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Center(
                  child: Text(
                    'Time: ${quiz.timeLeft}s',
                    style: AppTextStyles.subtitle(context),
                  ),
                ),
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(
                    value: (quiz.currentIndex + 1) / quiz.questions.length,
                    color: theme.primaryColor,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Question ${quiz.currentIndex + 1} of ${quiz.questions.length}',
                    style: AppTextStyles.subtitle(context),
                  ),
                  SizedBox(height: 12),
                  Text(q.question, style: AppTextStyles.heading(context)),
                  SizedBox(height: 20),
                  ...List.generate(
                    q.options.length,
                    (i) => RadioListTile<int>(
                      value: i,
                      groupValue: quiz.userAnswers[quiz.currentIndex],
                      onChanged: (val) {
                        if (val != null) quiz.answerCurrent(val);
                      },
                      title: Text(q.options[i]),
                      activeColor: theme.primaryColor,
                    ),
                  ),
                  SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child:
                              quiz.currentIndex > 0
                                  ? OutlinedButton(
                                    onPressed: quiz.prevQuestion,
                                    child: Text('Previous'),
                                  )
                                  : const SizedBox.shrink(),
                        ),
                      ),
                      Expanded(child: Center(child: const SizedBox.shrink())),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child:
                              quiz.currentIndex < quiz.questions.length - 1
                                  ? ElevatedButton(
                                    onPressed:
                                        quiz.userAnswers.containsKey(
                                              quiz.currentIndex,
                                            )
                                            ? quiz.nextQuestion
                                            : null,
                                    child: Text('Next'),
                                  )
                                  : ElevatedButton(
                                    onPressed:
                                        quiz.userAnswers.containsKey(
                                              quiz.currentIndex,
                                            )
                                            ? quiz.finishQuiz
                                            : null,
                                    child: Text('Submit'),
                                  ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _getPerformanceMessage(int correct, int total) {
    final percentage = (correct / total) * 100;
    if (percentage == 100) {
      return 'Perfect Score! 🎉';
    } else if (percentage >= 80) {
      return 'Excellent Work! 🌟';
    } else if (percentage >= 60) {
      return 'Good Job! 👍';
    } else if (percentage >= 40) {
      return 'Keep Practicing! 💪';
    } else {
      return 'Review and Try Again! 📚';
    }
  }
}


