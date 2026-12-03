import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class SummaryRecentCard extends StatelessWidget {
  final String subject;
  final String summary;
  final String category;
  final String lengthLabel;
  final String date;
  const SummaryRecentCard({
    super.key,
    required this.subject,
    required this.summary,
    required this.category,
    required this.lengthLabel,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    subject,
                    style: AppTextStyles.heading(
                      context,
                    ).copyWith(fontSize: 15),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                const SizedBox(width: 4),
                Text(
                  date,
                  style: AppTextStyles.subtitle(
                    context,
                  ).copyWith(fontSize: 13, color: Colors.grey[700]),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (category.isNotEmpty)
                  Chip(
                    label: Text(
                      category,
                      style: AppTextStyles.subtitle(context).copyWith(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: AppColors.muted,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                Chip(
                  label: Text(
                    lengthLabel,
                    style: AppTextStyles.subtitle(context).copyWith(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: AppColors.primary.withOpacity(0.8),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.muted,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(12),
              child: Text(
                summary.length > 80
                    ? '${summary.substring(0, 80)}...'
                    : summary,
                style: AppTextStyles.subtitle(context).copyWith(fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

