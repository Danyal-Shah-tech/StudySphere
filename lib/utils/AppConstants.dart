import 'package:flutter/material.dart';

class AppColors {
  // Light theme
  static const Color primary = Color(0xFF3EA9AD);
  //static const Color primary = Color(0xFF0056D2); // --primary
  static const Color primaryForeground = Color(
    0xFFFFFFFF,
  ); // --primary-foreground
  static const Color secondary = Color(0xFF65BABD); // --secondary
  static const Color secondaryForeground = Color(
    0xFFFFFFFF,
  ); // --secondary-foreground
  static const Color background = Color(0xFFFFFFFF); // --background
  static const Color foreground = Color(0xFF333333); // --foreground
  static const Color card = Color(0xFFFFFFFF); // --card
  static const Color cardForeground = Color(0xFF333333); // --card-foreground
  static const Color muted = Color(0xFFF5F5F5); // --muted
  static const Color mutedForeground = Color(0xFF717182); // --muted-foreground
  static const Color accent = Color(0xFF65BABD); // --accent
  static const Color accentForeground = Color(
    0xFFFFFFFF,
  ); // --accent-foreground
  static const Color destructive = Color(0xFFD4183D); // --destructive
  static const Color destructiveForeground = Color(
    0xFFFFFFFF,
  ); // --destructive-foreground
  static const Color border = Color(0x1A000000); // --border (rgba(0,0,0,0.1))
  static const Color input = Colors.transparent; // --input
  static const Color inputBackground = Color(0xFFF3F3F5); // --input-background
  static const Color switchBackground = Color(
    0xFFCBced4,
  ); // --switch-background
  static const Color ring = Color(0xFF3EA9AD); // --ring
  static const Color subtitle = Color(0xFF717182); // --subtitle
  static const Color divider = Color(0xFFE0E0E0); // --divider
  static const Color error = Color(0xFFD4183D); // --error
  static const Color success = Color(0xFF4CAF50); // --success

  // Dark theme
  static const Color darkBackground = Color(0xFF0A0A0A); // --background (dark)
  static const Color darkForeground = Color(0xFFFAFAFA); // --foreground (dark)
  static const Color darkCard = Color(0xFF1A1A1A); // --card (dark)
  static const Color darkCardForeground = Color(
    0xFFFAFAFA,
  ); // --card-foreground (dark)
  static const Color darkMuted = Color(0xFF262626); // --muted (dark)
  static const Color darkMutedForeground = Color(
    0xFFA3A3A3,
  ); // --muted-foreground (dark)
  static const Color darkAccent = Color(0xFF65BABD); // --accent (dark)
  static const Color darkAccentForeground = Color(
    0xFFFFFFFF,
  ); // --accent-foreground (dark)
  static const Color darkDestructive = Color(
    0xFFEF4444,
  ); // --destructive (dark)
  static const Color darkDestructiveForeground = Color(
    0xFFFFFFFF,
  ); // --destructive-foreground (dark)
  static const Color darkBorder = Color(
    0x1AFFFFFF,
  ); // --border (dark, rgba(255,255,255,0.1))
  static const Color darkInput = Color(0xFF262626); // --input (dark)
  static const Color darkInputBackground = Color(
    0xFF1A1A1A,
  ); // --input-background (dark)
  static const Color darkSwitchBackground = Color(
    0xFF404040,
  ); // --switch-background (dark)
  static const Color darkRing = Color(0xFF3EA9AD); // --ring (dark)
  static const Color darkSubtitle = Color(0xFFFAFAFA); // --subtitle (dark)
  static const Color darkDivider = Color(0xFF23262B); // --divider (dark)
}

class AppTextStyles {
  static const String fontFamily = 'Nunito';

  static TextStyle heading(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color:
        Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkForeground
            : AppColors.foreground,
  );
  static TextStyle subtitle(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color:
        Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkForeground
            : AppColors.foreground,
  );
  static TextStyle label(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color:
        Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkForeground
            : AppColors.foreground,
  );
  static TextStyle input(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    color:
        Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkForeground
            : AppColors.foreground,
  );
  static TextStyle button(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color:
        Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkForeground
            : AppColors.primaryForeground,
  );
  static TextStyle outlinedButton(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    color:
        Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkForeground
            : AppColors.foreground,
    fontWeight: FontWeight.w600,
    fontSize: 13,
  );
  static TextStyle link(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    color: AppColors.primary,
    fontWeight: FontWeight.w600,
    fontSize: 13,
    decoration: TextDecoration.underline,
  );
  static TextStyle muted(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    color:
        Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkMuted
            : AppColors.muted,
    fontSize: 12,
  );
  static TextStyle dividerLabel(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    color:
        Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkDivider
            : AppColors.divider,
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );
  static TextStyle error(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    color: AppColors.error,
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );
  static TextStyle success(BuildContext context) => TextStyle(
    fontFamily: fontFamily,
    color: AppColors.success,
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );
}
