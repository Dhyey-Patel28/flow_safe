import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../data/models/flow_level.dart';
import '../../../widgets/flow_safe_app_header.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  void _showLogSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime.now();
    final titleDate = DateFormat('EEEE, MMMM d').format(today);
    final flowLevels = FlowLevel.values;

    return Scaffold(
      backgroundColor: FlowSafeColors.creamSurface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            const FlowSafeAppHeader(),
            Text(
              'Today',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              titleDate,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: const Color(0xFF6B6B6B),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'How is your flow today?',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2C2C2C),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              elevation: 2,
              shadowColor: FlowSafeColors.sage.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.15,
                  children: [
                    for (final level in flowLevels)
                      Material(
                        color: level.flowBackground,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _showLogSnack(
                            context,
                            '${level.label} saved on this device',
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.water_drop_rounded,
                                color: level.flowForeground,
                                size: 26,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                level.label,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: level.flowForeground,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _ActionChip(
                  icon: Icons.add_rounded,
                  label: 'Log Symptoms',
                  onTap: () => _showLogSnack(context, 'Symptom logging opens here soon.'),
                ),
                _ActionChip(
                  icon: Icons.healing_outlined,
                  label: 'Pain Level',
                  onTap: () => _showLogSnack(context, 'Pain level logging opens here soon.'),
                ),
                _ActionChip(
                  icon: Icons.edit_note_rounded,
                  label: 'Notes',
                  onTap: () => _showLogSnack(context, 'Notes open here soon.'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: FlowSafeColors.predictionCard,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: FlowSafeColors.sage.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: FlowSafeColors.predictionIconBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: FlowSafeColors.sage,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Next predicted period: May 19–24',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF2F3D2E),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 16,
                                  color: FlowSafeColors.sage.withValues(alpha: 0.85),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Predictions are calculated locally on your device.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: const Color(0xFF5A6558),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Saved only on this device.',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: const Color(0xFF6B7568),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FlowSafeColors.lavenderChip,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: const Color(0xFF5C5670)),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF4A4458),
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
