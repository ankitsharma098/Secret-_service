import 'package:equatable/equatable.dart';
import '../models/user_model.dart';
import '../models/notification_model.dart';

class AdminState extends Equatable {
  final List<UserModel> users;
  final UserModel? selectedUser;
  final List<NotificationData> userNotifications;
  final List<NotificationData> recentNotifications;
  final int userNotificationCount;
  final int todayNotificationCount;
  final int weekNotificationCount;
  final bool isLoading;
  final String? errorMessage;

  const AdminState({
    this.users = const [],
    this.selectedUser,
    this.userNotifications = const [],
    this.recentNotifications = const [],
    this.userNotificationCount = 0,
    this.todayNotificationCount = 0,
    this.weekNotificationCount = 0,
    this.isLoading = false,
    this.errorMessage,
  });

  AdminState copyWith({
    List<UserModel>? users,
    UserModel? selectedUser,
    List<NotificationData>? userNotifications,
    List<NotificationData>? recentNotifications,
    int? userNotificationCount,
    int? todayNotificationCount,
    int? weekNotificationCount,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AdminState(
      users: users ?? this.users,
      selectedUser: selectedUser ?? this.selectedUser,
      userNotifications: userNotifications ?? this.userNotifications,
      recentNotifications: recentNotifications ?? this.recentNotifications,
      userNotificationCount: userNotificationCount ?? this.userNotificationCount,
      todayNotificationCount: todayNotificationCount ?? this.todayNotificationCount,
      weekNotificationCount: weekNotificationCount ?? this.weekNotificationCount,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    users,
    selectedUser,
    userNotifications,
    recentNotifications,
    userNotificationCount,
    todayNotificationCount,
    weekNotificationCount,
    isLoading,
    errorMessage,
  ];
}