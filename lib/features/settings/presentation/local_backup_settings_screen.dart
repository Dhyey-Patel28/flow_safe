import 'package:flutter/material.dart';

class LocalBackupSettingsScreen extends StatelessWidget {
  const LocalBackupSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Local Backup')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Local encrypted backup',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'This optional backup stays inside app-private storage. '
            'It is not uploaded anywhere.',
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            value: false,
            onChanged: null,
            title: const Text('Keep local encrypted backup'),
            subtitle: const Text('Off by default. Coming soon.'),
          ),
          const SizedBox(height: 20),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Backup note:\n\n'
                'This is different from export. Export creates a file only when you choose. '
                'Local backup stays inside the app.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}