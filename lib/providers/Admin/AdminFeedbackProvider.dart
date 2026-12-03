import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminFeedback {
  final String id;
  final String userEmail;
  final String suggestion;
  final String status;
  final String? adminResponse;
  final int rating;
  final List<dynamic> tags;
  final DateTime timestamp;

  AdminFeedback({
    required this.id,
    required this.userEmail,
    required this.suggestion,
    required this.status,
    required this.adminResponse,
    required this.rating,
    required this.tags,
    required this.timestamp,
  });
}

class AdminFeedbackProvider with ChangeNotifier {
  int get pendingFeedbackCount =>
      _feedbacks.where((f) => f.status == 'pending').length;
  List<AdminFeedback> _feedbacks = [];
  bool _loading = true;
  String? _error;

  List<AdminFeedback> get feedbacks => _feedbacks;
  bool get loading => _loading;
  String? get error => _error;

  AdminFeedbackProvider() {
    setupRealtimeListener();
  }

  void setupRealtimeListener() {
    _loading = true;
    _error = null;
    notifyListeners();

    FirebaseFirestore.instance
        .collection('feedback')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen(
          (snap) {
            _processFeedbackSnapshot(snap);
          },
          onError: (e) {
            _error = e.toString();
            _loading = false;
            notifyListeners();
          },
        );
  }

  void _processFeedbackSnapshot(QuerySnapshot snap) {
    try {
      _feedbacks =
          snap.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return AdminFeedback(
              id: doc.id,
              userEmail: data['userEmail'] ?? '',
              suggestion: data['suggestion'] ?? '',
              status: data['status'] ?? 'pending',
              adminResponse: data['adminResponse'],
              rating: data['rating'] ?? 0,
              tags: data['tags'] ?? [],
              timestamp:
                  (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
            );
          }).toList();
      _loading = false;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshFeedbacks() async {
    _loading = true;
    notifyListeners();
    try {
      final snap =
          await FirebaseFirestore.instance
              .collection('feedback')
              .orderBy('timestamp', descending: true)
              .get();
      _processFeedbackSnapshot(snap);
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> sendReply(String feedbackId, String reply) async {
    final docRef = FirebaseFirestore.instance
        .collection('feedback')
        .doc(feedbackId);

    // Only update the feedback document with the admin reply/status.
    // Server-side functions will create notifications to ensure a single source of truth
    // and avoid duplicate notifications when multiple admin interfaces exist.
    await docRef.update({'adminResponse': reply, 'status': 'done'});
  }

  Future<void> deleteFeedback(String feedbackId) async {
    await FirebaseFirestore.instance
        .collection('feedback')
        .doc(feedbackId)
        .delete();
    // Real-time listener will automatically update
  }
}
