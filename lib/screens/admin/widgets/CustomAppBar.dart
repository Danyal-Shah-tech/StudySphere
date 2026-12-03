import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final double height;
  final bool primaryFilled;
  final bool compact;

  const CustomAppBar({
    Key? key,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.leading,
    this.actions,
    this.height = 56,
    this.primaryFilled = true,
    this.compact = false,
  }) : super(key: key);

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    // responsive adjustments
    final isSmall = screenWidth < 360;
    final padV = compact ? 6.0 : (isSmall ? 6.0 : 8.0);
    final padH = compact ? 10.0 : 12.0;
    final bgColor =
        primaryFilled
            ? theme.colorScheme.primary
            : theme.colorScheme.primary.withOpacity(0.06);
    final titleColor = primaryFilled ? theme.colorScheme.onPrimary : null;

    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(padH, padV, padH, padV),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(18),
          ),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child:
                  titleWidget != null
                      ? DefaultTextStyle.merge(
                        style: TextStyle(color: titleColor),
                        child: titleWidget!,
                      )
                      : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (title != null) ...[
                            Text(
                              title!,
                              style: AppTextStyles.heading(context).copyWith(
                                fontSize: compact || isSmall ? 15 : 16,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                          ],
                          if (subtitle != null) ...[
                            SizedBox(height: compact ? 2 : 4),
                            Text(
                              subtitle!,
                              style: AppTextStyles.muted(context).copyWith(
                                fontSize: compact || isSmall ? 10 : 11,
                                color: titleColor,
                              ),
                            ),
                          ],
                        ],
                      ),
            ),
            if (actions != null)
              ...actions!.map(
                (w) => IconTheme(
                  data: IconThemeData(
                    color: primaryFilled ? theme.colorScheme.onPrimary : null,
                  ),
                  child: w,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

