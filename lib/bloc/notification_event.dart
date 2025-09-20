// notification_event.dart - Enhanced Events
abstract class NotificationEvent {}

class CheckPermissionsEvent extends NotificationEvent {}

class RequestPermissionEvent extends NotificationEvent {}

class GiveConsentEvent extends NotificationEvent {}

class RevokeConsentEvent extends NotificationEvent {}

class StartServiceEvent extends NotificationEvent {}

class StopServiceEvent extends NotificationEvent {}

class NotificationReceivedEvent extends NotificationEvent {
  final String title;
  final String body;
  final String packageName;
  final DateTime? timestamp;

  NotificationReceivedEvent({
    required this.title,
    required this.body,
    required this.packageName,
    this.timestamp,
  });
}

class ClearAllDataEvent extends NotificationEvent {}

// New events for better testing and debugging
class InjectTestNotificationEvent extends NotificationEvent {}

class RefreshNotificationCountEvent extends NotificationEvent {}

class ServiceHealthCheckEvent extends NotificationEvent {}

class UploadPendingNotificationsEvent extends NotificationEvent {}
