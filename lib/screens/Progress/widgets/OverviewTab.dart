import 'package:hugeicons/hugeicons.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../../utils/AppConstants.dart';
import '../../../providers/User/AppDataProvider.dart';

class OverviewTab extends StatelessWidget {
  final String userId;
  const OverviewTab({required this.userId, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<AppDataProvider>(
      builder: (context, appData, _) {
        if (appData.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final user = appData.user;
        final notes = appData.notes ?? [];
        final int quizzesTaken = user?.toMap()['quizzesTaken'] ?? 0;
        final int studyMinutes = appData.totalStudyMinutes;
        final int notesUploaded = notes.length;

        // Show real recent activity (async, includes notes, quizzes, summaries)
        return FutureBuilder<Map<String, dynamic>>(
          future: Future.wait([
            appData.getRecentActivity(),
            appData.getWeeklyActivity(),
          ]).then(
            (results) => {
              'recentActivity': results[0] as List<String>,
              'weeklyData': results[1] as Map<String, List<int>>,
            },
          ),
          builder: (context, snapshot) {
            final recentActivity =
                snapshot.data?['recentActivity'] as List<String>? ?? [];
            final weeklyData =
                snapshot.data?['weeklyData'] as Map<String, List<int>>?;
            final weeklyMinutes =
                weeklyData?['studyMinutes'] ?? List.filled(7, 0);

            // Prepare bar groups in minutes (last 7 days). The provider returns minutes.
            final int maxDailyMinutes =
                weeklyMinutes.isEmpty
                    ? 60
                    : weeklyMinutes.reduce((a, b) => a > b ? a : b);
            final double barMaxY = (maxDailyMinutes + 10).toDouble();

            final List<BarChartGroupData> barGroups = List.generate(
              weeklyMinutes.length,
              (i) => BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: weeklyMinutes[i].toDouble(),
                    color: AppColors.primary,
                  ),
                ],
              ),
            );

            Widget bottomLabelForIndex(double value, int totalDays) {
              final now = DateTime.now();
              final day = DateTime(
                now.year,
                now.month,
                now.day,
              ).subtract(Duration(days: totalDays - 1 - value.toInt()));
              const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
              final idx = (day.weekday - 1) % 7;
              return Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  weekdayLetters[idx],
                  style: TextStyle(color: AppColors.primary),
                ),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StatCard(
                        hugeIcon: HugeIcons.strokeRoundedQuiz03,
                        label: 'Quizzes',
                        value: quizzesTaken.toString(),
                        color: Colors.blueAccent,
                      ),
                      StatCard(
                        hugeIcon: HugeIcons.strokeRoundedBook01,
                        label: 'Notes',
                        value: notesUploaded.toString(),
                        color: Colors.orangeAccent,
                      ),
                      StatCard(
                        hugeIcon: HugeIcons.strokeRoundedTime01,
                        label: 'Minutes',
                        value: studyMinutes.toString(),
                        color: Colors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Weekly Study Progress (Minutes)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AspectRatio(
                    aspectRatio: 1.7,
                    child: Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: barMaxY,
                            barTouchData: BarTouchData(
                              enabled: true,
                              touchTooltipData: BarTouchTooltipData(
                                getTooltipItem: (
                                  group,
                                  groupIndex,
                                  rod,
                                  rodIndex,
                                ) {
                                  final mins =
                                      weeklyMinutes[groupIndex].toString();
                                  return BarTooltipItem(
                                    '$mins min',
                                    const TextStyle(color: Colors.white),
                                  );
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 28,
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget:
                                      (double value, TitleMeta meta) =>
                                          bottomLabelForIndex(
                                            value,
                                            weeklyMinutes.length,
                                          ),
                                ),
                              ),
                              rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: barGroups,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Recent Activity',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: recentActivity.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder:
                          (context, index) => ListTile(
                            leading: HugeIcon(
                              icon: HugeIcons.strokeRoundedCheckmarkCircle01,
                              color: AppColors.primary,
                              size: 24,
                            ),
                            title: Text(recentActivity[index]),
                          ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class StatCard extends StatelessWidget {
  final dynamic hugeIcon;
  final String label;
  final String value;
  final Color color;
  const StatCard({
    required this.hugeIcon,
    required this.label,
    required this.value,
    required this.color,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 90,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.15),
              child: HugeIcon(icon: hugeIcon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(color: color),
            ),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}


