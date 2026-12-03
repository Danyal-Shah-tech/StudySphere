import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class Onboarding3 extends StatelessWidget {
  const Onboarding3({super.key});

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
                    'assets/images/onboard_3.png',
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
                    'Success',
                    style: AppTextStyles.heading(context).copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Achieve your goals with Study Sphere',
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

