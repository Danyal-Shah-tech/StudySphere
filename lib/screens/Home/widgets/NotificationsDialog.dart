import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:hugeicons/hugeicons.dart';

class NotificationsDialog extends StatelessWidget {
  final String userId;
  final int markedCount;

  const NotificationsDialog({
    super.key,
    required this.userId,
    required this.markedCount,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Notifications'),
      content: SizedBox(
        width: 320,
        height: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: show how many were just marked as read and that we show last 24h
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Text(
                'Showing recent notifications (last 24h). Marked $markedCount unread as read.',
                style: AppTextStyles.subtitle(context).copyWith(fontSize: 12),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: StreamBuilder(
                // Limit to notifications from the last 24 hours and max 20 items
                stream:
                    FirebaseFirestore.instance
                        .collection('users')
                        .doc(userId)
                        .collection('notifications')
                        .where(
                          'timestamp',
                          isGreaterThan: Timestamp.fromDate(
                            DateTime.now().subtract(const Duration(days: 1)),
                          ),
                        )
                        .orderBy('timestamp', descending: true)
                        .limit(20)
                        .snapshots(),
                builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text('No notifications.'));
                  }
                  final docs = snapshot.data!.docs;
                  return ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final data = docs[i].data() as Map<String, dynamic>;
                      final title = data['title'] ?? 'Notification';
                      final body = data['body'] ?? '';
                      final ts =
                          data['timestamp'] != null
                              ? (data['timestamp'] as Timestamp).toDate()
                              : null;
                      // Show time only (HH:mm) to preserve content width
                      final timeStr =
                          ts != null
                              ? '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}'
                              : '';
                      return ListTile(
                        leading: HugeIcon(
                          icon: HugeIcons.strokeRoundedNotification01,
                          size: 24,
                          color: Theme.of(context).iconTheme.color,
                        ),
                        title: Text(
                          title,
                          style: AppTextStyles.heading(
                            context,
                          ).copyWith(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(body),
                        trailing:
                            ts != null
                                ? Text(
                                  timeStr,
                                  style: AppTextStyles.muted(
                                    context,
                                  ).copyWith(fontSize: 11, color: Colors.grey),
                                )
                                : null,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

