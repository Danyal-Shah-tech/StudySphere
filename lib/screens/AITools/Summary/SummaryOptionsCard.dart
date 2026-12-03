import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class SummaryOptionsCard extends StatelessWidget {
  final int maxWords;
  final ValueChanged<int?> onMaxWordsChanged;
  const SummaryOptionsCard({
    super.key,
    required this.maxWords,
    required this.onMaxWordsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Summary Options',
                  style: AppTextStyles.heading(context).copyWith(fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: maxWords,
              style: AppTextStyles.input(context).copyWith(
                color:
                    Theme.of(context).brightness == Brightness.dark
                        ? AppColors.primary
                        : null,
              ),
              decoration: InputDecoration(
                labelText: 'Summary Length',
                labelStyle: AppTextStyles.label(context).copyWith(
                  color:
                      Theme.of(context).brightness == Brightness.dark
                          ? AppColors.primary
                          : null,
                ),
                fillColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkInputBackground
                        : AppColors.muted,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              items: const [
                DropdownMenuItem(value: 50, child: Text('Short (1 paragraph)')),
                DropdownMenuItem(
                  value: 100,
                  child: Text('Medium (1-2 paragraphs)'),
                ),
                DropdownMenuItem(
                  value: 200,
                  child: Text('Long (3+ paragraphs)'),
                ),
              ],
              onChanged: onMaxWordsChanged,
            ),
          ],
        ),
      ),
    );
  }
}

