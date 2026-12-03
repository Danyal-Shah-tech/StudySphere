import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
// Note: AdminDashboardStats retained for backward compatibility if needed
import 'package:study_sphere_1/screens/admin/widgets/AdminDashboardStats.dart';
import 'package:study_sphere_1/providers/Admin/AdminAnalyticsProvider.dart';
import 'package:study_sphere_1/screens/admin/widgets/VisualAnalyticsCard.dart';
import 'package:study_sphere_1/screens/admin/widgets/CustomAppBar.dart';
import 'package:study_sphere_1/screens/admin/widgets/AdminGreeting.dart';
// tag_pill not used in this file
import 'package:study_sphere_1/screens/admin/AdminFeedbackScreen.dart';
import 'package:study_sphere_1/screens/admin/AdminReportedNotesScreen.dart';
import 'package:study_sphere_1/screens/admin/AdminUsersScreen.dart';
import 'package:study_sphere_1/screens/Authentication/LoginPageUI.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:study_sphere_1/providers/User/ThemeProvider.dart' show ThemeProvider;

class AdminPortalScreen extends StatefulWidget {
  const AdminPortalScreen({super.key});

  @override
  State<AdminPortalScreen> createState() => _AdminPortalScreenState();
}

class _AdminPortalScreenState extends State<AdminPortalScreen> {
  int _selectedIndex = 0;
  late AdminAnalyticsProvider _analyticsProvider;

  @override
  void initState() {
    super.initState();
    // Initialize the analytics provider once
    _analyticsProvider = AdminAnalyticsProvider();
  }

  @override
  void dispose() {
    _analyticsProvider.dispose();
    super.dispose();
  }

  Widget dashboardSection() {
    // AdminDashboardStats reads provider data itself

    // Metrics are provided by the dedicated AdminDashboardStats widget

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 2),
          Text(
            'Command Center',
            style: AppTextStyles.heading(
              context,
            ).copyWith(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          // Metrics grid (responsive 2x2 cards)
          const AdminDashboardStats(),

          const SizedBox(height: 8),
          // Visual analytics panel (replaces the old Activity Log)
          ChangeNotifierProvider.value(
            value: _analyticsProvider,
            child: Consumer<AdminAnalyticsProvider>(
              builder: (context, analytics, _) {
                if (analytics.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (analytics.error != null) {
                  return Center(
                    child: Text('Error loading analytics: ${analytics.error}'),
                  );
                }
                return VisualAnalyticsCard(
                  spots: analytics.spots,
                  labels: analytics.labels,
                );
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget feedbackSection() {
    return const AdminFeedbackScreen();
  }

  Widget notesSection() {
    return const AdminReportedNotesScreen();
  }

  Widget deletedUsersSection() {
    // This assumes you have a 'deleted_users' collection in Firestore
    return FutureBuilder(
      future: FirebaseFirestore.instance.collection('deleted_users').get(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error loading deleted users'));
        }
        final docs = snapshot.data?.docs ?? [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(
              'Deleted User History',
              style: AppTextStyles.heading(
                context,
              ).copyWith(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            docs.isEmpty
                ? const Text('No deleted users found')
                : ListView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.person_off,
                          color: Colors.red,
                        ),
                        title: Text(data['displayName'] ?? 'Unknown'),
                        subtitle: Text(data['email'] ?? ''),
                        trailing: Text(data['deletedAt'] ?? ''),
                      ),
                    );
                  },
                ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> sections = [
      dashboardSection(),
      const AdminUsersScreen(),
      feedbackSection(),
      notesSection(),
    ];
    return Scaffold(
      appBar:
          _selectedIndex == 0
              ? CustomAppBar(
                compact: true,
                primaryFilled: true,
                titleWidget: const AdminGreeting(),
                actions: [
                  IconButton(
                    icon: Consumer<ThemeProvider>(
                      builder: (context, themeProvider, _) {
                        return Icon(
                          themeProvider.isDarkMode
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          size: 28,
                          color: Colors.white,
                        );
                      },
                    ),
                    onPressed: () {
                      final themeProvider = Provider.of<ThemeProvider>(
                        context,
                        listen: false,
                      );
                      themeProvider.toggleTheme();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () async {
                      // Optionally refresh dashboard providers here
                    },
                  ),
                ],
              )
              : null,
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width < 600 ? 8.0 : 24.0,
        ),
        child: sections[_selectedIndex],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor:
            Theme.of(context).bottomNavigationBarTheme.backgroundColor,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(
          context,
        ).colorScheme.onSurface.withOpacity(0.6),
        currentIndex: _selectedIndex,
        onTap: (index) async {
          // If the logout/tab index equals the sections length, perform logout
          final logoutIndex = sections.length; // last item is Logout
          if (index == logoutIndex) {
            try {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage_UI()),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Logout failed: $e')));
              }
            }
            return;
          }
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Users',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.feedback),
            label: 'Feedback',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.flag),
            label: 'Reports',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.exit_to_app, color: Colors.red),
            label: 'Logout',
          ),
        ],
      ),
    );
  }
}


