import 'dart:io';
import 'package:flutter/material.dart';

class ConnectivityHelper {
  static Future<bool> hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('example.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static void showOfflineMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Connect to the internet to use this feature'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
      ),
    );
  }

  static Future<bool> checkConnectionAndNotify(BuildContext context) async {
    final hasConnection = await hasInternetConnection();
    if (!hasConnection) {
      showOfflineMessage(context);
    }
    return hasConnection;
  }
}
