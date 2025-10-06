// user_app/lib/main.dart
import 'dart:isolate';
import 'dart:developer';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'screens/user_form_screen.dart';

// Global variables for callback
late SendPort? _mainSendPort;
bool _firebaseInitialized = false;
String? _currentUserId;

// This needs to be a top-level function with the pragma annotation
@pragma('vm:entry-point')
void notificationCallback(NotificationEvent event) async {
  log('📩 Native notification received: ${event.title}');

  try {
    // Initialize Firebase in isolate if not already done
    if (!_firebaseInitialized) {
      try {
        await Firebase.initializeApp();
        _firebaseInitialized = true;
        log('✅ Firebase initialized in callback isolate');
      } catch (e) {
        log('❌ Firebase initialization failed in callback: $e');
      }
    }

    // Method 1: Try to send to main isolate
    final sendPort = IsolateNameServer.lookupPortByName('notification_port');
    if (sendPort != null) {
      final notificationData = {
        'title': event.title ?? 'No Title',
        'body': event.text ?? 'No Content',
        'packageName': event.packageName ?? 'Unknown',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'appName': event.packageName ?? 'Unknown App',
        'notificationId': event.id?.toString() ?? '',
      };

      sendPort.send(notificationData);
      log('✅ Notification sent to main isolate: ${event.title}');
      return;
    }

    // Method 2: Direct Firebase upload as fallback
    if (_firebaseInitialized && _currentUserId != null) {
      await _processNotificationDirectly(event);
    } else {
      log('❌ Cannot process notification - Firebase not initialized or no user ID');
    }
  } catch (e) {
    log('❌ Error in notification callback: $e');
  }
}

// Helper function to process notifications when port isn't available
Future<void> _processNotificationDirectly(NotificationEvent event) async {
  try {
    final notification = {
      'title': event.title ?? 'No Title',
      'body': event.text ?? 'No Content',
      'package': event.packageName ?? 'Unknown',
      'timestamp': Timestamp.fromDate(DateTime.now()),
      'appName': event.packageName,
      'userId': _currentUserId,
      'deviceId': 'device_${DateTime.now().millisecondsSinceEpoch}',
    };

    await FirebaseFirestore.instance
        .collection('notifications')
        .add(notification);

    log('✅ Notification processed directly via Firebase');
  } catch (e) {
    log('❌ Error processing notification directly: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase first
  try {
    await Firebase.initializeApp();
    log('✅ Firebase initialized in main');
  } catch (e) {
    log('❌ Firebase initialization error: $e');
  }

  // Set up isolate communication
  final receivePort = ReceivePort();

  try {
    IsolateNameServer.removePortNameMapping('notification_port');
    final registered = IsolateNameServer.registerPortWithName(
      receivePort.sendPort,
      'notification_port',
    );

    if (registered) {
      log('✅ Isolate port registered successfully');
      _mainSendPort = receivePort.sendPort;
    }
  } catch (e) {
    log('❌ Port registration error: $e');
  }

  // Listen for messages from the callback
  receivePort.listen((message) async {
    log('📨 Received message in main isolate');

    if (message is Map<String, dynamic>) {
      try {
        // Get current user ID from SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        _currentUserId = prefs.getString('current_user_id');

        if (_currentUserId != null) {
          final notification = {
            'title': message['title'],
            'body': message['body'],
            'package': message['packageName'],
            'timestamp': Timestamp.fromDate(DateTime.now()),
            'appName': message['appName'],
            'userId': _currentUserId,
            'deviceId': 'device_${DateTime.now().millisecondsSinceEpoch}',
          };

          await FirebaseFirestore.instance
              .collection('notifications')
              .add(notification);

          log('✅ Notification uploaded to Firebase from main: ${message['title']}');
        }
      } catch (e) {
        log('❌ Error processing notification in main isolate: $e');
      }
    }
  });

  // Initialize the notification listener
  await _initializeNotificationListener();

  runApp(const MyApp());
}

Future<void> _initializeNotificationListener() async {
  int retryCount = 0;
  const maxRetries = 3;

  while (retryCount < maxRetries) {
    try {
      log('Attempting to initialize NotificationsListener (attempt ${retryCount + 1})');

      await NotificationsListener.initialize(
        callbackHandle: notificationCallback,
      );
      log('✅ NotificationsListener initialized');

      await Future.delayed(const Duration(milliseconds: 500));

      break;
    } catch (e) {
      retryCount++;
      log('❌ NotificationsListener initialization error (attempt $retryCount): $e');

      if (retryCount < maxRetries) {
        log('Retrying in 2 seconds...');
        await Future.delayed(const Duration(seconds: 2));
      }
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Secret Service User',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      home: const UserFormScreen(),
    );
  }
}