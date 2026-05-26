import 'package:flutter/material.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../core/constants/privacy_constants.dart';
import '../../../widgets/flow_safe_app_header.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: FlowSafeColors.creamSurface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            const FlowSafeAppHeader(),
            Text(
              'Insights',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Patterns and observations based on your logged history.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            _InsightCard(
              background: FlowSafeColors.insightMint,
              icon: Icons.autorenew_rounded,
              title: 'Cycle History',
              body: RichText(
                text: TextSpan(
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF3D3D3D),
                    height: 1.35,
                  ),
                  children: const [
                    TextSpan(text: 'Your average cycle length is '),
                    TextSpan(
                      text: '31 days.',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _InsightCard(
              background: FlowSafeColors.insightBlue,
              icon: Icons.water_drop_outlined,
              title: 'Period Duration',
              body: RichText(
                text: TextSpan(
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF3D3D3D),
                    height: 1.35,
                  ),
                  children: [
                    const TextSpan(text: 'Your average period lasts '),
                    TextSpan(
                      text: '5 days.',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: FlowSafeColors.flowVeryHeavyBg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _InsightCard(
              background: Colors.white,
              border: Border.all(color: const Color(0xFFE8E8E6)),
              icon: Icons.trending_up_rounded,
              title: 'Symptom Trends',
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cramps are your most common symptom logged.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFF3D3D3D),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Tag(label: 'Cramps', bg: FlowSafeColors.insightTagLavender),
                      _Tag(label: 'Fatigue', bg: const Color(0xFFF0F0F0)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _InsightCard(
              background: Colors.white,
              border: Border.all(color: const Color(0xFFE8E8E6)),
              icon: Icons.bar_chart_rounded,
              title: 'Prediction Confidence',
              titleTrailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: FlowSafeColors.navPill,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Medium',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: FlowSafeColors.sage,
                  ),
                ),
              ),
              body: Text(
                'More history improves estimates.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF7A7A7A),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F3F1),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 22, color: FlowSafeColors.sage),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      PrivacyConstants.medicalDisclaimer,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF555555),
                        height: 1.4,
                      ),
                    ),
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

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.bg});

  final String label;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: const Color(0xFF4A4A4A),
            ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.background,
    required this.icon,
    required this.title,
    required this.body,
    this.border,
    this.titleTrailing,
  });

  final Color background;
  final IconData icon;
  final String title;
  final Widget body;
  final BoxBorder? border;
  final Widget? titleTrailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(28),
        border: border,
        boxShadow: [
          if (border == null)
            BoxShadow(
              color: FlowSafeColors.sage.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: const Color(0xFF5C5C5C)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2C2C2C),
                        ),
                      ),
                    ),
                    ?titleTrailing,
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          body,
        ],
      ),
    );
  }
}
