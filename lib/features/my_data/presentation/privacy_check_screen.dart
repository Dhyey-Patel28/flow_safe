import 'package:flutter/material.dart';

class PrivacyCheckScreen extends StatelessWidget {
  const PrivacyCheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      'No account required',
      'No ads',
      'No analytics trackers',
      'No cloud database',
      'No admin access to your data',
      'No automatic crash reports',
      'No remote push notifications',
      'Works offline',
      'Data stays on your device',
      'Export only when you choose',
      'Delete anytime',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Check')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Privacy Check',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'This screen explains what the app does and does not do.',
          ),
          const SizedBox(height: 20),
          for (final item in items)
            Card(
              child: ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(item),
              ),
            ),
        ],
      ),
    );
  }
}