import 'package:flutter/material.dart';
import '../../utils/AppConstants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';

// Import the new widgets
import 'package:study_sphere_1/screens/Progress/widgets/OverviewTab.dart';
import 'package:study_sphere_1/screens/Progress/widgets/BadgesTab.dart';
import 'package:study_sphere_1/screens/Progress/widgets/AnalyticsTab.dart';

class ProgressScreen extends StatefulWidget {
  final String userId;
  final int initialTab;
  const ProgressScreen({super.key, required this.userId, this.initialTab = 0});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Progress Tracking',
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
              Navigator.of(context).pop();
            }
          },
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          unselectedLabelColor: AppColors.primary.withOpacity(0.5),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 15,
          ),
          indicatorColor: AppColors.primary,
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Badges'),
            Tab(text: 'Analytics'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          OverviewTab(userId: widget.userId),
          BadgesTab(userId: widget.userId),
          AnalyticsTab(userId: widget.userId),
        ],
      ),
    );
  }
}

