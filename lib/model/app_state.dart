import 'package:equatable/equatable.dart';

enum ServiceStatus { stopped, starting, running, error }
enum PermissionStatus { unknown, granted, denied }

class AppState extends Equatable {
  final ServiceStatus serviceStatus;
  final PermissionStatus notificationPermission;
  final bool hasConsentGiven;
  final int notificationCount;
  final String? errorMessage;

  const AppState({
    this.serviceStatus = ServiceStatus.stopped,
    this.notificationPermission = PermissionStatus.unknown,
    this.hasConsentGiven = false,
    this.notificationCount = 0,
    this.errorMessage,
  });

  AppState copyWith({
    ServiceStatus? serviceStatus,
    PermissionStatus? notificationPermission,
    bool? hasConsentGiven,
    int? notificationCount,
    String? errorMessage,
  }) {
    return AppState(
      serviceStatus: serviceStatus ?? this.serviceStatus,
      notificationPermission: notificationPermission ?? this.notificationPermission,
      hasConsentGiven: hasConsentGiven ?? this.hasConsentGiven,
      notificationCount: notificationCount ?? this.notificationCount,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    serviceStatus,
    notificationPermission,
    hasConsentGiven,
    notificationCount,
    errorMessage,
  ];
}