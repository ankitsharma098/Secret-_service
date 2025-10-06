// user_app/lib/models/notification_model.dart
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
  final bool isUploaded;

  const NotificationData({
    required this.id,
    required this.title,
    required this.body,
    required this.packageName,
    required this.timestamp,
    this.appName,
    required this.userId,
    this.isUploaded = false,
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
      isUploaded: true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'body': body,
      'package': packageName,
      'timestamp': Timestamp.fromDate(timestamp),
      'appName': appName,
      'userId': userId,
      'deviceId': 'device_${DateTime.now().millisecondsSinceEpoch}',
    };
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
    isUploaded,
  ];
}