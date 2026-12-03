import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class QuizInputCard extends StatelessWidget {
  final TextEditingController controller;
  final String? fileName;
  final bool isLoading;
  final VoidCallback onPickFile;
  final VoidCallback? onRemoveFile;
  final VoidCallback onGenerateQuiz;
  final bool serviceInitialized;
  final String? error;
  final String selectedDifficulty;
  final void Function(String?) onDifficultyChanged;
  final int selectedNumQuestions;
  final void Function(int?) onNumQuestionsChanged;

  const QuizInputCard({
    required this.controller,
    required this.fileName,
    required this.isLoading,
    required this.onPickFile,
    required this.onRemoveFile,
    required this.onGenerateQuiz,
    required this.serviceInitialized,
    required this.selectedDifficulty,
    required this.onDifficultyChanged,
    required this.selectedNumQuestions,
    required this.onNumQuestionsChanged,
    this.error,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          style: AppTextStyles.input(context).copyWith(
            color:
                theme.brightness == Brightness.dark ? AppColors.primary : null,
          ),
          decoration: InputDecoration(
            labelText:
                'Paste your notes, textbook content, or any study material here...',
            labelStyle: AppTextStyles.label(context).copyWith(
              color:
                  theme.brightness == Brightness.dark
                      ? AppColors.primary
                      : null,
            ),
            hintStyle: AppTextStyles.subtitle(context).copyWith(
              color:
                  theme.brightness == Brightness.dark
                      ? AppColors.darkMutedForeground
                      : AppColors.subtitle,
            ),
            border: OutlineInputBorder(),
            filled: true,
            fillColor:
                theme.brightness == Brightness.dark
                    ? AppColors.darkInputBackground
                    : theme.cardColor,
          ),
          minLines: 4,
          maxLines: 12,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : onPickFile,
                icon:
                    isLoading
                        ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                        : Icon(Icons.upload_file),
                label:
                    fileName == null
                        ? Text(
                          isLoading ? 'Uploading...' : 'Upload File',
                          style: AppTextStyles.subtitle(
                            context,
                          ).copyWith(color: Colors.white),
                        )
                        : Text(
                          fileName!,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: AppTextStyles.subtitle(
                            context,
                          ).copyWith(color: Colors.white),
                        ),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isLoading
                          ? theme.colorScheme.primary.withOpacity(0.6)
                          : (theme.brightness == Brightness.dark
                              ? AppColors.darkInputBackground
                              : theme.colorScheme.primary),
                  foregroundColor:
                      theme.brightness == Brightness.dark
                          ? AppColors.primary
                          : theme.colorScheme.onPrimary,
                ),
              ),
            ),
            if (fileName != null)
              IconButton(
                icon: Icon(Icons.close),
                onPressed: isLoading ? null : onRemoveFile,
              ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Difficulty', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.dividerColor),
                      borderRadius: BorderRadius.circular(5),
                      color:
                          theme.brightness == Brightness.dark
                              ? AppColors.darkInputBackground
                              : AppColors.muted,
                    ),
                    child: DropdownButton<String>(
                      value: selectedDifficulty,
                      isExpanded: true,
                      underline: SizedBox(),
                      style: AppTextStyles.input(context).copyWith(
                        color:
                            theme.brightness == Brightness.dark
                                ? AppColors.primary
                                : null,
                      ),
                      items:
                          ['Easy', 'Medium', 'Hard']
                              .map(
                                (d) =>
                                    DropdownMenuItem(value: d, child: Text(d)),
                              )
                              .toList(),
                      onChanged: isLoading ? null : onDifficultyChanged,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Number of Questions', style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(6),
                color:
                    theme.brightness == Brightness.dark
                        ? AppColors.darkInputBackground
                        : AppColors.muted,
              ),
              child: DropdownButton<int>(
                value: selectedNumQuestions,
                isExpanded: true,
                underline: SizedBox(),
                style: AppTextStyles.input(context).copyWith(
                  color:
                      theme.brightness == Brightness.dark
                          ? AppColors.primary
                          : null,
                ),
                items:
                    [5, 8, 10, 15, 20]
                        .map(
                          (n) => DropdownMenuItem(
                            value: n,
                            child: Text('$n questions'),
                          ),
                        )
                        .toList(),
                onChanged: isLoading ? null : onNumQuestionsChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            icon:
                isLoading
                    ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          theme.brightness == Brightness.dark
                              ? AppColors.primary
                              : theme.colorScheme.onPrimary,
                        ),
                      ),
                    )
                    : Icon(Icons.flash_on, color: theme.colorScheme.primary),
            label: Text(
              isLoading ? 'Generating...' : 'Generate Quiz',
              style: AppTextStyles.button(
                context,
              ).copyWith(color: Colors.white),
            ),
            onPressed:
                (isLoading || !serviceInitialized) ? null : onGenerateQuiz,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isLoading
                      ? theme.colorScheme.primary.withOpacity(0.6)
                      : theme.colorScheme.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.only(top: 20),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (error != null && error!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              '⚠️ $error',
              style: AppTextStyles.error(
                context,
              ).copyWith(color: theme.colorScheme.error, fontSize: 16),
            ),
          ),
      ],
    );
  }
}

