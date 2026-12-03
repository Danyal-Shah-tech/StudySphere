import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class RewardsTab extends StatelessWidget {
  final bool isDark;
  final int points;
  final List<String> badges;
  final bool isMobile;
  final double screenHeight;

  const RewardsTab({
    super.key,
    required this.isDark,
    required this.points,
    required this.badges,
    required this.isMobile,
    required this.screenHeight,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isDark ? AppColors.darkCard : AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your Rewards', style: AppTextStyles.heading(context)),
            SizedBox(height: screenHeight * 0.015),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children:
                  badges.isEmpty
                      ? [
                        Chip(
                          avatar: Icon(Icons.military_tech, color: Colors.grey),
                          label: Text('No badges yet'),
                          backgroundColor: Colors.grey.withOpacity(0.08),
                        ),
                      ]
                      : badges
                          .map(
                            (b) => Chip(
                              avatar: Icon(
                                Icons.military_tech,
                                color: Colors.amber,
                              ),
                              label: Text(b.replaceAll(RegExp(r'_|-'), ' ')),
                              backgroundColor: Colors.amber.withOpacity(0.15),
                              elevation: 2,
                            ),
                          )
                          .toList(),
            ),
            SizedBox(height: screenHeight * 0.03),
            Text('How to earn points:', style: AppTextStyles.subtitle(context)),
            SizedBox(height: screenHeight * 0.01),
            Text(
              '• Use AI tools (quizzes, summaries, chatbot): +10 pts',
              style: AppTextStyles.subtitle(context),
            ),
            Text(
              '• Upload notes: +5 pts',
              style: AppTextStyles.subtitle(context),
            ),
            Text(
              '• Share notes: +3 pts',
              style: AppTextStyles.subtitle(context),
            ),
            SizedBox(height: screenHeight * 0.03),
            Text(
              'Total Points: $points',
              style: AppTextStyles.heading(context),
            ),
          ],
        ),
      ),
    );
  }
}

