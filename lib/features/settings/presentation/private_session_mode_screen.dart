import 'package:flutter/material.dart';

class PrivateSessionModeScreen extends StatelessWidget {
  const PrivateSessionModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Private Session Mode')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Private Session Mode',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'In this mode, your logs are not kept after you close the app. '
            'Export before closing if you want to save them.',
          ),
          const SizedBox(height: 20),
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Important:\n\n'
                'If you close the app without exporting, your session data will be deleted. '
                'We cannot recover it.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            value: false,
            onChanged: null,
            title: const Text('Enable Private Session Mode'),
            subtitle: const Text('Coming soon.'),
          ),
        ],
      ),
    );
  }
}