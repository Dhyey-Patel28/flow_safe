import 'package:flutter/material.dart';

class AppLockScreen extends StatelessWidget {
  const AppLockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('App Lock')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'App lock',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'Later, this screen will let users protect the app with a PIN, '
            'fingerprint, face unlock, or device lock.',
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            value: false,
            onChanged: null,
            title: const Text('Enable app lock'),
            subtitle: const Text('Coming soon.'),
          ),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Privacy note:\n\n'
                'App lock helps protect your data if someone else uses your phone.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}