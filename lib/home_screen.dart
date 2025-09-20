// home_screen.dart - Updated with Test Features
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:secret_service/service_status_card.dart';
import 'package:secret_service/stats_card.dart';
import 'bloc/notification_bloc.dart';
import 'bloc/notification_event.dart';
import 'conset_dialog.dart';
import 'model/app_state.dart';
import 'notification_list_screen.dart';
import 'repositories/notification_repository.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Secret Service'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          // Notifications list
          IconButton(
            icon: const Icon(Icons.list),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BlocProvider.value(
                  value: context.read<NotificationBloc>(),
                  child: NotificationsListScreen(),
                ),
              ),
            ),
          ),
          // Test notification button (for development)
          IconButton(
            icon: const Icon(Icons.science),
            tooltip: 'Inject Test Notification',
            onPressed: () => _injectTestNotification(context),
          ),
          // Menu
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'clear':
                  _showClearDataDialog(context);
                  break;
                case 'revoke':
                  context.read<NotificationBloc>().add(RevokeConsentEvent());
                  break;
                case 'refresh':
                  context.read<NotificationBloc>().add(CheckPermissionsEvent());
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'refresh',
                child: Text('Refresh Status'),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: Text('Clear All Data'),
              ),
              const PopupMenuItem(
                value: 'revoke',
                child: Text('Revoke Consent'),
              ),
            ],
          ),
        ],
      ),
      body: BlocConsumer<NotificationBloc, AppState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 4),
                action: SnackBarAction(
                  label: 'Dismiss',
                  textColor: Colors.white,
                  onPressed: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  },
                ),
              ),
            );
          }
        },
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () async {
              context.read<NotificationBloc>().add(CheckPermissionsEvent());
              await Future.delayed(const Duration(seconds: 1));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Service Status Card
                  ServiceStatusCard(
                    serviceStatus: state.serviceStatus,
                    hasPermission:
                        state.notificationPermission ==
                        PermissionStatus.granted,
                    hasConsent: state.hasConsentGiven,
                    onRequestPermission: () {
                      context.read<NotificationBloc>().add(
                        RequestPermissionEvent(),
                      );
                    },
                    onGiveConsent: () {
                      _showConsentDialog(context);
                    },
                    onStartService: () {
                      context.read<NotificationBloc>().add(StartServiceEvent());
                    },
                    onStopService: () {
                      context.read<NotificationBloc>().add(StopServiceEvent());
                    },
                  ),

                  const SizedBox(height: 16),

                  // Stats Card
                  StatsCard(
                    notificationCount: state.notificationCount,
                    serviceStatus: state.serviceStatus,
                  ),

                  const SizedBox(height: 16),

                  // System Status Card
                  _buildStatusInfo(state),

                  const SizedBox(height: 16),

                  // Debug/Test Actions Card
                  //_buildDebugActionsCard(context, state),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusInfo(AppState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'System Status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildStatusRow(
              'Notification Permission',
              state.notificationPermission == PermissionStatus.granted,
              state.notificationPermission == PermissionStatus.unknown,
            ),
            _buildStatusRow('User Consent', state.hasConsentGiven, false),
            _buildStatusRow(
              'Service Running',
              state.serviceStatus == ServiceStatus.running,
              state.serviceStatus == ServiceStatus.starting,
            ),
            _buildStatusRow(
              'System Ready',
              state.notificationPermission == PermissionStatus.granted &&
                  state.hasConsentGiven &&
                  state.serviceStatus == ServiceStatus.running,
              false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDebugActionsCard(BuildContext context, AppState state) {
    final bool isSystemReady =
        state.notificationPermission == PermissionStatus.granted &&
        state.hasConsentGiven &&
        state.serviceStatus == ServiceStatus.running;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Test & Debug Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Use these actions to test and debug the notification system:',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 16),

            // Test notification button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isSystemReady
                    ? () => _injectTestNotification(context)
                    : null,
                icon: const Icon(Icons.science),
                label: const Text('Inject Test Notification'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Instructions
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Testing Instructions:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '1. Ensure all permissions are granted and service is running\n'
                    '2. Use "Inject Test Notification" to verify the system works\n'
                    '3. Send yourself messages on WhatsApp, Telegram, etc.\n'
                    '4. Check the notifications list to see captured notifications',
                    style: TextStyle(fontSize: 13, color: Colors.blue.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(String label, bool isGood, bool isLoading) {
    Widget trailing;
    Color color;

    if (isLoading) {
      trailing = const SpinKitFadingCircle(color: Colors.orange, size: 20);
      color = Colors.orange;
    } else if (isGood) {
      trailing = const Icon(Icons.check_circle, color: Colors.green, size: 24);
      color = Colors.green;
    } else {
      trailing = const Icon(Icons.cancel, color: Colors.red, size: 24);
      color = Colors.red;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w500),
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  void _injectTestNotification(BuildContext context) async {
    try {
      final repository = NotificationRepository.instance;
      if (repository != null) {
        await repository.injectTestNotification();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test notification injected successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Repository not available'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error injecting test notification: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showConsentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => ConsentDialog(
        onAccept: () {
          context.read<NotificationBloc>().add(GiveConsentEvent());
          Navigator.of(context).pop();
        },
        onDecline: () => Navigator.of(context).pop(),
      ),
    );
  }

  void _showClearDataDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will permanently delete all captured notifications from the database. This action cannot be undone.\n\n'
          'Are you sure you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<NotificationBloc>().add(ClearAllDataEvent());
              Navigator.of(context).pop();

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Clearing all data...'),
                  backgroundColor: Colors.orange,
                  duration: Duration(seconds: 2),
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}
