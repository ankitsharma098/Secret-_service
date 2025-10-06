// user_main.dart - User App Entry Point
import 'dart:isolate';
import 'dart:developer';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:uuid/uuid.dart';
import 'bloc/notification_bloc.dart';
import 'user_home_screen.dart';
import 'model/notification_model.dart';
import 'repositories/notification_repository.dart';

// Global variables for callback
late SendPort? _mainSendPort;
bool _firebaseInitialized = false;
final Map<String, int> _notificationCache = {};
const int _cacheDurationMs = 5000;

@pragma('vm:entry-point')
void notificationCallback(NotificationEvent event) async {
  log('📩 Native notification received: ${event.title}');

  try {
    final notificationKey = _createNotificationKey(event);
    final currentTime = DateTime.now().millisecondsSinceEpoch;

    if (_notificationCache.containsKey(notificationKey)) {
      final lastSeen = _notificationCache[notificationKey]!;
      if (currentTime - lastSeen < _cacheDurationMs) {
        log('🔄 Duplicate notification ignored: ${event.title}');
        return;
      }
    }

    _notificationCache[notificationKey] = currentTime;
    _cleanNotificationCache(currentTime);

    if (!_firebaseInitialized) {
      try {
        await Firebase.initializeApp();
        _firebaseInitialized = true;
        log('✅ Firebase initialized in callback isolate');
      } catch (e) {
        log('❌ Firebase initialization failed in callback: $e');
      }
    }

    final sendPort = IsolateNameServer.lookupPortByName('notification_port');
    if (sendPort != null) {
      final notificationData = {
        'title': event.title ?? 'No Title',
        'body': event.text ?? 'No Content',
        'packageName': event.packageName ?? 'Unknown',
        'timestamp': currentTime,
        'appName': event.packageName ?? 'Unknown App',
        'notificationId': event.id?.toString() ?? '',
        'key': notificationKey,
      };

      sendPort.send(notificationData);
      log('✅ Notification sent to main isolate: ${event.title}');
      return;
    }

    if (_firebaseInitialized) {
      await _processNotificationDirectly(event);
    } else {
      log('❌ Cannot process notification - Firebase not initialized');
    }
  } catch (e) {
    log('❌ Error in notification callback: $e');
  }
}

String _createNotificationKey(NotificationEvent event) {
  final packageName = event.packageName ?? 'unknown';
  final title = event.title ?? 'no_title';
  final text = event.text ?? 'no_text';
  return '$packageName:$title:$text';
}

void _cleanNotificationCache(int currentTime) {
  final keysToRemove = <String>[];
  _notificationCache.forEach((key, timestamp) {
    if (currentTime - timestamp > _cacheDurationMs) {
      keysToRemove.add(key);
    }
  });
  for (final key in keysToRemove) {
    _notificationCache.remove(key);
  }
  if (keysToRemove.isNotEmpty) {
    log('🧹 Cleaned ${keysToRemove.length} old entries from notification cache');
  }
}

Future<void> _processNotificationDirectly(NotificationEvent event) async {
  try {
    final notification = NotificationData(
      id: const Uuid().v4(),
      title: event.title ?? 'No Title',
      body: event.text ?? 'No Content',
      packageName: event.packageName ?? 'Unknown',
      timestamp: DateTime.now(),
      appName: event.packageName,
    );

    await FirebaseFirestore.instance
        .collection('notifications')
        .add(notification.toFirestore());

    log('✅ Notification processed directly via Firebase');
  } catch (e) {
    log('❌ Error processing notification directly: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    log('✅ Firebase initialized in main');
  } catch (e) {
    log('❌ Firebase initialization error: $e');
  }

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
    } else {
      log('❌ Failed to register isolate port');
    }
  } catch (e) {
    log('❌ Port registration error: $e');
  }

  final Map<String, int> mainNotificationCache = {};
  const int mainCacheDuration = 3000;

  receivePort.listen((message) {
    log('📨 Received message in main isolate');

    if (message is Map<String, dynamic>) {
      try {
        final notificationKey = message['key'] ??
            '${message['packageName']}:${message['title']}:${message['body']}';
        final currentTime = DateTime.now().millisecondsSinceEpoch;

        if (mainNotificationCache.containsKey(notificationKey)) {
          final lastSeen = mainNotificationCache[notificationKey]!;
          if (currentTime - lastSeen < mainCacheDuration) {
            log('🔄 Duplicate notification ignored in main isolate: ${message['title']}');
            return;
          }
        }

        mainNotificationCache[notificationKey] = currentTime;
        mainNotificationCache.removeWhere(
              (key, timestamp) => currentTime - timestamp > mainCacheDuration,
        );

        final notification = NotificationData(
          id: const Uuid().v4(),
          title: message['title'] ?? 'No Title',
          body: message['body'] ?? 'No Content',
          packageName: message['packageName'] ?? 'Unknown',
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            message['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
          ),
          appName: message['appName'] ?? 'Unknown App',
        );

        FirebaseFirestore.instance
            .collection('notifications')
            .add(notification.toFirestore())
            .then((_) => log('✅ Notification uploaded to Firebase from main: ${notification.title}'))
            .catchError((e) => log('❌ Firebase upload error from main: $e'));

        NotificationRepository.instance?.injectNotification(notification);
      } catch (e) {
        log('❌ Error processing notification in main isolate: $e');
      }
    }
  });

  await _initializeNotificationListener();

  runApp(const UserApp());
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

      await NotificationsListener.registerEventHandle(notificationCallback);
      break;
    } catch (e) {
      retryCount++;
      log('❌ NotificationsListener initialization error (attempt $retryCount): $e');

      if (retryCount < maxRetries) {
        log('Retrying in 2 seconds...');
        await Future.delayed(const Duration(seconds: 2));
      } else {
        log('❌ Max retries reached. Using polling fallback method');
      }
    }
  }
}

class UserApp extends StatelessWidget {
  const UserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NotificationBloc(repository: NotificationRepository()),
      child: MaterialApp(
        title: 'Secret Service',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(primarySwatch: Colors.indigo, useMaterial3: true),
        home: const UserOnboardingScreen(),
      ),
    );
  }
}