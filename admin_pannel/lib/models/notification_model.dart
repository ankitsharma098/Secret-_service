// admin_panel/lib/models/notification_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class NotificationData extends Equatable {
  final String id;
  final String title;
  final String body;
  final String packageName;
  final DateTime timestamp;
  final String? appName;
  final String userId;
  final String? deviceId;

  const NotificationData({
    required this.id,
    required this.title,
    required this.body,
    required this.packageName,
    required this.timestamp,
    this.appName,
    required this.userId,
    this.deviceId,
  });

  factory NotificationData.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationData(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      packageName: data['package'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      appName: data['appName'],
      userId: data['userId'] ?? '',
      deviceId: data['deviceId'],
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    body,
    packageName,
    timestamp,
    appName,
    userId,
    deviceId,
  ];
}