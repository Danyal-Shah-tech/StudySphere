import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../FirebaseOptions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:study_sphere_1/screens/Profile/ChatPage.dart';
import 'package:study_sphere_1/screens/Groups/GroupChatPage.dart';

// Define a global navigator key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class NotificationInitializer {
  static Future<void> initializeFirebaseAndFCMOnly() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Initialize FCM and request permissions
    final fcm = FirebaseMessaging.instance;
    await AppNotificationService.requestPermissions();

    // Get FCM token and store in Firestore (best-effort, non-blocking)
    String? fcmToken;
    try {
      // Keep the token retrieval from blocking app startup forever
      fcmToken = await fcm.getToken().timeout(const Duration(seconds: 10));
      debugPrint('FCM token retrieved: $fcmToken');
    } catch (e) {
      // Common reason: Google Play services unavailable on emulator/device
      debugPrint('FCM token retrieval failed (will continue): $e');
      fcmToken = null;
    }

    if (fcmToken != null) {
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null && currentUser.uid.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .set({'fcmToken': fcmToken}, SetOptions(merge: true));
        }
      } catch (e) {
        debugPrint('Storing FCM token failed: $e');
      }
    }

    // Handle token refresh (best-effort)
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null && currentUser.uid.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .set({'fcmToken': newToken}, SetOptions(merge: true));
        }
      } catch (e) {
        debugPrint('Storing refreshed FCM token failed: $e');
      }
    });

    // Set up background message handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }
}

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Background message received. Avoid printing to console in production.
}

class AppNotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize(BuildContext context) async {
    // Android initialization
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    // iOS initialization
    const DarwinInitializationSettings iosInit = DarwinInitializationSettings();
    // Initialization settings
    const InitializationSettings initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap
        if (details.payload != null) {
          final data = details.payload!;

          // Handle chat notifications: payload = 'chat|friendId|friendName|friendPhotoUrl'
          if (data.startsWith('chat|')) {
            final parts = data.split('|');
            if (parts.length >= 4) {
              final friendId = parts[1];
              final friendName = parts[2];
              final friendPhotoUrl = parts[3] != 'null' ? parts[3] : null;
              navigatorKey.currentState?.push(
                MaterialPageRoute(
                  builder:
                      (context) => ChatPage(
                        userId: FirebaseAuth.instance.currentUser!.uid,
                        friendId: friendId,
                        friendName: friendName,
                        friendPhotoUrl: friendPhotoUrl,
                      ),
                ),
              );
            }
          }
          // Handle group notifications: payload = 'group|groupId|groupName'
          else if (data.startsWith('group|')) {
            final parts = data.split('|');
            if (parts.length >= 3) {
              final groupId = parts[1];
              final groupName = parts[2];
              navigatorKey.currentState?.push(
                MaterialPageRoute(
                  builder:
                      (context) =>
                          GroupChatPage(groupId: groupId, groupName: groupName),
                ),
              );
            }
          }
        }
      },
    );

    // Foreground message handler
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        String? payload;

        // Handle chat notifications
        if (message.data['type'] == 'chat') {
          final friendId = message.data['senderId'] ?? '';
          final friendName = message.data['senderName'] ?? '';
          final friendPhotoUrl = message.data['senderPhotoUrl'] ?? '';
          payload = 'chat|$friendId|$friendName|$friendPhotoUrl';
        }
        // Handle group notifications
        else if (message.data['type'] == 'group') {
          final groupId = message.data['groupId'] ?? '';
          final groupName = notification.title ?? 'Group Message';
          payload = 'group|$groupId|$groupName';
        }

        showLocalNotification(
          notification.title,
          notification.body,
          payload: payload,
        );
      }
    });

    // Handle notification tap when app is in background/terminated
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      // Handle chat notifications
      if (message.data['type'] == 'chat') {
        final friendId = message.data['senderId'] ?? '';
        final friendName = message.data['senderName'] ?? '';
        final friendPhotoUrl = message.data['senderPhotoUrl'] ?? '';
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder:
                (context) => ChatPage(
                  userId: FirebaseAuth.instance.currentUser!.uid,
                  friendId: friendId,
                  friendName: friendName,
                  friendPhotoUrl: friendPhotoUrl,
                ),
          ),
        );
      }
      // Handle group notifications
      else if (message.data['type'] == 'group') {
        final groupId = message.data['groupId'] ?? '';
        final groupName = message.notification?.title ?? 'Group';
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder:
                (context) =>
                    GroupChatPage(groupId: groupId, groupName: groupName),
          ),
        );
      }
    });
  }

  static Future<void> showLocalNotification(
    String? title,
    String? body, {
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'default_channel',
          'General Notifications',
          channelDescription: 'General app notifications',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
        );
    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );
    await _localNotifications.show(
      0,
      title ?? 'Notification',
      body ?? '',
      details,
      payload: payload,
    );
  }

  static Future<void> requestPermissions() async {
    await FirebaseMessaging.instance.requestPermission();
  }
}

