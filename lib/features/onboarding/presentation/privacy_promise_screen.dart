import 'package:flutter/material.dart';

class PrivacyPromiseScreen extends StatelessWidget {
  const PrivacyPromiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      'No account needed',
      'No ads',
      'No cloud storage',
      'No tracking',
      'No automatic crash reports',
      'No remote push notifications',
      'Your data stays on your phone',
      'Export only when you choose',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Promise')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Your data belongs to you.',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'This app is designed to work privately on your device. '
            'It does not need an account, cloud storage, ads, or tracking.',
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