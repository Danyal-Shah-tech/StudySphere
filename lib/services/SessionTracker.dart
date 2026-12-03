import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

/// Tracks the user's session time (foreground only) and updates Firestore.
class SessionTracker with WidgetsBindingObserver {
  DateTime? _sessionStart;
  Timer? _timer;
  int _secondsAccumulated = 0;
  bool _isActive = false;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _sessionStart = DateTime.now();
    _isActive = true;
    // Update every 30 seconds for better accuracy
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _updateMinutes(),
    );
  }

  void stop() {
    _updateMinutes(force: true);
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _sessionStart = null;
    _isActive = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      // App is not active, stop tracking
      _updateMinutes(force: true);
      _sessionStart = null;
      _isActive = false;
    } else if (state == AppLifecycleState.resumed && _isActive) {
      // App is resumed, restart tracking
      _sessionStart = DateTime.now();
    }
  }

  void _updateMinutes({bool force = false}) async {
    if (_sessionStart == null || !_isActive) return;
    final now = DateTime.now();
    final seconds = now.difference(_sessionStart!).inSeconds;
    _secondsAccumulated += seconds;
    _sessionStart = now;

    // Update when accumulated 30+ seconds or forced
    if (_secondsAccumulated >= 30 || force) {
      final minutes = (_secondsAccumulated / 60).floor();
      if (minutes > 0) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          final todayKey =
              "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
                'studyMinutes': FieldValue.increment(minutes),
                'studyMinutesByDay.$todayKey': FieldValue.increment(minutes),
              }, SetOptions(merge: true));
        }
        _secondsAccumulated -= minutes * 60;
      }
    }
  }
}
