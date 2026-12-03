import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class AboutTab extends StatelessWidget {
  final bool isDark;
  final String about;
  final String school;
  final String major;
  final String year;
  final String joined;
  final bool isMobile;
  final double screenHeight;

  const AboutTab({
    super.key,
    required this.isDark,
    required this.about,
    required this.school,
    required this.major,
    required this.year,
    required this.joined,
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
            Text('About Me', style: AppTextStyles.heading(context)),
            SizedBox(height: screenHeight * 0.015),
            Text(about, style: AppTextStyles.subtitle(context)),
            SizedBox(height: screenHeight * 0.02),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Interest:', style: AppTextStyles.label(context)),
                      Text(school, style: AppTextStyles.subtitle(context)),
                      SizedBox(height: screenHeight * 0.015),
                      Text('Skill Level:', style: AppTextStyles.label(context)),
                      Text(year, style: AppTextStyles.subtitle(context)),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Degree:', style: AppTextStyles.label(context)),
                      Text(major, style: AppTextStyles.subtitle(context)),
                      SizedBox(height: screenHeight * 0.015),
                      Text(
                        'Date of Birth:',
                        style: AppTextStyles.label(context),
                      ),
                      Text(joined, style: AppTextStyles.subtitle(context)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

