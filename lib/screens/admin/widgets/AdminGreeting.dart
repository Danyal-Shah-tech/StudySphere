import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class AdminGreeting extends StatelessWidget {
  const AdminGreeting({Key? key}) : super(key: key);

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good Morning, Admin';
    if (hour >= 12 && hour < 17) return 'Good Afternoon, Admin';
    if (hour >= 17 && hour < 21) return 'Good Evening, Admin';
    return 'Good Night, Admin';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        _greetingText(),
        textAlign: TextAlign.center,
        style: AppTextStyles.heading(context).copyWith(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onPrimary,
        ),
      ),
    );
  }
}

