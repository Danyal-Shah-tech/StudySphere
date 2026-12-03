import 'services/SessionTracker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/AppNotificationService.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_sphere_1/services/AuthCheck.dart';
import 'package:study_sphere_1/pages/SplashScreen.dart';
import 'package:study_sphere_1/screens/Authentication/LoginPageUI.dart';
import 'package:study_sphere_1/providers/User/ThemeProvider.dart';
import 'package:study_sphere_1/utils/AppTheme.dart';
import 'package:study_sphere_1/providers/User/AppDataProvider.dart';
import 'providers/User/QuizProvider.dart';
import 'providers/Admin/AdminFeedbackProvider.dart';
import 'providers/Admin/AdminUserProvider.dart';
import 'providers/Admin/AdminReportedNotesProvider.dart';
import 'package:study_sphere_1/screens/admin/AdminAuthGate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationInitializer.initializeFirebaseAndFCMOnly();
    final prefs = await SharedPreferences.getInstance();
    final isFirstTime = prefs.getBool('isFirstTime') ?? true;
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AppDataProvider()),
          ChangeNotifierProvider(create: (_) => QuizProvider()),
          ChangeNotifierProvider(create: (_) => AdminUserProvider()),
          ChangeNotifierProvider(create: (_) => AdminFeedbackProvider()),
          ChangeNotifierProvider(create: (_) => AdminReportedNotesProvider()),
        ],
        child: MyApp(isFirstTime: isFirstTime, isLoggedIn: isLoggedIn),
      ),
    );
  } catch (e) {
    // Optionally show an error screen here
  }
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatefulWidget {
  final bool isFirstTime;
  final bool isLoggedIn;
  const MyApp({super.key, required this.isFirstTime, required this.isLoggedIn});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  SessionTracker? _tracker;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Wait for the first frame to be rendered
    await WidgetsBinding.instance.endOfFrame;

    if (mounted) {
      AppNotificationService.initialize(context);

      if (!_initialized && widget.isLoggedIn) {
        // Use a microtask to ensure we're not in the build phase
        await Future.microtask(() async {
          Provider.of<AppDataProvider>(context, listen: false);
        });

        final tracker = SessionTracker();
        tracker.start();
        _tracker = tracker;
        _initialized = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: AdminAuthGate(
        userHome:
            widget.isLoggedIn
                ? const AuthCheck()
                : (widget.isFirstTime
                    ? const SplashScreens()
                    : const LoginPage_UI()),
      ),
      navigatorKey: navigatorKey,
    );
  }

  @override
  void dispose() {
    _tracker?.stop();
    super.dispose();
  }
}
