// user_app/lib/services/notification_service.dart
import 'dart:async';
import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';
import '../models/notification_model.dart';

class NotificationService {
  static const String _consentKey = 'notification_consent_given';
  static const String _serviceRunningKey = 'service_running';
  static const String _userIdKey = 'current_user_id';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  StreamController<NotificationData>? _notificationController;
  List<NotificationData> _pendingNotifications = [];
  Timer? _healthCheckTimer;
  String? _currentUserId;

  // Singleton pattern
  static NotificationService? _instance;
  static NotificationService get instance => _instance ??= NotificationService();

  NotificationService() {
    _instance = this;
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString(_userIdKey);
  }

  Future<void> setUserId(String userId) async {
    _currentUserId = userId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userIdKey, userId);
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

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_serviceRunningKey, actualStatus);

      return actualStatus;
    } catch (e) {
      log('Error checking service status: $e');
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

      final isAlreadyRunning = await NotificationsListener.isRunning ?? false;
      if (isAlreadyRunning) {
        log('Service is already running');
        await _setupServiceMonitoring();
        return;
      }

      final started = await NotificationsListener.startService(
        foreground: true,
        title: "Secret Service Running",
        description: "Capturing notifications securely",
      );

      if (started == true) {
        log('✅ Service started successfully');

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
    _notificationController ??= StreamController<NotificationData>.broadcast();
    _startHealthCheck();
    log('✅ Service monitoring initialized');
  }

  void _startHealthCheck() {
    _healthCheckTimer?.cancel();

    _healthCheckTimer = Timer.periodic(const Duration(seconds: 30), (timer) async {
      try {
        final isRunning = await NotificationsListener.isRunning ?? false;
        if (!isRunning) {
          log('⚠️ Service stopped unexpectedly. Attempting restart...');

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

  Future<void> stopNotificationService() async {
    try {
      log('Stopping notification service...');

      _healthCheckTimer?.cancel();
      _healthCheckTimer = null;

      final stopped = await NotificationsListener.stopService();

      if (stopped == true) {
        await _notificationController?.close();
        _notificationController = null;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_serviceRunningKey, false);

        log('✅ Notification service stopped successfully');
      }
    } catch (e) {
      log('❌ Error stopping notification service: $e');
      throw Exception('Failed to stop notification service: $e');
    }
  }

  // Notification stream
  Stream<NotificationData> get notificationStream {
    _notificationController ??= StreamController<NotificationData>.broadcast();
    return _notificationController!.stream;
  }

  // Firebase Operations
  Future<void> uploadNotification(NotificationData notification) async {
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

      await _uploadPendingNotifications();
    } catch (e) {
      log('❌ Error uploading notification: $e');
      _pendingNotifications.add(notification);
    }
  }

  Future<void> _uploadPendingNotifications() async {
    if (_pendingNotifications.isEmpty) return;

    log('📤 Uploading ${_pendingNotifications.length} pending notifications...');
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
        break;
      }
    }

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
          .where('userId', isEqualTo: _currentUserId)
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

  Future<void> clearAllNotifications() async {
    try {
      bool hasMore = true;
      while (hasMore) {
        final querySnapshot = await _firestore
            .collection('notifications')
            .where('userId', isEqualTo: _currentUserId)
            .limit(500)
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

  Future<void> dispose() async {
    log('🧹 Disposing NotificationService...');
    _healthCheckTimer?.cancel();
    _notificationController?.close();
    _instance = null;
  }
}