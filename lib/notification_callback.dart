import 'dart:isolate';
import 'dart:developer';
import 'dart:ui';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';

@pragma('vm:entry-point')
void notificationCallback(NotificationEvent event) {
  log('📩 Native notification received: ${event.title}');

  final sendPort = IsolateNameServer.lookupPortByName('notification_port');
  if (sendPort != null) {
    sendPort.send(event);
  } else {
    log('❌ No send port found. Notification dropped.');
  }
}
