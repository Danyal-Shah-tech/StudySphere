import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class NotesTabBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final List<int> counts;
  const NotesTabBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.counts,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      {'label': 'All Notes', 'count': counts[0]},
      {'label': 'My Notes', 'count': counts[1]},
      {'label': 'Saved', 'count': counts[2]},
    ];
    final screenWidth = MediaQuery.of(context).size.width;
    final tabPadding =
        screenWidth < 400
            ? EdgeInsets.symmetric(horizontal: 8, vertical: 8)
            : EdgeInsets.symmetric(horizontal: 18, vertical: 8);
    return IntrinsicHeight(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(tabs.length, (i) {
          final isSelected = selectedIndex == i;
          return Flexible(
            child: GestureDetector(
              onTap: () => onTabSelected(i),
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 4),
                padding: tabPadding,
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? Theme.of(context).colorScheme.surface
                          : Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color:
                        isSelected
                            ? Theme.of(context).primaryColor
                            : Theme.of(context).colorScheme.outline,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        tabs[i]['label'] as String,
                        maxLines: 1,
                        style: AppTextStyles.heading(context).copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color:
                              isSelected
                                  ? Theme.of(context).primaryColor
                                  : Colors.grey[700],
                        ),
                      ),
                    ),
                    SizedBox(width: 6),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? Theme.of(context).primaryColor
                                : Colors.grey[300],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        tabs[i]['count'].toString(),
                        style: AppTextStyles.label(context).copyWith(
                          color: isSelected ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

