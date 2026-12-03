import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/UserModel.dart';

/// Fetches recent quiz attempts (last 3)
Future<List<String>> getRecentQuizActivity() async {
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser == null || currentUser.uid.isEmpty) return [];
  List<String> activity = [];
  final quizSnap =
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('quizAttempts')
          .orderBy('date', descending: true)
          .limit(3)
          .get();
  for (var doc in quizSnap.docs) {
    final data = doc.data();
    if (data['date'] != null) {
      DateTime d = (data['date'] as Timestamp).toDate();
      activity.add(
        'Completed a quiz on ${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      );
    }
  }
  return activity;
}

class AppDataProvider extends ChangeNotifier {
  /// Returns the count of activities (notes, quizzes, summaries) from the last 7 days
  Future<int> getWeeklyActivityCount() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.uid.isEmpty) return 0;
    if (_notes == null) {
      await fetchAllData();
    }
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 6));
    // Use a set to track unique days with activity
    final Set<String> activeDays = {};

    // Notes
    final notesList = _notes ?? [];
    for (var note in notesList) {
      if (note['timestamp'] != null) {
        DateTime d;
        if (note['timestamp'] is Timestamp) {
          d = (note['timestamp'] as Timestamp).toDate();
        } else if (note['timestamp'] is DateTime) {
          d = note['timestamp'];
        } else {
          continue;
        }
        if (!d.isBefore(weekAgo)) {
          final key =
              "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
          activeDays.add(key);
        }
      }
    }

    // Quizzes
    final quizSnap =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('quizAttempts')
            .orderBy('date', descending: true)
            .get();
    for (var doc in quizSnap.docs) {
      final data = doc.data();
      if (data['date'] != null) {
        DateTime d = (data['date'] as Timestamp).toDate();
        if (!d.isBefore(weekAgo)) {
          final key =
              "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
          activeDays.add(key);
        }
      }
    }

    // Summaries
    final summarySnap =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('activityLog')
            .where('type', isEqualTo: 'summary')
            .orderBy('timestamp', descending: true)
            .get();
    for (var doc in summarySnap.docs) {
      final data = doc.data();
      if (data['timestamp'] != null) {
        DateTime d = (data['timestamp'] as Timestamp).toDate();
        if (!d.isBefore(weekAgo)) {
          final key =
              "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
          activeDays.add(key);
        }
      }
    }

    // Return the number of unique days with activity in the last 7 days
    return activeDays.length;
  }

  int _totalStudyMinutes = 0;
  int get totalStudyMinutes => _totalStudyMinutes;

  /// Fetches recent quiz attempts (last 3)
  Future<List<String>> getRecentQuizActivity() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return [];
    List<String> activity = [];
    final quizSnap =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('quizAttempts')
            .orderBy('date', descending: true)
            .limit(3)
            .get();
    for (var doc in quizSnap.docs) {
      final data = doc.data();
      if (data['date'] != null) {
        DateTime d = (data['date'] as Timestamp).toDate();
        activity.add(
          'Completed a quiz on ${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        );
      }
    }
    return activity;
  }

  UserModel? _user;
  List<dynamic>? _notes;
  bool _isLoading = false;

  UserModel? get user => _user;
  List<dynamic>? get notes => _notes;
  bool get isLoading => _isLoading;

  /// Returns a list of 7 values (one per day, oldest to newest) for study minutes, quizzes, and notes uploaded
  Future<Map<String, List<int>>> getWeeklyActivity() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return {
        'studyMinutes': List.filled(7, 0),
        'quizzesTaken': List.filled(7, 0),
        'notesUploaded': List.filled(7, 0),
      };
    }

    // Prepare date keys for last 7 days
    DateTime now = DateTime.now();
    List<DateTime> days = List.generate(
      7,
      (i) => DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: 6 - i)),
    );
    List<String> dayKeys =
        days
            .map(
              (d) =>
                  "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}",
            )
            .toList();

    // Study Minutes: Use per-day data from studyMinutesByDay
    final userDoc =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();
    Map<String, dynamic> userData = userDoc.data() ?? {};
    Map<String, int> studyMap = {for (var k in dayKeys) k: 0};

    // Only use actual per-day data, don't fallback to distributing total
    for (final k in dayKeys) {
      String flatKey = 'studyMinutesByDay.$k';
      if (userData.containsKey(flatKey)) {
        final v = userData[flatKey];
        studyMap[k] = v is int ? v : int.tryParse(v.toString()) ?? 0;
      }
    }

    // Quizzes: Assume you store a 'quizAttempts' subcollection with {date}
    Map<String, int> quizMap = {for (var k in dayKeys) k: 0};
    final quizSnap =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('quizAttempts')
            .where('date', isGreaterThanOrEqualTo: days.first)
            .get();
    for (var doc in quizSnap.docs) {
      final data = doc.data();
      if (data['date'] != null) {
        DateTime d = (data['date'] as Timestamp).toDate();
        String key =
            "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
        if (quizMap.containsKey(key)) quizMap[key] = (quizMap[key] ?? 0) + 1;
      }
    }

    // Notes: Use notes fetched in _notes, filter by timestamp
    Map<String, int> notesMap = {for (var k in dayKeys) k: 0};
    final notesList = _notes ?? [];
    for (var note in notesList) {
      if (note['timestamp'] != null) {
        DateTime d;
        if (note['timestamp'] is Timestamp) {
          d = (note['timestamp'] as Timestamp).toDate();
        } else if (note['timestamp'] is DateTime) {
          d = note['timestamp'];
        } else {
          continue;
        }
        String key =
            "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
        if (notesMap.containsKey(key)) notesMap[key] = (notesMap[key] ?? 0) + 1;
      }
    }

    return {
      'studyMinutes': dayKeys.map((k) => studyMap[k] ?? 0).toList(),
      'quizzesTaken': dayKeys.map((k) => quizMap[k] ?? 0).toList(),
      'notesUploaded': dayKeys.map((k) => notesMap[k] ?? 0).toList(),
    };
  }

  Future<void> fetchAllData() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null && currentUser.uid.isNotEmpty) {
      // Set loading state safely
      _isLoading = true;
      // Use microtask to defer notifyListeners to avoid calling during build
      Future.microtask(() => notifyListeners());

      // Fetch user profile
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid);
      final userDoc = await userRef.get();
      Map<String, dynamic> userData = userDoc.data() ?? {};

      // Migration: Ensure points, streak, badges, quizzesTaken fields exist
      bool needsUpdate = false;
      if (!userData.containsKey('points')) {
        userData['points'] = 0;
        needsUpdate = true;
      }
      if (!userData.containsKey('streak')) {
        userData['streak'] = 0;
        needsUpdate = true;
      }
      if (!userData.containsKey('badges')) {
        userData['badges'] = <String>[];
        needsUpdate = true;
      }
      if (!userData.containsKey('quizzesTaken')) {
        userData['quizzesTaken'] = 0;
        needsUpdate = true;
      }
      if (!userData.containsKey('aiPoints')) {
        userData['aiPoints'] = 0;
        needsUpdate = true;
      }
      if (needsUpdate) {
        await userRef.update({
          'points': userData['points'],
          'aiPoints': userData['aiPoints'],
          'streak': userData['streak'],
          'badges': userData['badges'],
          'quizzesTaken': userData['quizzesTaken'],
        });
      }

      // Use studyMinutes from Firestore if present, else sum studyMinutesByDay
      int totalMinutes = 0;
      if (userData.containsKey('studyMinutes') &&
          userData['studyMinutes'] != null) {
        totalMinutes =
            userData['studyMinutes'] is int
                ? userData['studyMinutes']
                : int.tryParse(userData['studyMinutes'].toString()) ?? 0;
      } else if (userData.containsKey('studyMinutesByDay')) {
        final map = userData['studyMinutesByDay'];
        if (map is Map) {
          map.forEach((k, v) {
            if (v is int) {
              totalMinutes += v;
            } else if (v != null) {
              totalMinutes += int.tryParse(v.toString()) ?? 0;
            }
          });
        }
      }
      if (_totalStudyMinutes != totalMinutes) {
        _totalStudyMinutes = totalMinutes;
      }
      // Badge enforcement: ensure badges are correct for current points
      int points = userData['points'] ?? 0;
      List<String> badges =
          userData['badges'] is List
              ? List<String>.from(userData['badges'])
              : [];
      bool changed = false;
      // Award badges at 100, 250, 500, 1000, 2000 points (updated thresholds)
      if (points >= 100 && !badges.contains('Starter')) {
        badges.add('Starter');
        changed = true;
      }
      if (points >= 250 && !badges.contains('Achiever')) {
        badges.add('Achiever');
        changed = true;
      }
      if (points >= 500 && !badges.contains('Pro')) {
        badges.add('Pro');
        changed = true;
      }
      if (points >= 1000 && !badges.contains('Master')) {
        badges.add('Master');
        changed = true;
      }
      if (points >= 2000 && !badges.contains('Legend')) {
        badges.add('Legend');
        changed = true;
      }
      if (changed) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .update({'badges': badges});
        userData['badges'] = badges;
      }
      // Ensure uid is set from the authenticated user (userDoc.data() doesn't include the document id)
      _user = UserModel.fromMap({...userData, 'uid': currentUser.uid});

      // Streak: if lastLogin is earlier than today, update streak
      try {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        DateTime? lastLoginDay;
        if (userData['lastLogin'] != null) {
          final ll = userData['lastLogin'];
          if (ll is Timestamp) {
            final d = ll.toDate();
            lastLoginDay = DateTime(d.year, d.month, d.day);
          } else if (ll is DateTime) {
            lastLoginDay = DateTime(ll.year, ll.month, ll.day);
          }
        }
        if (lastLoginDay == null || today.difference(lastLoginDay).inDays > 0) {
          // Only update streak once per new day. We pass whether user studied today; updateStreak currently ignores this flag but keep for future compatibility.
          final studied = await hasStudiedToday();
          await updateStreak(didStudyToday: studied);
        }
      } catch (e) {
        // Non-fatal: proceed even if streak update failed
        print('Streak update check failed: $e');
      }

      // Fetch notes
      final notesSnapshot =
          await FirebaseFirestore.instance
              .collection('notes')
              .where('userId', isEqualTo: currentUser.uid)
              .get();
      _notes = notesSnapshot.docs.map((doc) => doc.data()).toList();
    }
    _isLoading = false;
    // Use microtask to defer notifyListeners to avoid calling during build
    Future.microtask(() => notifyListeners());
  }

  void clear() {
    _user = null;
    _notes = null;
    _isLoading = false;
    Future.microtask(() => notifyListeners());
  }

  /// Increment user points and check for badge awards
  Future<void> incrementPoints(int amount) async {
    if (_user == null) return;
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(_user!.uid);
    int newPoints = _user!.points + amount;
    List<String> newBadges = List<String>.from(_user!.badges);
    // Award badges at updated thresholds (100, 250, 500, 1000, 2000)
    if (newPoints >= 100 && !newBadges.contains('Starter')) {
      newBadges.add('Starter');
    }
    if (newPoints >= 250 && !newBadges.contains('Achiever')) {
      newBadges.add('Achiever');
    }
    if (newPoints >= 500 && !newBadges.contains('Pro')) newBadges.add('Pro');
    if (newPoints >= 1000 && !newBadges.contains('Master')) {
      newBadges.add('Master');
    }
    if (newPoints >= 2000 && !newBadges.contains('Legend')) {
      newBadges.add('Legend');
    }
    await userRef.update({'points': newPoints, 'badges': newBadges});
    _user = UserModel(
      uid: _user!.uid,
      displayName: _user!.displayName,
      email: _user!.email,
      role: _user!.role,
      profileImageUrl: _user!.profileImageUrl,
      status: _user!.status,
      points: newPoints,
      streak: _user!.streak,
      badges: newBadges,
    );
    notifyListeners();
  }

  /// Update streak - based on daily login (automatically incremented per day)
  /// This is now independent of study time - just login daily to maintain streak
  Future<void> updateStreak({required bool didStudyToday}) async {
    // Determine UID: prefer provider's _user, fall back to FirebaseAuth currentUser
    String? uid = _user?.uid;
    if (uid == null || uid.isEmpty) {
      final authUser = FirebaseAuth.instance.currentUser;
      uid = authUser?.uid;
    }
    if (uid == null || uid.isEmpty) {
      // Cannot proceed without a valid UID
      print('updateStreak aborted: no authenticated user UID available');
      return;
    }
    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
    final userDoc = await userRef.get();
    final userData = userDoc.data() ?? {};
    int newStreak = _user!.streak;
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime? lastLogin;
    if (userData['lastLogin'] != null) {
      lastLogin = (userData['lastLogin'] as Timestamp).toDate();
      lastLogin = DateTime(lastLogin.year, lastLogin.month, lastLogin.day);
    }

    // Determine current streak value safely
    int currentStreak =
        _user?.streak ??
        (userData['streak'] is int
            ? userData['streak']
            : (userData['streak'] != null
                ? int.tryParse(userData['streak'].toString()) ?? 0
                : 0));

    if (lastLogin == null) {
      // First login ever, start streak at 1
      newStreak = 1;
    } else {
      final diff = today.difference(lastLogin).inDays;
      if (diff == 0) {
        // Same day, no change to streak
        return;
      } else if (diff == 1) {
        // Consecutive day - increment streak
        newStreak = currentStreak + 1;
      } else if (diff > 1) {
        // Skipped days - reset streak to 1
        newStreak = 1;
      } else {
        // diff < 0: System clock issue, keep streak unchanged
        return;
      }
    }

    await userRef.update({
      'streak': newStreak,
      'lastLogin': Timestamp.fromDate(today),
    });
    // Update local _user model (keep existing fields when present)
    final existingUid = _user?.uid ?? uid;
    _user = UserModel(
      uid: existingUid,
      displayName: _user?.displayName ?? '',
      email: _user?.email ?? '',
      role: _user?.role ?? '',
      profileImageUrl: _user?.profileImageUrl,
      status: _user?.status,
      points: _user?.points ?? 0,
      streak: newStreak,
      badges: _user?.badges ?? [],
      lastLogin: today,
    );
    notifyListeners();
  }

  /// Check if user has studied today (has any study minutes)
  Future<bool> hasStudiedToday() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return false;

    final now = DateTime.now();
    final todayKey =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    final userDoc =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();

    final userData = userDoc.data() ?? {};
    final studyToday = userData['studyMinutesByDay.$todayKey'] ?? 0;
    return studyToday > 0;
  }

  /// Award a custom badge
  Future<void> awardBadge(String badgeName) async {
    if (_user == null) return;
    if (_user!.badges.contains(badgeName)) return;
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(_user!.uid);
    List<String> newBadges = List<String>.from(_user!.badges)..add(badgeName);
    await userRef.update({'badges': newBadges});
    _user = UserModel(
      uid: _user!.uid,
      displayName: _user!.displayName,
      email: _user!.email,
      role: _user!.role,
      profileImageUrl: _user!.profileImageUrl,
      status: _user!.status,
      points: _user!.points,
      streak: _user!.streak,
      badges: newBadges,
    );
    notifyListeners();
  }

  /// Fetches recent activity (notes, quizzes, summaries) sorted by timestamp (last 5)
  Future<List<String>> getRecentActivity() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return [];
    // Ensure notes are loaded
    if (_notes == null) {
      await fetchAllData();
    }
    List<_ActivityItem> items = [];

    // Fetch recent notes (from _notes, already loaded)
    final notesList = _notes ?? [];
    for (var note in notesList) {
      if (note['timestamp'] != null) {
        DateTime d;
        if (note['timestamp'] is Timestamp) {
          d = (note['timestamp'] as Timestamp).toDate();
        } else if (note['timestamp'] is DateTime) {
          d = note['timestamp'];
        } else {
          continue;
        }
        items.add(
          _ActivityItem(
            timestamp: d,
            description: 'Uploaded note: ' + (note['title'] ?? 'Untitled'),
          ),
        );
      }
    }

    // Fetch recent quiz attempts (last 5)
    final quizSnap =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('quizAttempts')
            .orderBy('date', descending: true)
            .limit(5)
            .get();
    for (var doc in quizSnap.docs) {
      final data = doc.data();
      if (data['date'] != null) {
        DateTime d = (data['date'] as Timestamp).toDate();
        items.add(
          _ActivityItem(
            timestamp: d,
            description:
                'Completed a quiz on '
                '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
          ),
        );
      }
    }

    // Fetch recent summary generations (last 5)
    final summarySnap =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('activityLog')
            .where('type', isEqualTo: 'summary')
            .orderBy('timestamp', descending: true)
            .limit(5)
            .get();
    for (var doc in summarySnap.docs) {
      final data = doc.data();
      if (data['timestamp'] != null) {
        DateTime d = (data['timestamp'] as Timestamp).toDate();
        String subject = data['subject']?.toString() ?? '';
        items.add(
          _ActivityItem(
            timestamp: d,
            description:
                'Generated summary${subject.isNotEmpty ? ' for $subject' : ''} on '
                '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
          ),
        );
      }
    }

    // Sort all items by timestamp descending, take top 5
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items.take(5).map((e) => e.description).toList();
  }
}

class _ActivityItem {
  final DateTime timestamp;
  final String description;
  _ActivityItem({required this.timestamp, required this.description});
}

