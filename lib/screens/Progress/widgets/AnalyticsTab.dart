import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../../utils/AppConstants.dart';
import '../../../providers/User/AppDataProvider.dart';

class AnalyticsTab extends StatelessWidget {
  final String userId;
  const AnalyticsTab({required this.userId, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AppDataProvider>(
      builder: (context, appData, _) {
        return FutureBuilder<Map<String, List<int>>>(
          future: appData.getWeeklyActivity(),
          builder: (context, snapshot) {
            if (appData.isLoading ||
                snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data == null) {
              return const Center(child: Text('No analytics data available.'));
            }

            final data = snapshot.data!;
            final List<double> studyMinutes =
                data['studyMinutes']!.map((e) => e.toDouble()).toList();
            final List<double> quizzes =
                data['quizzesTaken']!.map((e) => e.toDouble()).toList();
            final List<double> notesUploaded =
                data['notesUploaded']!.map((e) => e.toDouble()).toList();

            // Ensure we only display the most recent 7 days — slice if provider returns more
            final List<double> studyData =
                studyMinutes.length > 7
                    ? studyMinutes.sublist(studyMinutes.length - 7)
                    : List<double>.from(studyMinutes);
            final List<double> quizData =
                quizzes.length > 7
                    ? quizzes.sublist(quizzes.length - 7)
                    : List<double>.from(quizzes);
            final List<double> notesData =
                notesUploaded.length > 7
                    ? notesUploaded.sublist(notesUploaded.length - 7)
                    : List<double>.from(notesUploaded);

            // Compute dynamic max and interval for Y axes so labels expand with data
            final double studyMax =
                studyData.isEmpty
                    ? 100
                    : (studyData.reduce((a, b) => a > b ? a : b) + 50);
            final double studyInterval =
                (studyMax / 4).clamp(1, double.infinity).ceilToDouble();

            final double quizMax =
                quizData.isEmpty
                    ? 5
                    : (quizData.reduce((a, b) => a > b ? a : b) + 2);
            final double quizInterval =
                (quizMax / 4).clamp(1, double.infinity).ceilToDouble();

            final double notesMax =
                notesData.isEmpty
                    ? 5
                    : (notesData.reduce((a, b) => a > b ? a : b) + 2);
            final double notesInterval =
                (notesMax / 4).clamp(1, double.infinity).ceilToDouble();

            Widget bottomLabelForIndex(double value, int totalDays) {
              final now = DateTime.now();
              final day = DateTime(
                now.year,
                now.month,
                now.day,
              ).subtract(Duration(days: totalDays - 1 - value.toInt()));
              const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
              final idx = (day.weekday - 1) % 7;
              final label = weekdayLetters[idx];
              return Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(label, style: TextStyle(color: AppColors.primary)),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Study Minutes (Last 7 Days)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total study time tracked in minutes',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Study minutes line chart
                  AspectRatio(
                    aspectRatio: 1.7,
                    child: Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: LineChart(
                          LineChartData(
                            minY: 0,
                            maxY: studyMax,
                            lineBarsData: [
                              LineChartBarData(
                                spots: List.generate(
                                  studyData.length,
                                  (i) => FlSpot(i.toDouble(), studyData[i]),
                                ),
                                isCurved: true,
                                color: AppColors.primary,
                                barWidth: 4,
                                dotData: FlDotData(show: true),
                              ),
                            ],
                            titlesData: FlTitlesData(
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 36,
                                  interval: studyInterval,
                                  getTitlesWidget:
                                      (value, meta) => Text(
                                        value.toInt().toString(),
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget:
                                      (value, meta) => bottomLabelForIndex(
                                        value,
                                        studyData.length,
                                      ),
                                ),
                              ),
                              topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Quizzes bar chart
                  Text(
                    'Quizzes Taken (Last 7 Days)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Number of quiz attempts per day',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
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
                            maxY: quizMax,
                            barTouchData: BarTouchData(
                              enabled: true,
                              touchTooltipData: BarTouchTooltipData(
                                getTooltipItem: (
                                  group,
                                  groupIndex,
                                  rod,
                                  rodIndex,
                                ) {
                                  return BarTooltipItem(
                                    '${quizData[groupIndex].toInt()} quiz(zes)',
                                    const TextStyle(color: Colors.white),
                                  );
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 36,
                                  interval: quizInterval,
                                  getTitlesWidget:
                                      (value, meta) => Text(
                                        value.toInt().toString(),
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget:
                                      (value, meta) => bottomLabelForIndex(
                                        value,
                                        quizData.length,
                                      ),
                                ),
                              ),
                              topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: List.generate(
                              quizData.length,
                              (i) => BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: quizData[i],
                                    color: Colors.blueAccent,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Notes uploaded bar chart
                  Text(
                    'Notes Uploaded (Last 7 Days)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Number of notes uploaded per day',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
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
                            maxY: notesMax,
                            barTouchData: BarTouchData(
                              enabled: true,
                              touchTooltipData: BarTouchTooltipData(
                                getTooltipItem: (
                                  group,
                                  groupIndex,
                                  rod,
                                  rodIndex,
                                ) {
                                  return BarTooltipItem(
                                    '${notesData[groupIndex].toInt()} note(s)',
                                    const TextStyle(color: Colors.white),
                                  );
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 36,
                                  interval: notesInterval,
                                  getTitlesWidget:
                                      (value, meta) => Text(
                                        value.toInt().toString(),
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget:
                                      (value, meta) => bottomLabelForIndex(
                                        value,
                                        notesData.length,
                                      ),
                                ),
                              ),
                              topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: List.generate(
                              notesData.length,
                              (i) => BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: notesData[i],
                                    color: Colors.orangeAccent,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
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


