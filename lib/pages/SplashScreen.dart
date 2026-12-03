import 'package:flutter/material.dart';
import 'package:study_sphere_1/pages/Onboarding1.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class SplashScreens extends StatefulWidget {
  const SplashScreens({super.key});

  @override
  State<SplashScreens> createState() => _SplashScreensState();
}

class _SplashScreensState extends State<SplashScreens>
    with TickerProviderStateMixin {
  late final AnimationController _animationController = AnimationController(
    vsync: this,
  );

  @override
  void initState() {
    super.initState();
    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) _animationController.reset();
    });
    // Navigate to StartScreen after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const Onboarding1()),
        );
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: //[AppColors.primary, AppColors.secondary],
                [Colors.white, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/Logo.png', // <-- Use your actual logo path here
                height: 180,
              ),
              const SizedBox(height: 20),
              Text(
                'Welcome to Study Sphere',
                style: AppTextStyles.heading(context).copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Learn anytime, anywhere, with the best educational tools.',
                textAlign: TextAlign.center,
                style: AppTextStyles.subtitle(
                  context,
                ).copyWith(fontSize: 16, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

