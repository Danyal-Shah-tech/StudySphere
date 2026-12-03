import 'package:hugeicons/hugeicons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../utils/AppConstants.dart';
import '../../../providers/User/AppDataProvider.dart';

class BadgesTab extends StatelessWidget {
  final String userId;
  const BadgesTab({super.key, required this.userId});

  // Badge definitions with thresholds
  static const List<Map<String, dynamic>> BADGE_DEFINITIONS = [
    {
      'id': 'Starter',
      'icon': HugeIcons.strokeRoundedMedal01,
      'label': 'Starter',
      'description': 'Earn 100 points',
      'threshold': 100,
      'color': Colors.blue,
    },
    {
      'id': 'Achiever',
      'icon': HugeIcons.strokeRoundedStarCircle,
      'label': 'Achiever',
      'description': 'Earn 250 points',
      'threshold': 250,
      'color': Colors.purple,
    },
    {
      'id': 'Pro',
      'icon': HugeIcons.strokeRoundedMedal02,
      'label': 'Pro',
      'description': 'Earn 500 points',
      'threshold': 500,
      'color': Colors.orange,
    },
    {
      'id': 'Master',
      'icon': HugeIcons.strokeRounded0Circle,
      'label': 'Master',
      'description': 'Earn 1000 points',
      'threshold': 1000,
      'color': Colors.red,
    },
    {
      'id': 'Legend',
      'icon': HugeIcons.strokeRoundedAward02,
      'label': 'Legend',
      'description': 'Earn 2000 points',
      'threshold': 2000,
      'color': Colors.amber,
    },
    {
      'id': 'FireStarter',
      'icon': HugeIcons.strokeRoundedFire,
      'label': 'Fire Starter',
      'description': '7-day streak',
      'threshold': 0, // Special streak badge
      'color': Colors.redAccent,
    },
    {
      'id': 'OnFire',
      'icon': HugeIcons.strokeRoundedFirePit,
      'label': 'On Fire',
      'description': '30-day streak',
      'threshold': 0, // Special streak badge
      'color': Colors.deepOrange,
    },
    {
      'id': 'Unstoppable',
      'icon': HugeIcons.strokeRoundedUserStar02,
      'label': 'Unstoppable',
      'description': '100-day streak',
      'threshold': 0, // Special streak badge
      'color': Color(0xFFFFB300),
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<AppDataProvider>(
      builder: (context, appData, _) {
        if (appData.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final user = appData.user;
        final int points = user?.points ?? 0;
        final int streak = user?.streak ?? 0;
        final List<String> earnedBadges = user?.badges ?? [];

        // Calculate which badges are earned
        List<Map<String, dynamic>> badgesList =
            BADGE_DEFINITIONS.map((badge) {
              final String badgeId = badge['id'];
              bool isEarned = false;

              if (badgeId == 'FireStarter') {
                isEarned = streak >= 7;
              } else if (badgeId == 'OnFire') {
                isEarned = streak >= 30;
              } else if (badgeId == 'Unstoppable') {
                isEarned = streak >= 100;
              } else {
                isEarned =
                    earnedBadges.contains(badgeId) &&
                    points >= badge['threshold'];
              }

              return {...badge, 'earned': isEarned};
            }).toList();

        // Count earned badges
        int earnedCount = badgesList.where((b) => b['earned']).length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge count header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withOpacity(0.1),
                      AppColors.primary.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.military_tech,
                      color: AppColors.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Badges Earned',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '$earnedCount / ${badgesList.length} badges',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Badges grid
              Text(
                'Your Badges',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.8,
                ),
                itemCount: badgesList.length,
                itemBuilder: (context, index) {
                  final badge = badgesList[index];
                  return Tooltip(
                    message: badge['label'],
                    child: GestureDetector(
                      onTap: () {
                        _showBadgeDetails(context, badge, theme);
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 32,
                                backgroundColor:
                                    badge['earned']
                                        ? (badge['color'] as Color).withOpacity(
                                          1,
                                        )
                                        : Colors.grey.shade300,
                                child: HugeIcon(
                                  icon: badge['icon'],
                                  size: 36,
                                  color:
                                      badge['earned']
                                          ? Colors.white
                                          : Colors.grey.shade600,
                                ),
                              ),
                              if (!badge['earned'])
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade600,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.lock,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            badge['label'],
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Points Progress with dynamic target
              Text(
                'Points Progress',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              _buildPointsProgress(theme, points, earnedBadges),
              const SizedBox(height: 20),

              // Current Streak with login logic
              Text(
                'Login Streak',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              _buildStreakSection(theme, streak, badgesList),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPointsProgress(
    ThemeData theme,
    int points,
    List<String> earnedBadges,
  ) {
    // Find next badge milestone
    int nextMilestone = 100;
    int currentMilestone = 0;

    if (points >= 2000) {
      currentMilestone = 2000;
      nextMilestone = 2500; // Beyond legend
    } else if (points >= 1000) {
      currentMilestone = 1000;
      nextMilestone = 2000;
    } else if (points >= 500) {
      currentMilestone = 500;
      nextMilestone = 1000;
    } else if (points >= 250) {
      currentMilestone = 250;
      nextMilestone = 500;
    } else if (points >= 100) {
      currentMilestone = 100;
      nextMilestone = 250;
    } else {
      currentMilestone = 0;
      nextMilestone = 100;
    }

    double progress =
        (points - currentMilestone) / (nextMilestone - currentMilestone);
    progress = progress.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Progress to $nextMilestone points',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$points / $nextMilestone',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 14,
                  backgroundColor:
                      theme.brightness == Brightness.light
                          ? AppColors.primary.withOpacity(0.2)
                          : Colors.grey[700],
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(progress * 100).toStringAsFixed(1)}% to next milestone',
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStreakSection(
    ThemeData theme,
    int streak,
    List<Map<String, dynamic>> badgesList,
  ) {
    // Find streak-related badges
    final streakBadges =
        badgesList
            .where(
              (b) => ['FireStarter', 'OnFire', 'Unstoppable'].contains(b['id']),
            )
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.orange.withOpacity(0.1),
                Colors.red.withOpacity(0.05),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedFire,
                    color: Colors.orange,
                    size: 36,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$streak',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'day${streak != 1 ? 's' : ''} in a row',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Keep logging in daily to maintain your streak! 🔥',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Streak badge milestones
        Text(
          'Streak Milestones',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        ...streakBadges.map((badge) {
          final int requirement =
              badge['id'] == 'FireStarter'
                  ? 7
                  : badge['id'] == 'OnFire'
                  ? 30
                  : 100;
          final bool achieved = badge['earned'];

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:
                        achieved
                            ? badge['color'].withOpacity(0.2)
                            : Colors.grey[300],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: HugeIcon(
                    icon: badge['icon'],
                    size: 20,
                    color: achieved ? badge['color'] : Colors.grey,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        badge['label'],
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$requirement-day streak',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (achieved)
                  Icon(Icons.check_circle, color: badge['color'], size: 20)
                else
                  Text(
                    '${requirement - streak} days',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _showBadgeDetails(
    BuildContext context,
    Map<String, dynamic> badge,
    ThemeData theme,
  ) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor:
                      badge['earned'] ? badge['color'] : Colors.grey[300],
                  child: HugeIcon(
                    icon: badge['icon'],
                    size: 48,
                    color: badge['earned'] ? Colors.white : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  badge['label'],
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  badge['description'],
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        badge['earned']
                            ? badge['color'].withOpacity(0.1)
                            : Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge['earned'] ? '✓ Badge Unlocked!' : 'Not yet unlocked',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: badge['earned'] ? badge['color'] : Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }
}


