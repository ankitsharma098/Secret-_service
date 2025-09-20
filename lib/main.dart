// // main.dart - Fixed Implementation
// import 'dart:isolate';
// import 'dart:developer';
// import 'dart:ui';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:flutter_notification_listener/flutter_notification_listener.dart';
// import 'package:uuid/uuid.dart';
//
// import 'bloc/notification_bloc.dart';
// import 'home_screen.dart';
// import 'model/notification_model.dart';
// import 'repositories/notification_repository.dart';
//
// // Global variables for callback
// late SendPort? _mainSendPort;
// bool _firebaseInitialized = false;
//
// // This needs to be a top-level function with the pragma annotation
// @pragma('vm:entry-point')
// void notificationCallback(NotificationEvent event) async {
//   log('📩 Native notification received: ${event.title}');
//
//   try {
//     // Initialize Firebase in isolate if not already done
//     if (!_firebaseInitialized) {
//       try {
//         await Firebase.initializeApp();
//         _firebaseInitialized = true;
//         log('✅ Firebase initialized in callback isolate');
//       } catch (e) {
//         log('❌ Firebase initialization failed in callback: $e');
//       }
//     }
//
//     // Method 1: Try to send to main isolate
//     final sendPort = IsolateNameServer.lookupPortByName('notification_port');
//     if (sendPort != null) {
//       final notificationData = {
//         'title': event.title ?? 'No Title',
//         'body': event.text ?? 'No Content',
//         'packageName': event.packageName ?? 'Unknown',
//         'timestamp': DateTime.now().millisecondsSinceEpoch,
//         'appName': event.packageName ?? 'Unknown App',
//       };
//
//       sendPort.send(notificationData);
//       log('✅ Notification sent to main isolate');
//       return;
//     }
//
//     // Method 2: Direct Firebase upload as fallback
//     if (_firebaseInitialized) {
//       await _processNotificationDirectly(event);
//     } else {
//       log('❌ Cannot process notification - Firebase not initialized');
//     }
//   } catch (e) {
//     log('❌ Error in notification callback: $e');
//   }
// }
//
// // Helper function to process notifications when port isn't available
// Future<void> _processNotificationDirectly(NotificationEvent event) async {
//   try {
//     final notification = NotificationData(
//       id: const Uuid().v4(),
//       title: event.title ?? 'No Title',
//       body: event.text ?? 'No Content',
//       packageName: event.packageName ?? 'Unknown',
//       timestamp: DateTime.now(),
//       appName: event.packageName,
//     );
//
//     // Direct Firebase upload as fallback
//     await FirebaseFirestore.instance
//         .collection('notifications')
//         .add(notification.toFirestore());
//
//     log('✅ Notification processed directly via Firebase');
//   } catch (e) {
//     log('❌ Error processing notification directly: $e');
//   }
// }
//
// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//
//   // Initialize Firebase first
//   try {
//     await Firebase.initializeApp();
//     log('✅ Firebase initialized in main');
//   } catch (e) {
//     log('❌ Firebase initialization error: $e');
//   }
//
//   // Set up isolate communication before initializing notification listener
//   final receivePort = ReceivePort();
//
//   try {
//     // Clean up any existing port mapping
//     IsolateNameServer.removePortNameMapping('notification_port');
//
//     // Register new port
//     final registered = IsolateNameServer.registerPortWithName(
//       receivePort.sendPort,
//       'notification_port',
//     );
//
//     if (registered) {
//       log('✅ Isolate port registered successfully');
//       _mainSendPort = receivePort.sendPort;
//     } else {
//       log('❌ Failed to register isolate port');
//     }
//   } catch (e) {
//     log('❌ Port registration error: $e');
//   }
//
//   // Listen for messages from the callback
//   receivePort.listen((message) {
//     log('📨 Received message in main isolate');
//
//     if (message is Map<String, dynamic>) {
//       try {
//         final notification = NotificationData(
//           id: const Uuid().v4(),
//           title: message['title'] ?? 'No Title',
//           body: message['body'] ?? 'No Content',
//           packageName: message['packageName'] ?? 'Unknown',
//           timestamp: DateTime.fromMillisecondsSinceEpoch(
//             message['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
//           ),
//           appName: message['appName'] ?? 'Unknown App',
//         );
//
//         // Upload to Firebase from main isolate
//         FirebaseFirestore.instance
//             .collection('notifications')
//             .add(notification.toFirestore())
//             .then((_) => log('✅ Notification uploaded to Firebase from main'))
//             .catchError((e) => log('❌ Firebase upload error from main: $e'));
//
//         // Also notify the NotificationRepository if it's listening
//         NotificationRepository.instance?.injectNotification(notification);
//       } catch (e) {
//         log('❌ Error processing notification in main isolate: $e');
//       }
//     }
//   });
//
//   // Initialize the notification listener with retry logic
//   await _initializeNotificationListener();
//
//   runApp(const MyApp());
// }
//
// Future<void> _initializeNotificationListener() async {
//   int retryCount = 0;
//   const maxRetries = 3;
//
//   while (retryCount < maxRetries) {
//     try {
//       log(
//         'Attempting to initialize NotificationsListener (attempt ${retryCount + 1})',
//       );
//
//       // Initialize the listener
//       await NotificationsListener.initialize(
//         callbackHandle: notificationCallback,
//       );
//       log('✅ NotificationsListener initialized');
//
//       // Small delay to ensure initialization is complete
//       await Future.delayed(const Duration(milliseconds: 500));
//
//       // Register the callback
//       final registered = await NotificationsListener.registerEventHandle(
//         notificationCallback,
//       );
//       //
//       // if (registered) {
//       //   log('✅ Notification callback registered successfully');
//       //   return; // Success, exit retry loop
//       // } else {
//       //   log('⚠️ Callback registration returned false');
//       // }
//
//       break; // Exit retry loop even if callback registration failed
//     } catch (e) {
//       retryCount++;
//       log(
//         '❌ NotificationsListener initialization error (attempt $retryCount): $e',
//       );
//
//       if (retryCount < maxRetries) {
//         log('Retrying in 2 seconds...');
//         await Future.delayed(const Duration(seconds: 2));
//       } else {
//         log('❌ Max retries reached. Using polling fallback method');
//       }
//     }
//   }
// }
//
// class MyApp extends StatelessWidget {
//   const MyApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return BlocProvider(
//       create: (_) => NotificationBloc(repository: NotificationRepository()),
//       child: MaterialApp(
//         title: 'Secret Service',
//         debugShowCheckedModeBanner: false,
//         theme: ThemeData(primarySwatch: Colors.indigo, useMaterial3: true),
//         home: const HomeScreen(),
//       ),
//     );
//   }
// }
// main.dart - Fixed Implementation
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
import 'home_screen.dart';
import 'model/notification_model.dart';
import 'repositories/notification_repository.dart';

// Global variables for callback
late SendPort? _mainSendPort;
bool _firebaseInitialized = false;

// Deduplication cache to prevent duplicate notifications
final Map<String, int> _notificationCache = {};
const int _cacheDurationMs = 5000; // 5 seconds cache

// This needs to be a top-level function with the pragma annotation
@pragma('vm:entry-point')
void notificationCallback(NotificationEvent event) async {
  log('📩 Native notification received: ${event.title}');

  try {
    // Create a unique key for this notification to check for duplicates
    final notificationKey = _createNotificationKey(event);
    final currentTime = DateTime.now().millisecondsSinceEpoch;

    // Check if we've seen this notification recently (within cache duration)
    if (_notificationCache.containsKey(notificationKey)) {
      final lastSeen = _notificationCache[notificationKey]!;
      if (currentTime - lastSeen < _cacheDurationMs) {
        log('🔄 Duplicate notification ignored: ${event.title}');
        return; // Skip this duplicate notification
      }
    }

    // Update cache with current notification
    _notificationCache[notificationKey] = currentTime;

    // Clean old entries from cache (prevent memory leaks)
    _cleanNotificationCache(currentTime);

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
        'timestamp': currentTime,
        'appName': event.packageName ?? 'Unknown App',
        'notificationId': event.id?.toString() ?? '',
        'key': notificationKey, // Include key for additional deduplication
      };

      sendPort.send(notificationData);
      log('✅ Notification sent to main isolate: ${event.title}');
      return;
    }

    // Method 2: Direct Firebase upload as fallback
    if (_firebaseInitialized) {
      await _processNotificationDirectly(event);
    } else {
      log('❌ Cannot process notification - Firebase not initialized');
    }
  } catch (e) {
    log('❌ Error in notification callback: $e');
  }
}

// Helper function to create a unique key for notification deduplication
String _createNotificationKey(NotificationEvent event) {
  // Create a key based on package name, title, and text content
  // This helps identify duplicates while allowing legitimate multiple notifications
  final packageName = event.packageName ?? 'unknown';
  final title = event.title ?? 'no_title';
  final text = event.text ?? 'no_text';

  // Combine key components - this will be the same for duplicate notifications
  return '$packageName:$title:$text';
}

// Helper function to clean old entries from notification cache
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
    log(
      '🧹 Cleaned ${keysToRemove.length} old entries from notification cache',
    );
  }
}

// Helper function to process notifications when port isn't available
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

    // Direct Firebase upload as fallback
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

  // Initialize Firebase first
  try {
    await Firebase.initializeApp();
    log('✅ Firebase initialized in main');
  } catch (e) {
    log('❌ Firebase initialization error: $e');
  }

  // Set up isolate communication before initializing notification listener
  final receivePort = ReceivePort();

  try {
    // Clean up any existing port mapping
    IsolateNameServer.removePortNameMapping('notification_port');

    // Register new port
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

  // Listen for messages from the callback
  final Map<String, int> mainNotificationCache = {};
  const int mainCacheDuration = 3000; // 3 seconds cache in main isolate

  receivePort.listen((message) {
    log('📨 Received message in main isolate');

    if (message is Map<String, dynamic>) {
      try {
        // Check for duplicates in main isolate as well
        final notificationKey =
            message['key'] ??
            '${message['packageName']}:${message['title']}:${message['body']}';
        final currentTime = DateTime.now().millisecondsSinceEpoch;

        if (mainNotificationCache.containsKey(notificationKey)) {
          final lastSeen = mainNotificationCache[notificationKey]!;
          if (currentTime - lastSeen < mainCacheDuration) {
            log(
              '🔄 Duplicate notification ignored in main isolate: ${message['title']}',
            );
            return;
          }
        }

        // Update main cache
        mainNotificationCache[notificationKey] = currentTime;

        // Clean old entries from main cache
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

        // Upload to Firebase from main isolate
        FirebaseFirestore.instance
            .collection('notifications')
            .add(notification.toFirestore())
            .then(
              (_) => log(
                '✅ Notification uploaded to Firebase from main: ${notification.title}',
              ),
            )
            .catchError((e) => log('❌ Firebase upload error from main: $e'));

        // Also notify the NotificationRepository if it's listening
        NotificationRepository.instance?.injectNotification(notification);
      } catch (e) {
        log('❌ Error processing notification in main isolate: $e');
      }
    }
  });

  // Initialize the notification listener with retry logic
  await _initializeNotificationListener();

  runApp(const MyApp());
}

Future<void> _initializeNotificationListener() async {
  int retryCount = 0;
  const maxRetries = 3;

  while (retryCount < maxRetries) {
    try {
      log(
        'Attempting to initialize NotificationsListener (attempt ${retryCount + 1})',
      );

      // Initialize the listener
      await NotificationsListener.initialize(
        callbackHandle: notificationCallback,
      );
      log('✅ NotificationsListener initialized');

      // Small delay to ensure initialization is complete
      await Future.delayed(const Duration(milliseconds: 500));

      // Register the callback
      final registered = await NotificationsListener.registerEventHandle(
        notificationCallback,
      );

      // if (registered == true) {
      //   log('✅ Notification callback registered successfully');
      //   return; // Success, exit retry loop
      // } else {
      //   log('⚠️ Callback registration returned false');
      // }

      break; // Exit retry loop even if callback registration failed
    } catch (e) {
      retryCount++;
      log(
        '❌ NotificationsListener initialization error (attempt $retryCount): $e',
      );

      if (retryCount < maxRetries) {
        log('Retrying in 2 seconds...');
        await Future.delayed(const Duration(seconds: 2));
      } else {
        log('❌ Max retries reached. Using polling fallback method');
      }
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NotificationBloc(repository: NotificationRepository()),
      child: MaterialApp(
        title: 'Secret Service',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(primarySwatch: Colors.indigo, useMaterial3: true),
        home: const HomeScreen(),
      ),
    );
  }
}
