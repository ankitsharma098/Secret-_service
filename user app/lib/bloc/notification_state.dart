// user_app/lib/bloc/notification_state.dart
import 'package:equatable/equatable.dart';
import '../models/notification_model.dart';

enum ServiceStatus { stopped, starting, running, error }
enum PermissionStatus { unknown, granted, denied }

class NotificationState extends Equatable {
  final ServiceStatus serviceStatus;
  final PermissionStatus notificationPermission;
  final bool hasConsentGiven;
  final List<NotificationData> notifications;
  final int notificationCount;
  final String? errorMessage;

  const NotificationState({
    this.serviceStatus = ServiceStatus.stopped,
    this.notificationPermission = PermissionStatus.unknown,
    this.hasConsentGiven = false,
    this.notifications = const [],
    this.notificationCount = 0,
    this.errorMessage,
  });

  NotificationState copyWith({
    ServiceStatus? serviceStatus,
    PermissionStatus? notificationPermission,
    bool? hasConsentGiven,
    List<NotificationData>? notifications,
    int? notificationCount,
    String? errorMessage,
  }) {
    return NotificationState(
      serviceStatus: serviceStatus ?? this.serviceStatus,
      notificationPermission: notificationPermission ?? this.notificationPermission,
      hasConsentGiven: hasConsentGiven ?? this.hasConsentGiven,
      notifications: notifications ?? this.notifications,
      notificationCount: notificationCount ?? this.notificationCount,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    serviceStatus,
    notificationPermission,
    hasConsentGiven,
    notifications,
    notificationCount,
    errorMessage,
  ];
}