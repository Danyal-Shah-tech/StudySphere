import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class GroupCard extends StatelessWidget {
  final String name;
  final String description;
  final String subject;
  final String createdAt;
  final String leadingLetter;
  final bool locked;
  final bool crown;
  final int badgeCount;
  final String imageUrl;
  final int membersCount;
  final bool isMember;
  final VoidCallback onOpen;
  final VoidCallback onJoin;
  final VoidCallback onLeave;

  const GroupCard({
    super.key,
    required this.name,
    required this.description,
    required this.subject,
    required this.createdAt,
    required this.leadingLetter,
    required this.locked,
    required this.crown,
    required this.badgeCount,
    required this.imageUrl,
    required this.membersCount,
    required this.isMember,
    required this.onOpen,
    required this.onJoin,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardColor = theme.cardColor;
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;

    return Card(
      elevation: 1,
      color: cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isMember ? onOpen : onJoin,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: primary,
                        backgroundImage:
                            imageUrl.isNotEmpty
                                ? CachedNetworkImageProvider(imageUrl)
                                    as ImageProvider
                                : null,
                        child:
                            imageUrl.isEmpty
                                ? Text(
                                  leadingLetter,
                                  style: AppTextStyles.heading(
                                    context,
                                  ).copyWith(
                                    color: onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                                : null,
                      ),
                      if (crown)
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.amber,
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(2),
                            child: const Icon(
                              Icons.emoji_events,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (locked) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.lock,
                                size: 16,
                                color: Theme.of(
                                  context,
                                ).colorScheme.secondary.withOpacity(0.7),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Theme.of(context).hintColor),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Chip(
                          label: Text(
                            subject,
                            style: Theme.of(
                              context,
                            ).textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          backgroundColor: primary,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          side: BorderSide.none,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: isMember ? onOpen : onJoin,
                    child: Column(
                      children: [
                        if (badgeCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE74C3C),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$badgeCount',
                              style: AppTextStyles.label(context).copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        const SizedBox(height: 6),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!isMember)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onJoin,
                        icon: const Icon(Icons.group_add, size: 18),
                        label: const Text('Join'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

