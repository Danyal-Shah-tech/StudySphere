import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String? title;
  final String? body;
  final DateTime timestamp;
  final bool read;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.read = false,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    return AppNotification(
      id: id,
      title: data['title'] as String?,
      body: data['body'] as String?,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      read: data['read'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {'title': title, 'body': body, 'timestamp': timestamp, 'read': read};
  }
}
