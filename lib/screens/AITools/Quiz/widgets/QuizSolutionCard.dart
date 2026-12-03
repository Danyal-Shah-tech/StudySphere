import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/providers/User/QuizProvider.dart';

class QuizSolutionCard extends StatelessWidget {
  final QuizQuestion question;
  final int questionNumber;
  final int? selectedAnswerIndex;
  final bool isCorrect;

  const QuizSolutionCard({
    required this.question,
    required this.questionNumber,
    required this.selectedAnswerIndex,
    required this.isCorrect,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color:
              isCorrect
                  ? AppColors.success.withOpacity(0.3)
                  : AppColors.error.withOpacity(0.3),
          width: 1,
        ),
      ),
      color: isDark ? AppColors.darkCard : AppColors.card,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question header with status
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        isCorrect
                            ? AppColors.success.withOpacity(0.2)
                            : AppColors.error.withOpacity(0.2),
                  ),
                  child: Center(
                    child: Icon(
                      isCorrect ? Icons.check : Icons.close,
                      color: isCorrect ? AppColors.success : AppColors.error,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Question $questionNumber',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color:
                              isDark
                                  ? AppColors.darkMutedForeground
                                  : AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isCorrect ? 'Correct' : 'Incorrect',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color:
                              isCorrect ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Question text
            Text(
              question.question,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkForeground : AppColors.foreground,
              ),
            ),
            const SizedBox(height: 16),
            // Options
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: question.options.length,
              itemBuilder: (context, index) {
                final option = question.options[index];
                final isCorrectOption = index == question.correctIndex;
                final isUserAnswer =
                    selectedAnswerIndex != null && index == selectedAnswerIndex;

                Color backgroundColor;
                Color borderColor;
                Color textColor;

                if (isCorrectOption) {
                  // Correct answer
                  backgroundColor = AppColors.success.withOpacity(0.1);
                  borderColor = AppColors.success;
                  textColor =
                      isDark ? AppColors.darkForeground : AppColors.foreground;
                } else if (isUserAnswer && !isCorrect) {
                  // Wrong answer selected by user
                  backgroundColor = AppColors.error.withOpacity(0.1);
                  borderColor = AppColors.error;
                  textColor =
                      isDark ? AppColors.darkForeground : AppColors.foreground;
                } else {
                  // Not selected or not relevant
                  backgroundColor =
                      isDark
                          ? AppColors.darkMuted.withOpacity(0.3)
                          : AppColors.muted.withOpacity(0.5);
                  borderColor =
                      isDark ? AppColors.darkBorder : AppColors.border;
                  textColor =
                      isDark
                          ? AppColors.darkMutedForeground
                          : AppColors.mutedForeground;
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: backgroundColor,
                      border: Border.all(color: borderColor, width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            option,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: textColor,
                              fontWeight:
                                  isCorrectOption ||
                                          (isUserAnswer && !isCorrect)
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isCorrectOption)
                          Icon(
                            Icons.check_circle,
                            color: AppColors.success,
                            size: 20,
                          )
                        else if (isUserAnswer && !isCorrect)
                          Icon(Icons.cancel, color: AppColors.error, size: 20),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            // Status info
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color:
                    isDark
                        ? AppColors.darkMuted.withOpacity(0.5)
                        : AppColors.muted.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    isCorrect ? Icons.info : Icons.lightbulb_outline,
                    size: 16,
                    color: isDark ? AppColors.darkSubtitle : AppColors.subtitle,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isCorrect
                          ? 'You answered this question correctly!'
                          : 'Check the correct answer highlighted in green.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            isDark
                                ? AppColors.darkSubtitle
                                : AppColors.subtitle,
                      ),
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


