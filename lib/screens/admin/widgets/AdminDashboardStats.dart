import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/providers/Admin/AdminUserProvider.dart';
import 'package:study_sphere_1/providers/Admin/AdminFeedbackProvider.dart';
import 'package:study_sphere_1/providers/Admin/AdminReportedNotesProvider.dart';
import 'package:study_sphere_1/screens/admin/AdminFeedbackScreen.dart';
import 'package:study_sphere_1/screens/admin/AdminReportedNotesScreen.dart';

class AdminDashboardStats extends StatelessWidget {
  const AdminDashboardStats({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    double maxCardWidth = 250;
    double aspectRatio = 1.2;
    if (screenWidth >= 900) {
      maxCardWidth = 220;
      aspectRatio = 1.4;
    } else if (screenWidth >= 600) {
      maxCardWidth = 260;
      aspectRatio = 1.3;
    } else if (screenWidth >= 400) {
      maxCardWidth = 320;
      aspectRatio = 1.1;
    }

    final userProvider = Provider.of<AdminUserProvider>(context);
    final feedbackProvider = Provider.of<AdminFeedbackProvider>(context);
    final notesProvider = Provider.of<AdminReportedNotesProvider>(context);

    final totalUsers = userProvider.users.length;
    // Compute new users in the last 7 days (best-effort using formatted joined string)
    int newUsers = 0;
    final now = DateTime.now();
    for (final u in userProvider.users) {
      final joinedStr = u.joined;
      if (joinedStr.isEmpty) continue;
      try {
        // Expecting format 'd/M/yyyy' or 'dd/MM/yyyy'
        final parts = joinedStr.split('/');
        if (parts.length == 3) {
          final day = int.tryParse(parts[0]) ?? 0;
          final month = int.tryParse(parts[1]) ?? 0;
          final year = int.tryParse(parts[2]) ?? 0;
          if (year > 0 && month > 0 && day > 0) {
            final joinedDate = DateTime(year, month, day);
            final diff = now.difference(joinedDate).inDays;
            if (diff >= 0 && diff <= 7) newUsers++;
          }
        }
      } catch (_) {
        // ignore parse errors and skip
      }
    }
    final pendingFeedback = feedbackProvider.pendingFeedbackCount;
    final reportedNotes = notesProvider.notes.length;

    return GridView(
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: maxCardWidth,
        mainAxisSpacing: 12,
        crossAxisSpacing: 8,
        childAspectRatio: aspectRatio,
      ),
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _StatCard(
          title: 'Total Users',
          value: totalUsers.toString(),
          icon: Icons.people,
          isDark: isDark,
        ),
        // New Users (last 7 days)
        _StatCard(
          title: 'New Users',
          value: newUsers.toString(),
          icon: Icons.person_add,
          isDark: isDark,
        ),
        // Make Pending Feedback tappable
        InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminFeedbackScreen()),
            );
          },
          child: _StatCard(
            title: 'Pending Feedback',
            value: pendingFeedback.toString(),
            icon: Icons.feedback,
            isDark: isDark,
          ),
        ),
        // Make Reported Notes tappable
        InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminReportedNotesScreen(),
              ),
            );
          },
          child: _StatCard(
            title: 'Reports',
            value: reportedNotes.toString(),
            icon: Icons.flag,
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool isDark;
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark ? AppColors.darkCard : AppColors.card;
    final textColor = isDark ? AppColors.darkForeground : AppColors.foreground;
    final subtitleColor =
        isDark ? AppColors.darkMutedForeground : AppColors.mutedForeground;

    // map title to a highlight color for the icon circle
    Color iconBgColor;
    switch (title) {
      case 'Total Users':
        iconBgColor = Colors.blue.shade100;
        break;
      case 'New Users':
        iconBgColor = Colors.green.shade100;
        break;
      case 'Reports':
        iconBgColor = Colors.red.shade100;
        break;
      case 'Pending Feedback':
        iconBgColor = Colors.orange.shade100;
        break;
      default:
        iconBgColor = Colors.blueGrey.shade50;
    }

    Color iconColor;
    switch (title) {
      case 'Total Users':
        iconColor = Colors.blue.shade700;
        break;
      case 'New Users':
        iconColor = Colors.green.shade700;
        break;
      case 'Reports':
        iconColor = Colors.red.shade700;
        break;
      case 'Pending Feedback':
        iconColor = Colors.orange.shade800;
        break;
      default:
        iconColor = AppColors.primary;
    }

    return Card(
      color: cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(child: Icon(icon, color: iconColor, size: 20)),
            ),
            const SizedBox(height: 8),
            Flexible(
              fit: FlexFit.loose,
              child: Text(
                value,
                style: AppTextStyles.heading(context).copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  color: textColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: AppTextStyles.muted(
                context,
              ).copyWith(color: subtitleColor, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}


