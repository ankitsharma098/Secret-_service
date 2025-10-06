// user_app/lib/bloc/notification_event.dart
import 'package:equatable/equatable.dart';

abstract class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object> get props => [];
}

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

  const NotificationReceivedEvent({
    required this.title,
    required this.body,
    required this.packageName,
  });

  @override
  List<Object> get props => [title, body, packageName];
}

class ClearAllDataEvent extends NotificationEvent {}