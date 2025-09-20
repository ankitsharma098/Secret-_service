// // notification_repository.dart - Fixed Implementation
// import 'dart:async';
// import 'dart:developer';
//
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter_notification_listener/flutter_notification_listener.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:connectivity_plus/connectivity_plus.dart';
// import 'package:uuid/uuid.dart';
//
// import '../model/notification_model.dart';
//
// class NotificationRepository {
//   static const String _consentKey = 'notification_consent_given';
//   static const String _serviceRunningKey = 'service_running';
//
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   final Uuid _uuid = const Uuid();
//
//   StreamController<NotificationData>? _notificationController;
//   List<NotificationData> _pendingNotifications = [];
//   Timer? _pollingTimer;
//   Timer? _healthCheckTimer;
//
//   // Singleton pattern for global access from main.dart
//   static NotificationRepository? _instance;
//   static NotificationRepository? get instance => _instance;
//
//   NotificationRepository() {
//     _instance = this;
//   }
//
//   // External method to inject notifications from main.dart callback
//   void injectNotification(NotificationData notification) {
//     log('📥 Injecting notification from callback: ${notification.title}');
//     _notificationController?.add(notification);
//   }
//
//   // Permission Management
//   Future<bool> hasNotificationPermission() async {
//     try {
//       final hasPermission = await NotificationsListener.hasPermission;
//       log('Permission check result: $hasPermission');
//       return hasPermission ?? false;
//     } catch (e) {
//       log('Error checking notification permission: $e');
//       return false;
//     }
//   }
//
//   Future<void> requestNotificationPermission() async {
//     try {
//       await NotificationsListener.openPermissionSettings();
//       log('Permission settings opened');
//     } catch (e) {
//       log('Error requesting notification permission: $e');
//       throw Exception('Failed to open permission settings');
//     }
//   }
//
//   // Consent Management
//   Future<bool> hasUserConsent() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool(_consentKey) ?? false;
//   }
//
//   Future<void> setUserConsent(bool hasConsent) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool(_consentKey, hasConsent);
//     log('User consent set to: $hasConsent');
//   }
//
//   // Service Management
//   Future<bool> isServiceRunning() async {
//     try {
//       final actualStatus = await NotificationsListener.isRunning ?? false;
//       log('Service running status: $actualStatus');
//
//       // Update local status to match actual status
//       final prefs = await SharedPreferences.getInstance();
//       await prefs.setBool(_serviceRunningKey, actualStatus);
//
//       return actualStatus;
//     } catch (e) {
//       log('Error checking service status: $e');
//       // Fallback to local status
//       final prefs = await SharedPreferences.getInstance();
//       return prefs.getBool(_serviceRunningKey) ?? false;
//     }
//   }
//
//   Future<void> startNotificationService() async {
//     try {
//       log('Starting notification service...');
//
//       final hasPermission = await hasNotificationPermission();
//       if (!hasPermission) {
//         throw Exception('Notification access permission not granted');
//       }
//
//       // Check if already running
//       final isAlreadyRunning = await NotificationsListener.isRunning ?? false;
//       if (isAlreadyRunning) {
//         log('Service is already running');
//         await _setupServiceMonitoring();
//         return;
//       }
//
//       // Start the service
//       final started = await NotificationsListener.startService(
//         foreground: true,
//         title: "Secret Service Running",
//         description: "Capturing notifications securely",
//       );
//
//       if (started == true) {
//         log('✅ Service started successfully');
//
//         // Wait a moment for service to fully initialize
//         await Future.delayed(const Duration(seconds: 2));
//
//         final prefs = await SharedPreferences.getInstance();
//         await prefs.setBool(_serviceRunningKey, true);
//
//         await _setupServiceMonitoring();
//         log('✅ Notification service fully initialized');
//       } else {
//         throw Exception('Failed to start notification service');
//       }
//     } catch (e) {
//       log('❌ Error starting notification service: $e');
//       throw Exception('Failed to start notification service: $e');
//     }
//   }
//
//   Future<void> _setupServiceMonitoring() async {
//     // Initialize the notification controller
//     _notificationController ??= StreamController<NotificationData>.broadcast();
//
//     // Start health check timer to ensure service stays running
//     _startHealthCheck();
//
//     // Start polling as a backup method
//     _startPollingBackup();
//
//     log('✅ Service monitoring initialized');
//   }
//
//   void _startHealthCheck() {
//     _healthCheckTimer?.cancel();
//
//     _healthCheckTimer = Timer.periodic(const Duration(seconds: 30), (
//       timer,
//     ) async {
//       try {
//         final isRunning = await NotificationsListener.isRunning ?? false;
//         if (!isRunning) {
//           log('⚠️ Service stopped unexpectedly. Attempting restart...');
//
//           // Try to restart the service
//           final restarted = await NotificationsListener.startService(
//             foreground: true,
//             title: "Secret Service Running",
//             description: "Capturing notifications securely",
//           );
//
//           if (restarted == true) {
//             log('✅ Service restarted successfully');
//           } else {
//             log('❌ Failed to restart service');
//           }
//         }
//       } catch (e) {
//         log('❌ Error in health check: $e');
//       }
//     });
//   }
//
//   void _startPollingBackup() {
//     _pollingTimer?.cancel();
//
//     // Poll every 10 seconds as a backup method
//     _pollingTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
//       await _performPollingCheck();
//     });
//   }
//
//   Future<void> _performPollingCheck() async {
//     try {
//       // Check if the service is still running
//       final isRunning = await NotificationsListener.isRunning ?? false;
//       if (!isRunning) {
//         log('Service is not running during polling check');
//         return;
//       }
//
//       // Since we can't easily poll actual notifications due to plugin limitations,
//       // we'll just log that we're actively monitoring
//       log('🔍 Polling check completed - service active');
//
//       // Here you could implement additional logic like:
//       // - Checking for notification log files
//       // - Monitoring specific app activities
//       // - Using platform channels for custom notification detection
//     } catch (e) {
//       log('Error in polling check: $e');
//     }
//   }
//
//   Future<void> stopNotificationService() async {
//     try {
//       log('Stopping notification service...');
//
//       // Cancel timers
//       _pollingTimer?.cancel();
//       _pollingTimer = null;
//       _healthCheckTimer?.cancel();
//       _healthCheckTimer = null;
//
//       // Stop the service
//       final stopped = await NotificationsListener.stopService();
//
//       if (stopped == true) {
//         // Close the notification controller
//         await _notificationController?.close();
//         _notificationController = null;
//
//         // Update preferences
//         final prefs = await SharedPreferences.getInstance();
//         await prefs.setBool(_serviceRunningKey, false);
//
//         log('✅ Notification service stopped successfully');
//       } else {
//         log('⚠️ Service stop returned false');
//       }
//     } catch (e) {
//       log('❌ Error stopping notification service: $e');
//       throw Exception('Failed to stop notification service: $e');
//     }
//   }
//
//   // Manual notification injection (for testing)
//   Future<void> injectTestNotification() async {
//     final notification = NotificationData(
//       id: _uuid.v4(),
//       title: 'Test Notification',
//       body: 'This is a test notification to verify the system works',
//       packageName: 'com.test.app',
//       timestamp: DateTime.now(),
//       appName: 'Test App',
//     );
//
//     log('💉 Injecting test notification: ${notification.title}');
//     _notificationController?.add(notification);
//     await _uploadNotification(notification);
//   }
//
//   // Notification stream
//   Stream<NotificationData> get notificationStream {
//     _notificationController ??= StreamController<NotificationData>.broadcast();
//     return _notificationController!.stream;
//   }
//
//   // Firebase Operations
//   Future<void> _uploadNotification(NotificationData notification) async {
//     try {
//       final connectivity = await Connectivity().checkConnectivity();
//       if (connectivity == ConnectivityResult.none) {
//         _pendingNotifications.add(notification);
//         log('📶 No internet connection. Notification queued for later upload.');
//         return;
//       }
//
//       await _firestore
//           .collection('notifications')
//           .add(notification.toFirestore());
//       log('✅ Notification uploaded successfully: ${notification.title}');
//
//       // Upload any pending notifications while we have connectivity
//       await _uploadPendingNotifications();
//     } catch (e) {
//       log('❌ Error uploading notification: $e');
//       _pendingNotifications.add(notification);
//     }
//   }
//
//   Future<void> _uploadPendingNotifications() async {
//     if (_pendingNotifications.isEmpty) return;
//
//     log(
//       '📤 Uploading ${_pendingNotifications.length} pending notifications...',
//     );
//     final List<NotificationData> toRemove = [];
//
//     for (final notification in _pendingNotifications) {
//       try {
//         await _firestore
//             .collection('notifications')
//             .add(notification.toFirestore());
//         toRemove.add(notification);
//         log('✅ Pending notification uploaded: ${notification.title}');
//       } catch (e) {
//         log('❌ Failed to upload pending notification: $e');
//         break; // Stop trying if we hit an error
//       }
//     }
//
//     // Remove successfully uploaded notifications
//     _pendingNotifications.removeWhere(
//       (notification) => toRemove.contains(notification),
//     );
//   }
//
//   Future<List<NotificationData>> getRecentNotifications({
//     int limit = 50,
//   }) async {
//     try {
//       final querySnapshot = await _firestore
//           .collection('notifications')
//           .orderBy('timestamp', descending: true)
//           .limit(limit)
//           .get();
//
//       final notifications = querySnapshot.docs
//           .map((doc) => NotificationData.fromFirestore(doc))
//           .toList();
//
//       log('📱 Retrieved ${notifications.length} recent notifications');
//       return notifications;
//     } catch (e) {
//       log('❌ Error fetching recent notifications: $e');
//       return [];
//     }
//   }
//
//   Future<int?> getNotificationCount() async {
//     try {
//       final querySnapshot = await _firestore
//           .collection('notifications')
//           .count()
//           .get();
//
//       return querySnapshot.count;
//     } catch (e) {
//       log('❌ Error getting notification count: $e');
//       return 0;
//     }
//   }
//
//   Future<void> clearAllNotifications() async {
//     try {
//       // Clear from Firestore in batches
//       bool hasMore = true;
//       while (hasMore) {
//         final querySnapshot = await _firestore
//             .collection('notifications')
//             .limit(500) // Process in batches of 500
//             .get();
//
//         if (querySnapshot.docs.isEmpty) {
//           hasMore = false;
//           continue;
//         }
//
//         final batch = _firestore.batch();
//         for (final doc in querySnapshot.docs) {
//           batch.delete(doc.reference);
//         }
//
//         await batch.commit();
//         log('🗑️ Deleted batch of ${querySnapshot.docs.length} notifications');
//       }
//
//       log('✅ All notifications cleared from Firestore');
//     } catch (e) {
//       log('❌ Error clearing notifications: $e');
//       throw Exception('Failed to clear notifications');
//     }
//   }
//
//   void dispose() {
//     log('🧹 Disposing NotificationRepository...');
//
//     _pollingTimer?.cancel();
//     _healthCheckTimer?.cancel();
//     _notificationController?.close();
//
//     _pollingTimer = null;
//     _healthCheckTimer = null;
//     _notificationController = null;
//     _instance = null;
//   }
// }
// notification_repository.dart - Fixed Implementation
import 'dart:async';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../model/notification_model.dart';

class NotificationRepository {
  static const String _consentKey = 'notification_consent_given';
  static const String _serviceRunningKey = 'service_running';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  StreamController<NotificationData>? _notificationController;
  List<NotificationData> _pendingNotifications = [];
  Timer? _pollingTimer;
  Timer? _healthCheckTimer;

  // Deduplication cache for repository level
  final Map<String, int> _repoNotificationCache = {};
  static const int _repoCacheDuration = 2000; // 2 seconds

  // Singleton pattern for global access from main.dart
  static NotificationRepository? _instance;
  static NotificationRepository? get instance => _instance;

  NotificationRepository() {
    _instance = this;
  }

  // External method to inject notifications from main.dart callback
  void injectNotification(NotificationData notification) {
    try {
      // Create deduplication key
      final key =
          '${notification.packageName}:${notification.title}:${notification.body}';
      final currentTime = DateTime.now().millisecondsSinceEpoch;

      // Check for recent duplicates
      if (_repoNotificationCache.containsKey(key)) {
        final lastSeen = _repoNotificationCache[key]!;
        if (currentTime - lastSeen < _repoCacheDuration) {
          log(
            '🔄 Repository: Duplicate notification ignored: ${notification.title}',
          );
          return;
        }
      }

      // Update cache
      _repoNotificationCache[key] = currentTime;

      // Clean old cache entries
      _repoNotificationCache.removeWhere(
        (cacheKey, timestamp) => currentTime - timestamp > _repoCacheDuration,
      );

      log('📥 Repository: Injecting notification: ${notification.title}');
      _notificationController?.add(notification);
    } catch (e) {
      log('❌ Error in injectNotification: $e');
    }
  }

  // Permission Management
  Future<bool> hasNotificationPermission() async {
    try {
      final hasPermission = await NotificationsListener.hasPermission;
      log('Permission check result: $hasPermission');
      return hasPermission ?? false;
    } catch (e) {
      log('Error checking notification permission: $e');
      return false;
    }
  }

  Future<void> requestNotificationPermission() async {
    try {
      await NotificationsListener.openPermissionSettings();
      log('Permission settings opened');
    } catch (e) {
      log('Error requesting notification permission: $e');
      throw Exception('Failed to open permission settings');
    }
  }

  // Consent Management
  Future<bool> hasUserConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_consentKey) ?? false;
  }

  Future<void> setUserConsent(bool hasConsent) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_consentKey, hasConsent);
    log('User consent set to: $hasConsent');
  }

  // Service Management
  Future<bool> isServiceRunning() async {
    try {
      final actualStatus = await NotificationsListener.isRunning ?? false;
      log('Service running status: $actualStatus');

      // Update local status to match actual status
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_serviceRunningKey, actualStatus);

      return actualStatus;
    } catch (e) {
      log('Error checking service status: $e');
      // Fallback to local status
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_serviceRunningKey) ?? false;
    }
  }

  Future<void> startNotificationService() async {
    try {
      log('Starting notification service...');

      final hasPermission = await hasNotificationPermission();
      if (!hasPermission) {
        throw Exception('Notification access permission not granted');
      }

      // Check if already running
      final isAlreadyRunning = await NotificationsListener.isRunning ?? false;
      if (isAlreadyRunning) {
        log('Service is already running');
        await _setupServiceMonitoring();
        return;
      }

      // Start the service
      final started = await NotificationsListener.startService(
        foreground: true,
        title: "Secret Service Running",
        description: "Capturing notifications securely",
      );

      if (started == true) {
        log('✅ Service started successfully');

        // Wait a moment for service to fully initialize
        await Future.delayed(const Duration(seconds: 2));

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_serviceRunningKey, true);

        await _setupServiceMonitoring();
        log('✅ Notification service fully initialized');
      } else {
        throw Exception('Failed to start notification service');
      }
    } catch (e) {
      log('❌ Error starting notification service: $e');
      throw Exception('Failed to start notification service: $e');
    }
  }

  Future<void> _setupServiceMonitoring() async {
    // Initialize the notification controller
    _notificationController ??= StreamController<NotificationData>.broadcast();

    // Start health check timer to ensure service stays running
    _startHealthCheck();

    // Start polling as a backup method
    _startPollingBackup();

    log('✅ Service monitoring initialized');
  }

  void _startHealthCheck() {
    _healthCheckTimer?.cancel();

    _healthCheckTimer = Timer.periodic(const Duration(seconds: 30), (
      timer,
    ) async {
      try {
        final isRunning = await NotificationsListener.isRunning ?? false;
        if (!isRunning) {
          log('⚠️ Service stopped unexpectedly. Attempting restart...');

          // Try to restart the service
          final restarted = await NotificationsListener.startService(
            foreground: true,
            title: "Secret Service Running",
            description: "Capturing notifications securely",
          );

          if (restarted == true) {
            log('✅ Service restarted successfully');
          } else {
            log('❌ Failed to restart service');
          }
        }
      } catch (e) {
        log('❌ Error in health check: $e');
      }
    });
  }

  void _startPollingBackup() {
    _pollingTimer?.cancel();

    // Poll every 10 seconds as a backup method
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      await _performPollingCheck();
    });
  }

  Future<void> _performPollingCheck() async {
    try {
      // Check if the service is still running
      final isRunning = await NotificationsListener.isRunning ?? false;
      if (!isRunning) {
        log('Service is not running during polling check');
        return;
      }

      // Since we can't easily poll actual notifications due to plugin limitations,
      // we'll just log that we're actively monitoring
      log('🔍 Polling check completed - service active');

      // Here you could implement additional logic like:
      // - Checking for notification log files
      // - Monitoring specific app activities
      // - Using platform channels for custom notification detection
    } catch (e) {
      log('Error in polling check: $e');
    }
  }

  Future<void> stopNotificationService() async {
    try {
      log('Stopping notification service...');

      // Cancel timers
      _pollingTimer?.cancel();
      _pollingTimer = null;
      _healthCheckTimer?.cancel();
      _healthCheckTimer = null;

      // Stop the service
      final stopped = await NotificationsListener.stopService();

      if (stopped == true) {
        // Close the notification controller
        await _notificationController?.close();
        _notificationController = null;

        // Update preferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_serviceRunningKey, false);

        log('✅ Notification service stopped successfully');
      } else {
        log('⚠️ Service stop returned false');
      }
    } catch (e) {
      log('❌ Error stopping notification service: $e');
      throw Exception('Failed to stop notification service: $e');
    }
  }

  // Manual notification injection (for testing)
  Future<void> injectTestNotification() async {
    final notification = NotificationData(
      id: _uuid.v4(),
      title: 'Test Notification',
      body: 'This is a test notification to verify the system works',
      packageName: 'com.test.app',
      timestamp: DateTime.now(),
      appName: 'Test App',
    );

    log('💉 Injecting test notification: ${notification.title}');
    _notificationController?.add(notification);
    await _uploadNotification(notification);
  }

  // Notification stream
  Stream<NotificationData> get notificationStream {
    _notificationController ??= StreamController<NotificationData>.broadcast();
    return _notificationController!.stream;
  }

  // Firebase Operations
  Future<void> _uploadNotification(NotificationData notification) async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity == ConnectivityResult.none) {
        _pendingNotifications.add(notification);
        log('📶 No internet connection. Notification queued for later upload.');
        return;
      }

      await _firestore
          .collection('notifications')
          .add(notification.toFirestore());
      log('✅ Notification uploaded successfully: ${notification.title}');

      // Upload any pending notifications while we have connectivity
      await _uploadPendingNotifications();
    } catch (e) {
      log('❌ Error uploading notification: $e');
      _pendingNotifications.add(notification);
    }
  }

  Future<void> _uploadPendingNotifications() async {
    if (_pendingNotifications.isEmpty) return;

    log(
      '📤 Uploading ${_pendingNotifications.length} pending notifications...',
    );
    final List<NotificationData> toRemove = [];

    for (final notification in _pendingNotifications) {
      try {
        await _firestore
            .collection('notifications')
            .add(notification.toFirestore());
        toRemove.add(notification);
        log('✅ Pending notification uploaded: ${notification.title}');
      } catch (e) {
        log('❌ Failed to upload pending notification: $e');
        break; // Stop trying if we hit an error
      }
    }

    // Remove successfully uploaded notifications
    _pendingNotifications.removeWhere(
      (notification) => toRemove.contains(notification),
    );
  }

  Future<List<NotificationData>> getRecentNotifications({
    int limit = 50,
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final notifications = querySnapshot.docs
          .map((doc) => NotificationData.fromFirestore(doc))
          .toList();

      log('📱 Retrieved ${notifications.length} recent notifications');
      return notifications;
    } catch (e) {
      log('❌ Error fetching recent notifications: $e');
      return [];
    }
  }

  Future<int?> getNotificationCount() async {
    try {
      final querySnapshot = await _firestore
          .collection('notifications')
          .count()
          .get();

      return querySnapshot.count;
    } catch (e) {
      log('❌ Error getting notification count: $e');
      return 0;
    }
  }

  Future<void> clearAllNotifications() async {
    try {
      // Clear from Firestore in batches
      bool hasMore = true;
      while (hasMore) {
        final querySnapshot = await _firestore
            .collection('notifications')
            .limit(500) // Process in batches of 500
            .get();

        if (querySnapshot.docs.isEmpty) {
          hasMore = false;
          continue;
        }

        final batch = _firestore.batch();
        for (final doc in querySnapshot.docs) {
          batch.delete(doc.reference);
        }

        await batch.commit();
        log('🗑️ Deleted batch of ${querySnapshot.docs.length} notifications');
      }

      log('✅ All notifications cleared from Firestore');
    } catch (e) {
      log('❌ Error clearing notifications: $e');
      throw Exception('Failed to clear notifications');
    }
  }

  void dispose() {
    log('🧹 Disposing NotificationRepository...');

    _pollingTimer?.cancel();
    _healthCheckTimer?.cancel();
    _notificationController?.close();

    _pollingTimer = null;
    _healthCheckTimer = null;
    _notificationController = null;
    _instance = null;
  }
}
