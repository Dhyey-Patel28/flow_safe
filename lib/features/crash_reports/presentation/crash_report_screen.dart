import 'package:flutter/material.dart';

class CrashReportScreen extends StatelessWidget {
  const CrashReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const sampleReport = '''
Crash Report

Error code: SAMPLE-001
App version: 0.1.0
Platform: unknown
OS version: unknown

Not included:
- Period logs
- Symptoms
- Notes
- Export files
- Personal identifiers
''';

    return Scaffold(
      appBar: AppBar(title: const Text('Manual Crash Report')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Manual crash report',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'Crash reports are never sent automatically. '
            'You can review a report before choosing to share it.',
          ),
          const SizedBox(height: 20),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(sampleReport),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Copy report feature coming soon.'),
                ),
              );
            },
            child: const Text('Copy report'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Save report feature coming soon.'),
                ),
              );
            },
            child: const Text('Save report as file'),
          ),
        ],
      ),
    );
  }
}