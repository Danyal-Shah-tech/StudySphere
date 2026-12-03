import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import 'package:study_sphere_1/screens/AITools/AIToolsScreen.dart';
import 'package:study_sphere_1/screens/Notes/NotesScreen.dart';
import 'package:study_sphere_1/screens/Profile/ProfileView.dart';
import 'package:study_sphere_1/screens/Progress/ProgressScreen.dart';
import 'package:study_sphere_1/screens/Groups/GroupsScreen.dart';
import 'package:study_sphere_1/screens/Home/Settings.dart';
import 'package:study_sphere_1/services/AuthCheck.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:study_sphere_1/screens/Home/Feedback.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:hugeicons/hugeicons.dart' show HugeIcon, HugeIcons;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_sphere_1/screens/Home/widgets/NotificationsDialog.dart';
import 'package:study_sphere_1/providers/User/ThemeProvider.dart';

class DashboardPage1 extends StatefulWidget {
  final User user;
  const DashboardPage1({super.key, required this.user});

  @override
  State<DashboardPage1> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage1> {
  int _selectedIndex = 0;
  bool _signingOut = false;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<Widget> get _screens => [
    _buildMainDashboard(),
    const NotesScreen(),
    StudyGroupsScreen(user: widget.user),
    AIToolsScreen(),
    ProgressScreen(userId: widget.user.uid),
  ];

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final username =
        user.displayName?.split(" ")[0] ?? user.email?.split('@')[0] ?? 'User';
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      drawer: _buildDrawer(username),
      appBar:
          _selectedIndex == 0
              ? AppBar(
                backgroundColor: theme.scaffoldBackgroundColor,
                elevation: 0,
                leading: Builder(
                  builder:
                      (context) => IconButton(
                        icon: Icon(Icons.menu, color: theme.primaryColor),
                        onPressed: () => Scaffold.of(context).openDrawer(),
                      ),
                ),
                actions: [
                  IconButton(
                    icon: Consumer<ThemeProvider>(
                      builder: (context, themeProvider, _) {
                        return Icon(
                          themeProvider.isDarkMode
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          size: 28,
                          color: theme.primaryColor,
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
                  Stack(
                    children: [
                      IconButton(
                        icon: HugeIcon(
                          icon: HugeIcons.strokeRoundedNotification01,
                          size: 28,
                          color: theme.primaryColor,
                        ),
                        onPressed: () async {
                          final userId = widget.user.uid;
                          // Mark all unread notifications as read when dialog opens
                          final unreadSnap =
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(userId)
                                  .collection('notifications')
                                  .where('read', isEqualTo: false)
                                  .get();
                          final batch = FirebaseFirestore.instance.batch();
                          for (final doc in unreadSnap.docs) {
                            batch.update(doc.reference, {'read': true});
                          }
                          await batch.commit();
                          final markedCount = unreadSnap.docs.length;
                          // Show dialog after marking as read
                          showDialog(
                            context: context,
                            builder:
                                (context) => NotificationsDialog(
                                  userId: userId,
                                  markedCount: markedCount,
                                ),
                          );
                        },
                      ),
                      StreamBuilder(
                        stream:
                            FirebaseFirestore.instance
                                .collection('users')
                                .doc(widget.user.uid)
                                .collection('notifications')
                                .where('read', isEqualTo: false)
                                .snapshots(),
                        builder: (
                          context,
                          AsyncSnapshot<QuerySnapshot> snapshot,
                        ) {
                          final count =
                              snapshot.hasData ? snapshot.data!.docs.length : 0;
                          if (count == 0) return const SizedBox.shrink();
                          return Positioned(
                            right: 11,
                            top: 11,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 14,
                                minHeight: 14,
                              ),
                              child: Text(
                                '$count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              )
              : null, // No AppBar for other tabs/screens
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() => _selectedIndex = index);
        },
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 16,
              offset: const Offset(0, -2),
            ),
          ],
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(22),
            ),
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: _selectedIndex,
              selectedItemColor: isDark ? Colors.white : AppColors.primary,
              unselectedItemColor: Theme.of(
                context,
              ).colorScheme.onSurface.withOpacity(0.6),
              backgroundColor: Colors.transparent,
              elevation: 0,
              showSelectedLabels: true,
              showUnselectedLabels: true,
              selectedLabelStyle: AppTextStyles.button(
                context,
              ).copyWith(fontWeight: FontWeight.bold, fontSize: 13),
              unselectedLabelStyle: AppTextStyles.muted(
                context,
              ).copyWith(fontSize: 12),
              onTap: (index) {
                setState(() => _selectedIndex = index);
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              items: [
                BottomNavigationBarItem(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedHome01,
                    size: 28,
                    color:
                        _selectedIndex == 0
                            ? AppColors.primary
                            : Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedBook02,
                    size: 26,
                    color:
                        _selectedIndex == 1
                            ? AppColors.primary
                            : Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                  label: 'Notes',
                ),
                BottomNavigationBarItem(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedUser,
                    size: 26,
                    color:
                        _selectedIndex == 2
                            ? AppColors.primary
                            : Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                  label: 'Groups',
                ),
                BottomNavigationBarItem(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedAiBrain01,
                    size: 26,
                    color:
                        _selectedIndex == 3
                            ? AppColors.primary
                            : Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                  label: 'AI Tools',
                ),
                BottomNavigationBarItem(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedProgress,
                    size: 26,
                    color:
                        _selectedIndex == 4
                            ? AppColors.primary
                            : Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                  label: 'Progress',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainDashboard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final screenWidth = constraints.maxWidth;
        final horizontalPadding = screenWidth < 400 ? 12.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (Provider.of<AppDataProvider>(context).isLoading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Center(child: CircularProgressIndicator()),
                ),
              // Greeting section
              const SizedBox(height: 6),
              Consumer<AppDataProvider>(
                builder: (context, appData, _) {
                  final user = appData.user;
                  final username =
                      user != null ? user.displayName.split(' ')[0] : 'User';
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'Hello, ',
                              style: AppTextStyles.heading(context).copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(
                              text: username,
                              style: AppTextStyles.heading(context).copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: theme.primaryColor,
                              ),
                            ),
                            TextSpan(
                              text: '!',
                              style: AppTextStyles.heading(context).copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: theme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Prep Smart, Enjoy Learning, Reach Goal!',
                        style: AppTextStyles.subtitle(context).copyWith(
                          fontSize: 15,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),

              // Stats cards
              Text(
                'Your Statistics',
                style: AppTextStyles.heading(context).copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.primaryColor,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Consumer<AppDataProvider>(
                      builder: (context, appData, _) {
                        final user = appData.user;
                        final points = user?.points ?? 0;
                        return Card(
                          color: theme.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(
                              screenWidth < 400 ? 12 : 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total Points',
                                  style: AppTextStyles.subtitle(
                                    context,
                                  ).copyWith(
                                    color: theme.colorScheme.onPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  points.toString(),
                                  style: AppTextStyles.heading(
                                    context,
                                  ).copyWith(
                                    color: theme.colorScheme.onPrimary,
                                    fontSize: 24,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      'Points',
                                      style: AppTextStyles.subtitle(
                                        context,
                                      ).copyWith(
                                        fontSize: 12,
                                        color: theme.colorScheme.onPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Icon(
                                      Icons.star_border,
                                      color: theme.colorScheme.onPrimary,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(width: screenWidth < 400 ? 8 : 12),
                  Expanded(
                    child: Consumer<AppDataProvider>(
                      builder: (context, appData, _) {
                        return FutureBuilder<int>(
                          future: appData.getWeeklyActivityCount(),
                          builder: (context, snapshot) {
                            final activityCount = snapshot.data ?? 0;
                            return Card(
                              color: theme.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(
                                  screenWidth < 400 ? 12 : 16,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'This Week',
                                      style: AppTextStyles.subtitle(
                                        context,
                                      ).copyWith(
                                        color: theme.colorScheme.onPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      activityCount.toString(),
                                      style: AppTextStyles.heading(
                                        context,
                                      ).copyWith(
                                        color: theme.colorScheme.onPrimary,
                                        fontSize: 24,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(
                                          'Activities',
                                          style: AppTextStyles.subtitle(
                                            context,
                                          ).copyWith(
                                            fontSize: 12,
                                            color: theme.colorScheme.onPrimary,
                                          ),
                                        ),
                                        const Spacer(),
                                        Icon(
                                          Icons.trending_up,
                                          color: theme.colorScheme.onPrimary,
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Section Title
              Text(
                'Preparation',
                style: AppTextStyles.heading(context).copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.primaryColor,
                ),
              ),
              const SizedBox(height: 10),

              // Grid of action cards - 2x2 layout
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildIconCardVertical(
                    'Study Materials',
                    'Upload & Share Notes',
                    HugeIcons.strokeRoundedNote,
                    //'assets/NotesIcon.jpg',
                    theme.primaryColor,
                    () {
                      setState(() => _selectedIndex = 1);
                      _pageController.animateToPage(
                        1,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                  ),
                  _buildIconCardVertical(
                    'Study Groups',
                    'Collaborate with Peers',
                    HugeIcons.strokeRoundedUserGroup,
                    isDark ? Colors.cyan[400]! : Colors.cyan,
                    () {
                      setState(() => _selectedIndex = 2);
                      _pageController.animateToPage(
                        2,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                  ),
                  _buildIconCardVertical(
                    'AI Tools',
                    'Access AI Tools',
                    HugeIcons.strokeRoundedMagicWand04,
                    isDark ? Colors.purple[400]! : Colors.purple,
                    () {
                      setState(() => _selectedIndex = 3);
                      _pageController.animateToPage(
                        3,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                  ),
                  _buildIconCardVertical(
                    'Progress',
                    'Track Learning Journey',
                    HugeIcons.strokeRoundedProgress,
                    isDark ? Colors.green[400]! : Colors.green,
                    () {
                      setState(() => _selectedIndex = 4);
                      _pageController.animateToPage(
                        4,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIconCardVertical(
    String title,
    String subtitle,
    dynamic hugeIcon,
    Color iconBg,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: theme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: iconBg.withOpacity(0.15),
                child: HugeIcon(icon: hugeIcon, color: iconBg, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Drawer _buildDrawer(String username) {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color ?? Colors.black;
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: AppColors.primary),
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Study Sphere',
                  style:
                      theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ) ??
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                // Image.asset(
                //   'assets/images/logo_name.png', // <-- Replace with your logo path
                //   height: 25,
                // ),
                const SizedBox(height: 16),
                Consumer<AppDataProvider>(
                  builder: (context, appData, _) {
                    final user = appData.user;
                    final points = user?.points ?? 0;
                    final displayName =
                        (() {
                          final u = user;
                          if (u != null && u.displayName.isNotEmpty) {
                            return u.displayName.split(' ')[0];
                          }
                          if (widget.user.displayName != null &&
                              widget.user.displayName!.isNotEmpty) {
                            return widget.user.displayName!.split(' ')[0];
                          }
                          if (widget.user.email != null &&
                              widget.user.email!.isNotEmpty) {
                            return widget.user.email!.split('@')[0];
                          }
                          return 'User';
                        })();
                    final photoUrl = user?.photoURL ?? widget.user.photoURL;

                    return InkWell(
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProfileView(user: widget.user),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.white,
                            radius: 18,
                            backgroundImage:
                                photoUrl != null && photoUrl.isNotEmpty
                                    ? NetworkImage(photoUrl)
                                    : null,
                            child:
                                photoUrl == null || photoUrl.isEmpty
                                    ? const Icon(
                                      Icons.person,
                                      color: Color(0xFF3EA9AD),
                                    )
                                    : null,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            displayName,
                            style:
                                theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ) ??
                                const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(width: 8),
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedStarCircle,
                            color: Colors.white,
                          ),
                          Text(
                            " $points pts",
                            style:
                                theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ) ??
                                const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'MAIN MENU',
              style:
                  theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ) ??
                  const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
            ),
          ),
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: 1),
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedHome01,
              size: 24,
              color: textColor,
            ),
            title: Text(
              'Dashboard',
              style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
            ),
            onTap: () {
              Navigator.pop(context);
              setState(() => _selectedIndex = 0);
              _pageController.animateToPage(
                0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
          ),
          ListTile(
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedBook02,
              size: 24,
              color: textColor,
            ),
            title: Text(
              'Study Materials',
              style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
            ),
            onTap: () {
              Navigator.pop(context);
              setState(() => _selectedIndex = 1);
              _pageController.animateToPage(
                1,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
          ),
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: 1),
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedUserGroup,
              size: 24,
              color: textColor,
            ),
            title: Row(
              children: [
                Text(
                  'Study Groups',
                  style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  // decoration: BoxDecoration(
                  //   color: AppColors.notification,
                  //   borderRadius: BorderRadius.circular(12),
                  // ),
                  // child: const Text(
                  //   '3',
                  //   style: TextStyle(color: Colors.white, fontSize: 12),
                  // ),
                ),
              ],
            ),
            onTap: () {
              Navigator.pop(context);
              setState(() => _selectedIndex = 2);
              _pageController.animateToPage(
                2,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
          ),
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: 1),
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedAiBrain02,
              size: 24,
              color: textColor,
            ),
            title: Text(
              'AI Tools',
              style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
            ),
            onTap: () {
              Navigator.pop(context);
              setState(() => _selectedIndex = 3);
              _pageController.animateToPage(
                3,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
          ),
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: 1),
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedProgress,
              size: 24,
              color: textColor,
            ),
            title: Text(
              'Progress',
              style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
            ),
            onTap: () {
              Navigator.pop(context);
              setState(() => _selectedIndex = 4);
              _pageController.animateToPage(
                4,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'ACCOUNT',
              style:
                  theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ) ??
                  const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
            ),
          ),
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: 1),
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedUser,
              size: 24,
              color: textColor,
            ),
            title: Text(
              'Profile',
              style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
            ),
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfileView(user: widget.user),
                  ),
                ),
          ),
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: 1),
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedUserSettings01,
              size: 24,
              color: textColor,
            ),
            title: Text(
              'Settings',
              style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
            ),
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SettingsScreen()),
                ),
          ),
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: 1),
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedMessage02,
              size: 24,
              color: textColor,
            ),
            title: Text(
              'Feedback',
              style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
            ),
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FeedbackPage(user: widget.user),
                  ),
                ),
          ),
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: 1),
            leading: HugeIcon(
              icon: HugeIcons.strokeRoundedLogoutCircle01,
              size: 24,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              'Sign Out',
              style: AppTextStyles.error(context).copyWith(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            onTap: () async {
              if (_signingOut) return;
              setState(() => _signingOut = true);
              showDialog(
                context: context,
                barrierDismissible: false,
                builder:
                    (ctx) => Center(
                      child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
              );
              try {
                // Clear login flag and sign out
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('isLoggedIn', false);
                await FirebaseAuth.instance.signOut();
                // Clear app data provider
                Provider.of<AppDataProvider>(context, listen: false).clear();
                if (context.mounted) {
                  Navigator.of(
                    context,
                    rootNavigator: true,
                  ).pop(); // Remove loading
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthCheck()),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.of(
                    context,
                    rootNavigator: true,
                  ).pop(); // Remove loading
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Sign out failed: $e',
                        style: AppTextStyles.error(context).copyWith(
                          color: Theme.of(context).colorScheme.onError,
                        ),
                      ),
                      backgroundColor: Theme.of(context).colorScheme.error,
                    ),
                  );
                }
              } finally {
                if (mounted) setState(() => _signingOut = false);
              }
            },
          ),
        ],
      ),
    );
  }
}
