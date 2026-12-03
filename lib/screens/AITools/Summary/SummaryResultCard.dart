import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class SummaryResultCard extends StatelessWidget {
  final String summary;
  final Color? textColor;
  const SummaryResultCard({super.key, required this.summary, this.textColor});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      color: AppColors.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Summary',
              style: AppTextStyles.heading(
                context,
              ).copyWith(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              summary,
              style: AppTextStyles.subtitle(context).copyWith(
                fontSize: 16,
                color:
                    textColor ?? Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

