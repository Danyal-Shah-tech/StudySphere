import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:study_sphere_1/screens/Home/Dashboard.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/screens/Authentication/LoginPageUI.dart';

import 'package:study_sphere_1/pages/Onboarding2.dart';
import 'package:study_sphere_1/pages/Onboarding3.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Onboarding1 extends StatefulWidget {
  const Onboarding1({super.key});

  @override
  _Onboarding1State createState() => _Onboarding1State();
}

class _Onboarding1State extends State<Onboarding1> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  void _nextPage() async {
    if (_currentPage < 2) {
      try {
        await _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      } catch (e) {
        print('Error advancing page: $e');
      }
    } else {
      await _navigateBasedOnAuth();
    }
  }

  void _skipToLogin() async {
    try {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage_UI()),
      );
    } catch (e) {
      print('Skip navigation error: $e');
    }
  }

  Future<void> _navigateBasedOnAuth() async {
    try {
      // Set onboarding completion flag
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isFirstTime', false);
      await Future.microtask(() async {
        final user = FirebaseAuth.instance.currentUser;
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) =>
                    user != null
                        ? DashboardPage1(user: user)
                        : const LoginPage_UI(),
          ),
        );
      });
    } catch (e) {
      print('Auth navigation error: $e');
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage_UI()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.secondary],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final screenWidth = constraints.maxWidth;
              final horizontalPadding = screenWidth < 400 ? 8.0 : 32.0;
              final verticalPadding = screenWidth < 400 ? 16.0 : 32.0;
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: verticalPadding,
                ),
                child: SizedBox(
                  height: constraints.maxHeight - verticalPadding * 2,
                  child: Stack(
                    children: [
                      Listener(
                        // Pointer event logs removed
                        child: PageView(
                          controller: _pageController,
                          onPageChanged: _onPageChanged,
                          physics: const AlwaysScrollableScrollPhysics(),
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.hardEdge,
                          children: const [
                            Onboarding1Content(),
                            Onboarding2(),
                            Onboarding3(),
                          ],
                        ),
                      ),
                      if (_currentPage != 2)
                        Positioned(
                          top: 40,
                          right: 20,
                          child: TextButton(
                            onPressed: _skipToLogin,
                            child: Text(
                              'Skip',
                              style: AppTextStyles.subtitle(context).copyWith(
                                fontSize: 16,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 150,
                        left: 0,
                        right: 0,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(3, (index) {
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  width: _currentPage == index ? 12 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color:
                                        _currentPage == index
                                            ? Colors.white
                                            : Colors.white.withOpacity(0.5),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ),
                      ),
                      Positioned(
                        bottom: 60,
                        left: 20,
                        right: 20,
                        child: ElevatedButton(
                          onPressed: _nextPage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 5,
                            shadowColor: Colors.black.withOpacity(0.3),
                          ),
                          child: Text(
                            _currentPage == 2 ? 'Get Started' : 'Next',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// Separate content for Onboarding1 to avoid naming conflict
class Onboarding1Content extends StatelessWidget {
  const Onboarding1Content({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final imageHeight =
            screenWidth < 400 ? screenWidth * 0.5 : screenWidth * 0.4;
        final topSpacing = screenWidth < 400 ? 30.0 : 50.0;
        final bottomSpacing = screenWidth < 400 ? 40.0 : 80.0;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.secondary],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: topSpacing),
                  Image.asset(
                    'assets/images/onboard_1.png',
                    height: imageHeight,
                    width: imageHeight,
                    fit: BoxFit.contain,
                    errorBuilder:
                        (context, error, stackTrace) => const Icon(
                          Icons.error,
                          size: 50,
                          color: Colors.white,
                        ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Learn',
                    style: AppTextStyles.heading(context).copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Study anytime & anywhere easily and conveniently',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(fontSize: 16, color: Colors.white70),
                  ),
                  SizedBox(height: bottomSpacing),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}


