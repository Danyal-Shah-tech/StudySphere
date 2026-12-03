import 'package:flutter/material.dart';
import 'AppConstants.dart';

class AppTheme {
  static final lightTheme = ThemeData(
    fontFamily: AppTextStyles.fontFamily,
    colorScheme: ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.primaryForeground,
      secondary: AppColors.secondary,
      onSecondary: AppColors.secondaryForeground,
      surface: AppColors.card,
      onSurface: AppColors.cardForeground,
      error: AppColors.error,
      onError: AppColors.destructiveForeground,
    ),
    primaryColor: AppColors.primary,
    scaffoldBackgroundColor: AppColors.background,
    cardColor: AppColors.card,
    dividerColor: AppColors.divider,
    inputDecorationTheme: const InputDecorationTheme(
      fillColor: AppColors.inputBackground,
      border: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.primary),
      ),
    ),
    textTheme: TextTheme(
      bodyLarge: TextStyle(
        color: AppColors.foreground,
        fontFamily: AppTextStyles.fontFamily,
      ),
      bodyMedium: TextStyle(
        color: AppColors.foreground,
        fontFamily: AppTextStyles.fontFamily,
      ),
      labelLarge: TextStyle(
        color: AppColors.primary,
        fontFamily: AppTextStyles.fontFamily,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.foreground,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppColors.foreground),
      titleTextStyle: TextStyle(
        color: AppColors.foreground,
        fontFamily: AppTextStyles.fontFamily,
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
    ),
  );

  static final darkTheme = ThemeData(
    fontFamily: AppTextStyles.fontFamily,
    colorScheme: ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.primary,
      onPrimary: AppColors.primaryForeground,
      secondary: AppColors.secondary,
      onSecondary: AppColors.secondaryForeground,
      surface: AppColors.darkCard,
      onSurface: AppColors.darkCardForeground,
      error: AppColors.darkDestructive,
      onError: AppColors.darkDestructiveForeground,
    ),
    primaryColor: AppColors.primary,
    scaffoldBackgroundColor: AppColors.darkBackground,
    cardColor: AppColors.darkCard,
    dividerColor: AppColors.darkDivider,
    inputDecorationTheme: const InputDecorationTheme(
      fillColor: AppColors.darkInputBackground,
      border: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.primary),
      ),
    ),
    textTheme: TextTheme(
      bodyLarge: TextStyle(
        color: AppColors.darkForeground,
        fontFamily: AppTextStyles.fontFamily,
      ),
      bodyMedium: TextStyle(
        color: AppColors.darkForeground,
        fontFamily: AppTextStyles.fontFamily,
      ),
      labelLarge: TextStyle(
        color: AppColors.primary,
        fontFamily: AppTextStyles.fontFamily,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.darkBackground,
      foregroundColor: AppColors.darkForeground,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppColors.darkForeground),
      titleTextStyle: TextStyle(
        color: AppColors.darkForeground,
        fontFamily: AppTextStyles.fontFamily,
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
    ),
  );
}

