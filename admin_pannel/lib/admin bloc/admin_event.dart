// admin_panel/lib/bloc/admin_event.dart
import 'package:equatable/equatable.dart';

abstract class AdminEvent extends Equatable {
  const AdminEvent();

  @override
  List<Object> get props => [];
}

class LoadUsersEvent extends AdminEvent {}

class LoadUserDetailsEvent extends AdminEvent {
  final String userId;

  const LoadUserDetailsEvent(this.userId);

  @override
  List<Object> get props => [userId];
}

class DeleteUserEvent extends AdminEvent {
  final String userId;

  const DeleteUserEvent(this.userId);

  @override
  List<Object> get props => [userId];
}

class UpdateUserEvent extends AdminEvent {
  final String userId;
  final Map<String, dynamic> updates;

  const UpdateUserEvent(this.userId, this.updates);

  @override
  List<Object> get props => [userId, updates];
}

class LoadNotificationsEvent extends AdminEvent {
  final String? userId;

  const LoadNotificationsEvent([this.userId]);

  @override
  List<Object> get props => [userId ?? 'all'];
}

class LoadStatisticsEvent extends AdminEvent {}