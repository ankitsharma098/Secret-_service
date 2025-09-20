import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import 'model/app_state.dart';

class ServiceStatusCard extends StatelessWidget {
  final ServiceStatus serviceStatus;
  final bool hasPermission;
  final bool hasConsent;
  final VoidCallback onRequestPermission;
  final VoidCallback onGiveConsent;
  final VoidCallback onStartService;
  final VoidCallback onStopService;

  const ServiceStatusCard({
    super.key,
    required this.serviceStatus,
    required this.hasPermission,
    required this.hasConsent,
    required this.onRequestPermission,
    required this.onGiveConsent,
    required this.onStartService,
    required this.onStopService,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _buildStatusIcon(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getStatusTitle(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _getStatusSubtitle(),
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildActionButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIcon() {
    switch (serviceStatus) {
      case ServiceStatus.running:
        return const Icon(Icons.check_circle, color: Colors.green, size: 32);
      case ServiceStatus.starting:
        return const SpinKitFadingCircle(color: Colors.orange, size: 32);
      case ServiceStatus.error:
        return const Icon(Icons.error, color: Colors.red, size: 32);
      case ServiceStatus.stopped:
        return const Icon(Icons.stop_circle, color: Colors.grey, size: 32);
    }
  }

  String _getStatusTitle() {
    switch (serviceStatus) {
      case ServiceStatus.running:
        return 'Service Active';
      case ServiceStatus.starting:
        return 'Starting Service...';
      case ServiceStatus.error:
        return 'Service Error';
      case ServiceStatus.stopped:
        return 'Service Stopped';
    }
  }

  String _getStatusSubtitle() {
    if (!hasPermission) {
      return 'Notification access permission required';
    }
    if (!hasConsent) {
      return 'User consent required';
    }

    switch (serviceStatus) {
      case ServiceStatus.running:
        return 'Capturing notifications securely';
      case ServiceStatus.starting:
        return 'Initializing notification capture';
      case ServiceStatus.error:
        return 'Please try restarting the service';
      case ServiceStatus.stopped:
        return 'Ready to start capturing';
    }
  }

  Widget _buildActionButton() {
    if (!hasPermission) {
      return ElevatedButton.icon(
        onPressed: onRequestPermission,
        icon: const Icon(Icons.security),
        label: const Text('Grant Permission'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
        ),
      );
    }

    if (!hasConsent) {
      return ElevatedButton.icon(
        onPressed: onGiveConsent,
        icon: const Icon(Icons.privacy_tip),
        label: const Text('Give Consent'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
      );
    }

    if (serviceStatus == ServiceStatus.running) {
      return ElevatedButton.icon(
        onPressed: onStopService,
        icon: const Icon(Icons.stop),
        label: const Text('Stop Service'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
      );
    }

    if (serviceStatus == ServiceStatus.starting) {
      return ElevatedButton.icon(
        onPressed: null,
        icon: const SpinKitThreeBounce(color: Colors.white, size: 16),
        label: const Text('Starting...'),
      );
    }

    return ElevatedButton.icon(
      onPressed: onStartService,
      icon: const Icon(Icons.play_arrow),
      label: const Text('Start Service'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
    );
  }
}
