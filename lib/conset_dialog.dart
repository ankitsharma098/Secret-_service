import 'package:flutter/material.dart';

class ConsentDialog extends StatelessWidget {
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const ConsentDialog({
    super.key,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Privacy Consent',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: const SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Secret Service will capture ALL notifications from ALL apps on your device and upload them to our secure cloud database.',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 12),
            Text('This includes:'),
            SizedBox(height: 8),
            Text('• Message content from messaging apps'),
            Text('• App notifications and alerts'),
            Text('• System notifications'),
            Text('• Any other notification that appears on your device'),
            SizedBox(height: 12),
            Text(
              'Data Handling:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 8),
            Text('• Data is encrypted during transmission'),
            Text('• You can revoke consent and delete all data anytime'),
            Text('• Data is used for research purposes only'),
            SizedBox(height: 12),
            Text(
              'By accepting, you acknowledge that you understand and consent to this data collection.',
              style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: onDecline, child: const Text('Decline')),
        ElevatedButton(
          onPressed: onAccept,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
          ),
          child: const Text('Accept & Continue'),
        ),
      ],
    );
  }
}
