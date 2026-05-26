import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../app/flow_safe_colors.dart';

/// Top bar matching FlowSafe mockups: lock, centered wordmark, profile.
class FlowSafeAppHeader extends StatelessWidget {
  const FlowSafeAppHeader({
    super.key,
    this.leading,
  });

  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
      child: Row(
        children: [
          leading ??
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.lock_outline_rounded),
                color: FlowSafeColors.sage,
                tooltip: 'Privacy',
              ),
          Expanded(
            child: Text(
              AppConstants.appName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: FlowSafeColors.sageMuted,
                    letterSpacing: -0.02,
                  ),
            ),
          ),
          CircleAvatar(
            radius: 22,
            backgroundColor: FlowSafeColors.navPill.withValues(alpha: 0.6),
            child: Icon(
              Icons.person_outline_rounded,
              color: FlowSafeColors.sage,
            ),
          ),
        ],
      ),
    );
  }
}
