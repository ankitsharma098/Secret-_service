import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../model/app_state.dart';
import '../repositories/notification_repository.dart';
import 'notification_event.dart';

class NotificationBloc extends Bloc<NotificationEvent, AppState> {
  final NotificationRepository _repository;
  StreamSubscription? _notificationSubscription;

  NotificationBloc({required NotificationRepository repository})
    : _repository = repository,
      super(const AppState()) {
    on<CheckPermissionsEvent>(_onCheckPermissions);
    on<RequestPermissionEvent>(_onRequestPermission);
    on<GiveConsentEvent>(_onGiveConsent);
    on<RevokeConsentEvent>(_onRevokeConsent);
    on<StartServiceEvent>(_onStartService);
    on<StopServiceEvent>(_onStopService);
    on<NotificationReceivedEvent>(_onNotificationReceived);
    on<ClearAllDataEvent>(_onClearAllData);

    // Initialize
    add(CheckPermissionsEvent());
  }

  Future<void> _onCheckPermissions(
    CheckPermissionsEvent event,
    Emitter<AppState> emit,
  ) async {
    try {
      final hasPermission = await _repository.hasNotificationPermission();
      final hasConsent = await _repository.hasUserConsent();
      final isServiceRunning = await _repository.isServiceRunning();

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
    } catch (e) {
      log('Error checking permissions: $e');
      emit(state.copyWith(errorMessage: 'Failed to check permissions: $e'));
    }
  }

  Future<void> _onRequestPermission(
    RequestPermissionEvent event,
    Emitter<AppState> emit,
  ) async {
    try {
      await _repository.requestNotificationPermission();

      // Check permission after request
      await Future.delayed(const Duration(seconds: 1));
      add(CheckPermissionsEvent());
    } catch (e) {
      log('Error requesting permission: $e');
      emit(state.copyWith(errorMessage: 'Failed to request permission: $e'));
    }
  }

  Future<void> _onGiveConsent(
    GiveConsentEvent event,
    Emitter<AppState> emit,
  ) async {
    try {
      await _repository.setUserConsent(true);
      emit(state.copyWith(hasConsentGiven: true));
    } catch (e) {
      log('Error giving consent: $e');
      emit(state.copyWith(errorMessage: 'Failed to save consent: $e'));
    }
  }

  Future<void> _onRevokeConsent(
    RevokeConsentEvent event,
    Emitter<AppState> emit,
  ) async {
    try {
      await _repository.setUserConsent(false);

      // Stop service if running
      if (state.serviceStatus == ServiceStatus.running) {
        add(StopServiceEvent());
      }

      emit(state.copyWith(hasConsentGiven: false));
    } catch (e) {
      log('Error revoking consent: $e');
      emit(state.copyWith(errorMessage: 'Failed to revoke consent: $e'));
    }
  }

  Future<void> _onStartService(
    StartServiceEvent event,
    Emitter<AppState> emit,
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
      await _repository.startNotificationService();
      emit(
        state.copyWith(
          serviceStatus: ServiceStatus.running,
          errorMessage: null,
        ),
      );

      _startListeningToNotifications();
    } catch (e) {
      log('Error starting service: $e');
      emit(
        state.copyWith(
          serviceStatus: ServiceStatus.error,
          errorMessage: 'Failed to start service: $e',
        ),
      );
    }
  }

  Future<void> _onStopService(
    StopServiceEvent event,
    Emitter<AppState> emit,
  ) async {
    try {
      await _repository.stopNotificationService();
      await _notificationSubscription?.cancel();

      emit(
        state.copyWith(
          serviceStatus: ServiceStatus.stopped,
          errorMessage: null,
        ),
      );
    } catch (e) {
      log('Error stopping service: $e');
      emit(state.copyWith(errorMessage: 'Failed to stop service: $e'));
    }
  }

  Future<void> _onNotificationReceived(
    NotificationReceivedEvent event,
    Emitter<AppState> emit,
  ) async {
    emit(state.copyWith(notificationCount: state.notificationCount + 1));
  }

  Future<void> _onClearAllData(
    ClearAllDataEvent event,
    Emitter<AppState> emit,
  ) async {
    try {
      await _repository.clearAllNotifications();
      emit(state.copyWith(notificationCount: 0, errorMessage: null));
    } catch (e) {
      log('Error clearing data: $e');
      emit(state.copyWith(errorMessage: 'Failed to clear data: $e'));
    }
  }

  void _startListeningToNotifications() {
    _notificationSubscription?.cancel();

    _notificationSubscription = _repository.notificationStream.listen(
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
        log('Error in notification stream: $error');
      },
    );
  }

  @override
  Future<void> close() async {
    await _notificationSubscription?.cancel();
    _repository.dispose();
    return super.close();
  }
}
