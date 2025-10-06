import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../admin bloc/admin_bloc.dart';
import '../admin bloc/admin_event.dart';
import '../admin bloc/admin_state.dart';


class NotificationsListScreen extends StatelessWidget {
  final String? userId;

  const NotificationsListScreen({
    super.key,
    this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AdminBloc()..add(LoadNotificationsEvent(userId)),
      child: Scaffold(
        appBar: AppBar(
          title: Text(userId != null ? 'User Notifications' : 'All Notifications'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                context.read<AdminBloc>().add(LoadNotificationsEvent(userId));
              },
            ),
          ],
        ),
        body: BlocBuilder<AdminBloc, AdminState>(
          builder: (context, state) {
            final notifications = userId != null
                ? state.userNotifications
                : state.recentNotifications;

            if (state.isLoading && notifications.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (notifications.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.notifications_off,
                      size: 64,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No notifications found',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return _buildNotificationItem(context, notification);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildNotificationItem(BuildContext context, notification) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.indigo.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            _getAppIcon(notification.packageName),
            color: Colors.indigo,
            size: 20,
          ),
        ),
        title: Text(
          notification.title.isNotEmpty ? notification.title : 'No Title',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (notification.body.isNotEmpty)
              Text(
                notification.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.apps, size: 12, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  notification.packageName,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const Spacer(),
                Text(
                  _formatTimestamp(notification.timestamp),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
            if (userId == null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.person, size: 12, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    'User: ${notification.userId}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
          ],
        ),
        isThreeLine: true,
        onTap: () => _showNotificationDetails(context, notification),
      ),
    );
  }

  IconData _getAppIcon(String packageName) {
    if (packageName.contains('whatsapp')) return Icons.chat;
    if (packageName.contains('telegram')) return Icons.telegram;
    if (packageName.contains('gmail')) return Icons.email;
    if (packageName.contains('phone')) return Icons.phone;
    if (packageName.contains('sms')) return Icons.sms;
    return Icons.notifications;
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  void _showNotificationDetails(BuildContext context, notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          notification.title.isNotEmpty ? notification.title : 'Notification',
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (notification.body.isNotEmpty) ...[
                const Text(
                  'Content:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(notification.body),
                const SizedBox(height: 12),
              ],
              const Text(
                'Package:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(notification.packageName),
              const SizedBox(height: 12),
              const Text(
                'User ID:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(notification.userId),
              const SizedBox(height: 12),
              const Text(
                'Timestamp:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(notification.timestamp.toString()),
              if (notification.deviceId != null) ...[
                const SizedBox(height: 12),
                const Text(
                  'Device ID:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(notification.deviceId!),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}