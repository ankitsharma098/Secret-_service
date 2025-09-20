import 'package:flutter/material.dart';
import 'model/app_state.dart';

class StatsCard extends StatelessWidget {
  final int notificationCount;
  final ServiceStatus serviceStatus;

  const StatsCard({
    super.key,
    required this.notificationCount,
    required this.serviceStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Notifications Captured',
                    notificationCount.toString(),
                    Icons.notifications,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    'Service Status',
                    _getServiceStatusText(),
                    _getServiceStatusIcon(),
                    _getServiceStatusColor(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        // color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _getServiceStatusText() {
    switch (serviceStatus) {
      case ServiceStatus.running:
        return 'Active';
      case ServiceStatus.starting:
        return 'Starting';
      case ServiceStatus.error:
        return 'Error';
      case ServiceStatus.stopped:
        return 'Stopped';
    }
  }

  IconData _getServiceStatusIcon() {
    switch (serviceStatus) {
      case ServiceStatus.running:
        return Icons.check_circle;
      case ServiceStatus.starting:
        return Icons.hourglass_empty;
      case ServiceStatus.error:
        return Icons.error;
      case ServiceStatus.stopped:
        return Icons.stop_circle;
    }
  }

  Color _getServiceStatusColor() {
    switch (serviceStatus) {
      case ServiceStatus.running:
        return Colors.green;
      case ServiceStatus.starting:
        return Colors.orange;
      case ServiceStatus.error:
        return Colors.red;
      case ServiceStatus.stopped:
        return Colors.grey;
    }
  }
}
