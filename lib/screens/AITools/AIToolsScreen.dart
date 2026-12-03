import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import 'package:study_sphere_1/screens/AITools/Quiz/QuizScreen.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/utils/ConnectivityHelper.dart';
import 'package:hugeicons/hugeicons.dart';
import 'Summary/summary.dart';
import 'AIAssistant/Chatbot.dart';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AIToolsScreen extends StatelessWidget {
  const AIToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSmall = MediaQuery.of(context).size.width < 500;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'AI Learning Tools',
          style: AppTextStyles.heading(
            context,
          ).copyWith(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            final firebaseUser = FirebaseAuth.instance.currentUser;
            if (firebaseUser != null) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => DashboardPage1(user: firebaseUser),
                ),
              );
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      backgroundColor: theme.scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isSmall ? 8 : 24,
              vertical: isSmall ? 8 : 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // AI Points Card
                Card(
                  color: theme.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AI Points This Week',
                                style: AppTextStyles.subtitle(context).copyWith(
                                  color: theme.colorScheme.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              // Real-time AI points
                              Consumer<AppDataProvider>(
                                builder: (context, appData, _) {
                                  final aiPoints = appData.user?.aiPoints ?? 0;
                                  return Text(
                                    '$aiPoints',
                                    style: AppTextStyles.heading(
                                      context,
                                    ).copyWith(
                                      color: theme.colorScheme.onPrimary,
                                      fontSize: 32,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedRocket01,
                          color: theme.colorScheme.onPrimary,
                          size: 32,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'AI Learning Tools',
                  style: AppTextStyles.heading(context).copyWith(fontSize: 20),
                ),
                const SizedBox(height: 12),
                // AI Tool Cards
                Column(
                  children: [
                    _AIToolCard(
                      title: 'AI Summary Generator',
                      subtitle:
                          'Transform lengthy content into concise summaries',
                      hugeIcon: HugeIcons.strokeRoundedDocumentCode,
                      label: '',
                      labelColor: Colors.transparent,
                      color: theme.primaryColor,
                      onTap: () async {
                        final hasConnection =
                            await ConnectivityHelper.checkConnectionAndNotify(
                              context,
                            );
                        if (hasConnection) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SummaryScreen(),
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    _AIToolCard(
                      title: 'AI Quiz Creator',
                      subtitle:
                          'Generate interactive quizzes from your study materials',
                      hugeIcon: HugeIcons.strokeRoundedQuiz03,
                      color: theme.primaryColor,
                      label: 'New',
                      labelColor: theme.colorScheme.error,
                      onTap: () async {
                        final hasConnection =
                            await ConnectivityHelper.checkConnectionAndNotify(
                              context,
                            );
                        if (hasConnection) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const QuizScreen(),
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    _AIToolCard(
                      title: 'AI Study Assistant',
                      subtitle:
                          'Chat with AI for personalized learning support',
                      hugeIcon: HugeIcons.strokeRoundedChatGpt,
                      color: theme.primaryColor.withOpacity(0.7),
                      label: '',
                      labelColor: Colors.transparent,
                      onTap: () async {
                        final hasConnection =
                            await ConnectivityHelper.checkConnectionAndNotify(
                              context,
                            );
                        if (hasConnection) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ChatScreen(),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AIToolCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final dynamic hugeIcon;
  final Color color;
  final String label;
  final Color labelColor;
  final VoidCallback onTap;

  const _AIToolCard({
    required this.title,
    required this.subtitle,
    required this.hugeIcon,
    required this.color,
    required this.label,
    required this.labelColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSmall = MediaQuery.of(context).size.width < 500;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: theme.cardColor,
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: isSmall ? 16 : 20,
            horizontal: isSmall ? 12 : 20,
          ),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(12),
                child: HugeIcon(icon: hugeIcon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.heading(context).copyWith(
                            fontSize: 16,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                        if (label.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: labelColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              label,
                              style: AppTextStyles.button(context).copyWith(
                                color: theme.colorScheme.onError,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.subtitle(context).copyWith(
                        fontSize: 13,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  ],
                ),
              ),
              HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight01,
                color: theme.colorScheme.secondary,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


