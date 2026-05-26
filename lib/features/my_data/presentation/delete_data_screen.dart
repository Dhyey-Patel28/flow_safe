import 'package:flutter/material.dart';

class DeleteDataScreen extends StatelessWidget {
  const DeleteDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delete Data')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Delete all data',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'This will delete your local data from this device. '
            'Because the app does not use cloud storage, deleted data cannot be recovered.',
          ),
          const SizedBox(height: 20),
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Warning:\n\n'
                'This action will delete your period logs, symptoms, notes, '
                'predictions, and settings from this device.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Delete feature coming soon.'),
                ),
              );
            },
            child: const Text('Delete all data'),
          ),
        ],
      ),
    );
  }
}