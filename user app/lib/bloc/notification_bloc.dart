// user_app/lib/bloc/notification_bloc.dart
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import 'notification_event.dart';
import 'notification_state.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationService _notificationService;
  StreamSubscription? _notificationSubscription;

  NotificationBloc()
      : _notificationService = NotificationService(),
        super(const NotificationState()) {
    on<CheckPermissionsEvent>(_onCheckPermissions);
    on<RequestPermissionEvent>(_onRequestPermission);
    on<GiveConsentEvent>(_onGiveConsent);
    on<RevokeConsentEvent>(_onRevokeConsent);
    on<StartServiceEvent>(_onStartService);
    on<StopServiceEvent>(_onStopService);
    on<NotificationReceivedEvent>(_onNotificationReceived);
    on<ClearAllDataEvent>(_onClearAllData);

    // Initial check
    add(CheckPermissionsEvent());
  }

  Future<void> _onCheckPermissions(
      CheckPermissionsEvent event,
      Emitter<NotificationState> emit,
      ) async {
    try {
      final hasPermission = await _notificationService.hasNotificationPermission();
      final hasConsent = await _notificationService.hasUserConsent();
      final isServiceRunning = await _notificationService.isServiceRunning();

      emit(
        state.copyWith(
          notificationPermission: hasPermission
              ? PermissionStatus.granted
              : PermissionStatus.denied,
          hasConsentGiven: hasConsent,
          serviceStatus: isServiceRunning
              ? ServiceStatus.running
              : ServiceStatus.stopped,
        ),
      );

      // If everything is set up, start listening to notifications
      if (hasPermission && hasConsent && isServiceRunning) {
        _startListeningToNotifications();
      }

      // Load recent notifications
      final notifications = await _notificationService.getRecentNotifications();
      emit(state.copyWith(
        notifications: notifications,
        notificationCount: notifications.length,
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to check permissions: $e'));
    }
  }

  Future<void> _onRequestPermission(
      RequestPermissionEvent event,
      Emitter<NotificationState> emit,
      ) async {
    try {
      await _notificationService.requestNotificationPermission();
      await Future.delayed(const Duration(seconds: 1));
      add(CheckPermissionsEvent());
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to request permission: $e'));
    }
  }

  Future<void> _onGiveConsent(
      GiveConsentEvent event,
      Emitter<NotificationState> emit,
      ) async {
    try {
      await _notificationService.setUserConsent(true);
      emit(state.copyWith(hasConsentGiven: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to save consent: $e'));
    }
  }

  Future<void> _onRevokeConsent(
      RevokeConsentEvent event,
      Emitter<NotificationState> emit,
      ) async {
    try {
      await _notificationService.setUserConsent(false);
      if (state.serviceStatus == ServiceStatus.running) {
        add(StopServiceEvent());
      }
      emit(state.copyWith(hasConsentGiven: false));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to revoke consent: $e'));
    }
  }

  Future<void> _onStartService(
      StartServiceEvent event,
      Emitter<NotificationState> emit,
      ) async {
    if (state.notificationPermission != PermissionStatus.granted) {
      emit(state.copyWith(errorMessage: 'Notification permission not granted'));
      return;
    }

    if (!state.hasConsentGiven) {
      emit(state.copyWith(errorMessage: 'User consent not given'));
      return;
    }

    emit(state.copyWith(serviceStatus: ServiceStatus.starting));

    try {
      await _notificationService.startNotificationService();
      emit(state.copyWith(
        serviceStatus: ServiceStatus.running,
        errorMessage: null,
      ));
      _startListeningToNotifications();
    } catch (e) {
      emit(state.copyWith(
        serviceStatus: ServiceStatus.error,
        errorMessage: 'Failed to start service: $e',
      ));
    }
  }

  Future<void> _onStopService(
      StopServiceEvent event,
      Emitter<NotificationState> emit,
      ) async {
    try {
      await _notificationService.stopNotificationService();
      await _notificationSubscription?.cancel();
      emit(state.copyWith(
        serviceStatus: ServiceStatus.stopped,
        errorMessage: null,
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to stop service: $e'));
    }
  }

  Future<void> _onNotificationReceived(
      NotificationReceivedEvent event,
      Emitter<NotificationState> emit,
      ) async {
    final updatedNotifications = List<NotificationData>.from(state.notifications)
      ..insert(
        0,
        NotificationData(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: event.title,
          body: event.body,
          packageName: event.packageName,
          timestamp: DateTime.now(),
          userId: 'current_user', // This will be set by the service
        ),
      );

    if (updatedNotifications.length > 50) {
      updatedNotifications.removeLast();
    }

    emit(state.copyWith(
      notifications: updatedNotifications,
      notificationCount: state.notificationCount + 1,
    ));
  }

  Future<void> _onClearAllData(
      ClearAllDataEvent event,
      Emitter<NotificationState> emit,
      ) async {
    try {
      await _notificationService.clearAllNotifications();
      emit(state.copyWith(
        notifications: [],
        notificationCount: 0,
        errorMessage: null,
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to clear data: $e'));
    }
  }

  void _startListeningToNotifications() {
    _notificationSubscription?.cancel();
    _notificationSubscription = _notificationService.notificationStream.listen(
          (notification) {
        add(
          NotificationReceivedEvent(
            title: notification.title,
            body: notification.body,
            packageName: notification.packageName,
          ),
        );
      },
      onError: (error) {
        emit(state.copyWith(errorMessage: 'Error in notification stream: $error'));
      },
    );
  }

  @override
  Future<void> close() async {
    await _notificationSubscription?.cancel();
    await _notificationService.dispose();
    return super.close();
  }
}