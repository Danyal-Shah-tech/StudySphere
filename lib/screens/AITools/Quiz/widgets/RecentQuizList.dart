import 'package:flutter/material.dart';

class RecentQuizList extends StatelessWidget {
  final List<RecentQuiz> quizzes;
  final void Function(RecentQuiz quiz)? onRetake;

  const RecentQuizList({required this.quizzes, this.onRetake, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                'Recent Quizzes',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Quick access to your generated quizzes',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          ...quizzes
              .map((quiz) => _QuizCard(quiz: quiz, onRetake: onRetake))
              ,
        ],
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  final RecentQuiz quiz;
  final void Function(RecentQuiz quiz)? onRetake;
  const _QuizCard({required this.quiz, this.onRetake});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.04),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.secondary.withOpacity(0.12),
          child: Icon(Icons.track_changes, color: theme.colorScheme.primary),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                quiz.subject,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
        subtitle: LayoutBuilder(
          builder: (context, constraints) {
            return Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _difficultyColor(
                      quiz.difficulty,
                      context,
                    ).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    quiz.difficulty,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _difficultyColor(quiz.difficulty, context),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              icon: Icon(Icons.play_arrow),
              label: Text('Retake'),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    quiz.retakeCount >= 3
                        ? theme.disabledColor
                        : theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onSecondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                textStyle: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                minimumSize: Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed:
                  (onRetake != null && quiz.retakeCount < 3)
                      ? () => onRetake!(quiz)
                      : null,
            ),
            const SizedBox(height: 4),
            Text(
              'Retakes: ${quiz.retakeCount}/3',
              style: theme.textTheme.bodySmall?.copyWith(
                color:
                    quiz.retakeCount >= 3
                        ? theme.colorScheme.error
                        : theme.colorScheme.secondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _difficultyColor(String difficulty, BuildContext context) {
    switch (difficulty) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Theme.of(context).colorScheme.secondary;
    }
  }
}

class RecentQuiz {
  final String subject;
  final int questionCount;
  final String difficulty;
  final int score;
  final List<dynamic> questions; // You can type this as needed
  int retakeCount;

  RecentQuiz({
    required this.subject,
    required this.questionCount,
    required this.difficulty,
    required this.score,
    required this.questions,
    this.retakeCount = 0,
  });

  Map<String, dynamic> toJson() => {
    'subject': subject,
    'questionCount': questionCount,
    'difficulty': difficulty,
    'score': score,
    'questions': questions,
    'retakeCount': retakeCount,
  };

  factory RecentQuiz.fromJson(Map<String, dynamic> map) => RecentQuiz(
    subject: map['subject'] ?? '',
    questionCount: map['questionCount'] ?? 0,
    difficulty: map['difficulty'] ?? 'medium',
    score: map['score'] ?? 0,
    questions: map['questions'] ?? [],
    retakeCount: map['retakeCount'] ?? 0,
  );
}
