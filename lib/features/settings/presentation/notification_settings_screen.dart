import 'package:flutter/material.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Local reminders',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'This app will use local reminders only. '
            'It will not use remote push notifications.',
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            value: false,
            onChanged: null,
            title: const Text('Remind me to log flow'),
            subtitle: const Text('Coming soon.'),
          ),
          SwitchListTile(
            value: false,
            onChanged: null,
            title: const Text('Period window reminder'),
            subtitle: const Text('Coming soon.'),
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.visibility_off_outlined),
              title: const Text('Private notification text'),
              subtitle: const Text('Default: “Reminder from your tracker”'),
            ),
          ),
        ],
      ),
    );
  }
}