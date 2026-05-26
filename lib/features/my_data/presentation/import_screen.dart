import 'package:flutter/material.dart';

class ImportScreen extends StatelessWidget {
  const ImportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import Data')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Import your data',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'Choose a backup file from your device. '
            'The app will check the file before importing.',
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.upload_file),
              title: const Text('Choose backup file'),
              subtitle: const Text('Import a file only when you choose it.'),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Import feature coming soon.'),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Import safety:\n\n'
                '• The app will not upload your file.\n'
                '• The app will not run anything from the file.\n'
                '• You will see a preview before importing.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}