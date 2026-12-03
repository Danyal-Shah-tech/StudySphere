import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
// import 'package:study_sphere_1/widgets/SummaryRecentCard.dart';

class SummaryRecentList extends StatelessWidget {
  final List<Map<String, String>> recentSummaries;
  final String Function(String) getCategory;
  final String Function(String) getLengthLabel;
  final String Function(int) getDateString;
  const SummaryRecentList({
    super.key,
    required this.recentSummaries,
    required this.getCategory,
    required this.getLengthLabel,
    required this.getDateString,
  });

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 500;
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? 8 : 24, vertical: 16),
      itemCount: recentSummaries.length,
      itemBuilder: (context, index) {
        final item = recentSummaries[index];
        // Support both Map<String, String> and Map<String, dynamic>
        String getField(String key) {
          final v = item[key];
          return v?.toString() ?? '';
        }

        final subject =
            getField('subject').isNotEmpty ? getField('subject') : 'No Subject';
        final summary = getField('summary');
        final category = getCategory(subject);
        final lengthValue = getField('length');
        String lengthLabel = 'custom';
        if (lengthValue == '50') {
          lengthLabel = 'short';
        } else if (lengthValue == '100') {
          lengthLabel = 'medium';
        } else if (lengthValue == '200') {
          lengthLabel = 'long';
        }
        final date = getDateString(index);
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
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
                    Icon(
                      Icons.check_circle,
                      color: Theme.of(context).primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      date,
                      style: AppTextStyles.subtitle(
                        context,
                      ).copyWith(fontSize: 12, color: Colors.grey[700]),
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
                          style: AppTextStyles.subtitle(
                            context,
                          ).copyWith(fontSize: 12),
                        ),
                        backgroundColor:
                            Theme.of(context).colorScheme.surfaceContainerHighest,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Chip(
                      label: Text(
                        lengthLabel,
                        style: AppTextStyles.subtitle(
                          context,
                        ).copyWith(fontSize: 12, color: Colors.white),
                      ),
                      backgroundColor: Theme.of(
                        context,
                      ).primaryColor.withOpacity(0.8),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.copy,
                            color: AppColors.primary,
                          ),
                          tooltip: 'Copy summary',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: summary));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Summary copied to clipboard!'),
                              ),
                            );
                          },
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, color: Colors.grey),
                          itemBuilder:
                              (context) => [
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                                const PopupMenuItem(
                                  value: 'share',
                                  child: Text('Share'),
                                ),
                              ],
                          onSelected: (value) {
                            if (value == 'delete') {
                              showDialog(
                                context: context,
                                builder:
                                    (ctx) => AlertDialog(
                                      title: const Text('Delete Summary'),
                                      content: const Text(
                                        'Are you sure you want to delete this summary?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed:
                                              () => Navigator.of(ctx).pop(),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(ctx).pop();
                                            recentSummaries.removeAt(index);
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Summary deleted',
                                                ),
                                              ),
                                            );
                                          },
                                          child: Text(
                                            'Delete',
                                            style: AppTextStyles.button(
                                              context,
                                            ).copyWith(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    ),
                              );
                            } else if (value == 'share') {
                              Share.share(summary, subject: subject);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    summary,
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

