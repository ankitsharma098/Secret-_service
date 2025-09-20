import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class NotificationData extends Equatable {
  final String id;
  final String title;
  final String body;
  final String packageName;
  final DateTime timestamp;
  final String? appName;
  final bool isUploaded;

  const NotificationData({
    required this.id,
    required this.title,
    required this.body,
    required this.packageName,
    required this.timestamp,
    this.appName,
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
      'deviceId': 'device_${DateTime.now().millisecondsSinceEpoch}',
    };
  }

  NotificationData copyWith({
    String? id,
    String? title,
    String? body,
    String? packageName,
    DateTime? timestamp,
    String? appName,
    bool? isUploaded,
  }) {
    return NotificationData(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      packageName: packageName ?? this.packageName,
      timestamp: timestamp ?? this.timestamp,
      appName: appName ?? this.appName,
      isUploaded: isUploaded ?? this.isUploaded,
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
    isUploaded,
  ];
}
