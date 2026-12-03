import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:fl_chart/fl_chart.dart';

class AdminAnalyticsProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<FlSpot> spots = [];
  List<String> labels = [];
  bool loading = false;
  String? error;

  AdminAnalyticsProvider() {
    loadLast7DaysRegistrations();
    // Keep the chart up-to-date: listen for user collection changes and refresh.
    _db.collection('users').snapshots().listen((_) {
      // Fire-and-forget refresh; callers will be notified by provider
      loadLast7DaysRegistrations();
    });
  }

  Future<void> loadLast7DaysRegistrations() async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      // Generate midnight timestamps for the last 7 days, oldest first
      final base = DateTime(now.year, now.month, now.day);
      final days = List.generate(
        7,
        (i) => base.subtract(Duration(days: 6 - i)),
      );

      final counts = <int>[];

      // First try the efficient server-side range queries assuming a `createdAt` Timestamp field.
      bool usedCreatedAtQuery = true;
      try {
        for (final day in days) {
          final start = Timestamp.fromDate(
            DateTime(day.year, day.month, day.day),
          );
          final end = Timestamp.fromDate(
            DateTime(day.year, day.month, day.day).add(const Duration(days: 1)),
          );
          final snap =
              await _db
                  .collection('users')
                  .where('createdAt', isGreaterThanOrEqualTo: start)
                  .where('createdAt', isLessThan: end)
                  .get();
          counts.add(snap.size);
        }
      } catch (e) {
        // If the query fails (maybe field doesn't exist/indexed), fallback to client-side scan.
        usedCreatedAtQuery = false;
      }

      if (!usedCreatedAtQuery || counts.every((c) => c == 0)) {
        // Fallback: fetch recent users and compute counts client-side.
        // Fallback: fetch users and compute counts client-side.
        final docs = await _db.collection('users').get();

        // Initialize counts map for the 7 target days
        final countsMap = Map<String, int>.fromIterables(
          days.map((d) => _dayKey(d)),
          List.filled(days.length, 0),
        );

        for (final doc in docs.docs) {
          DateTime? created;
          final data = doc.data();
          // Try common field names and types
          if (data.containsKey('createdAt') && data['createdAt'] is Timestamp) {
            created = (data['createdAt'] as Timestamp).toDate();
          } else if (data.containsKey('joined') && data['joined'] is String) {
            created = DateTime.tryParse(data['joined'] as String);
          } else if (data.containsKey('joinedAt') &&
              data['joinedAt'] is Timestamp) {
            created = (data['joinedAt'] as Timestamp).toDate();
          } else if (data.containsKey('created_at') &&
              data['created_at'] is String) {
            created = DateTime.tryParse(data['created_at'] as String);
          } else if (data.containsKey('createdAt') &&
              data['createdAt'] is String) {
            created = DateTime.tryParse(data['createdAt'] as String);
          }

          if (created == null) continue;

          for (final day in days) {
            final key = _dayKey(day);
            if (_isSameDay(created, day)) {
              countsMap[key] = (countsMap[key] ?? 0) + 1;
            }
          }
        }

        counts.clear();
        for (final day in days) {
          counts.add(countsMap[_dayKey(day)] ?? 0);
        }
      }

      labels = days.map((d) => '${d.month}/${d.day}').toList();
      spots = List.generate(
        counts.length,
        (i) => FlSpot(i.toDouble(), counts[i].toDouble()),
      );
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> refresh() async {
    await loadLast7DaysRegistrations();
  }
}
