import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/admin_service.dart';
import 'admin_event.dart';
import 'admin_state.dart';

class AdminBloc extends Bloc<AdminEvent, AdminState> {
  final AdminService _adminService;
  StreamSubscription? _usersSubscription;
  StreamSubscription? _notificationsSubscription;

  AdminBloc() : _adminService = AdminService(), super(const AdminState()) {
    on<LoadUsersEvent>(_onLoadUsers);
    on<LoadUserDetailsEvent>(_onLoadUserDetails);
    on<DeleteUserEvent>(_onDeleteUser);
    on<UpdateUserEvent>(_onUpdateUser);
    on<LoadNotificationsEvent>(_onLoadNotifications);
    on<LoadStatisticsEvent>(_onLoadStatistics);

    // Start listening to users
    add(LoadUsersEvent());
  }

  Future<void> _onLoadUsers(
      LoadUsersEvent event,
      Emitter<AdminState> emit,
      ) async {
    emit(state.copyWith(isLoading: true));

    try {
      _usersSubscription?.cancel();
      _usersSubscription = _adminService.getUsersStream().listen(
            (users) {
          emit(state.copyWith(users: users, isLoading: false));
        },
        onError: (error) {
          emit(state.copyWith(
            errorMessage: 'Failed to load users: $error',
            isLoading: false,
          ));
        },
      );
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to load users: $e',
        isLoading: false,
      ));
    }
  }

  Future<void> _onLoadUserDetails(
      LoadUserDetailsEvent event,
      Emitter<AdminState> emit,
      ) async {
    emit(state.copyWith(isLoading: true));

    try {
      final user = await _adminService.getUser(event.userId);
      if (user != null) {
        // Load user's recent notifications
        final notifications = await _adminService.getUserNotificationsStream(event.userId).first;

        // Calculate statistics
        final now = DateTime.now();
        final today = notifications.where((n) =>
        n.timestamp.year == now.year &&
            n.timestamp.month == now.month &&
            n.timestamp.day == now.day
        ).length;

        final weekAgo = now.subtract(const Duration(days: 7));
        final week = notifications.where((n) => n.timestamp.isAfter(weekAgo)).length;

        emit(state.copyWith(
          selectedUser: user,
          recentNotifications: notifications.take(5).toList(),
          userNotificationCount: notifications.length,
          todayNotificationCount: today,
          weekNotificationCount: week,
          isLoading: false,
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to load user details: $e',
        isLoading: false,
      ));
    }
  }

  Future<void> _onDeleteUser(
      DeleteUserEvent event,
      Emitter<AdminState> emit,
      ) async {
    try {
      await _adminService.deleteUser(event.userId);
      emit(state.copyWith(errorMessage: null));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to delete user: $e'));
    }
  }

  Future<void> _onUpdateUser(
      UpdateUserEvent event,
      Emitter<AdminState> emit,
      ) async {
    try {
      await _adminService.updateUser(event.userId, event.updates);
      emit(state.copyWith(errorMessage: null));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to update user: $e'));
    }
  }

  Future<void> _onLoadNotifications(
      LoadNotificationsEvent event,
      Emitter<AdminState> emit,
      ) async {
    try {
      _notificationsSubscription?.cancel();

      if (event.userId != null) {
        _notificationsSubscription =
            _adminService.getUserNotificationsStream(event.userId!).listen(
                  (notifications) {
                emit(state.copyWith(userNotifications: notifications));
              },
              onError: (error) {
                emit(state.copyWith(
                  errorMessage: 'Failed to load notifications: $error',
                ));
              },
            );
      }
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to load notifications: $e',
      ));
    }
  }

  Future<void> _onLoadStatistics(
      LoadStatisticsEvent event,
      Emitter<AdminState> emit,
      ) async {
    try {
      final stats = await _adminService.getStatistics();
      // You can add more detailed statistics here
      emit(state.copyWith(errorMessage: null));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to load statistics: $e'));
    }
  }

  @override
  Future<void> close() async {
    await _usersSubscription?.cancel();
    await _notificationsSubscription?.cancel();
    return super.close();
  }
}