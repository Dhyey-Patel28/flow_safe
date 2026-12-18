import 'package:flutter/material.dart';

import '../app/flow_safe_tokens.dart';
import 'flow_safe_section_card.dart';

/// A [FlowSafeSectionCard] that shows a short summary and keeps the longer
/// explanation one tap away, so a screen stays calm instead of becoming a
/// wall of text. The summary must stand on its own: anything a person must
/// not miss belongs in it, not in [details].
class FlowSafeExpandableCard extends StatefulWidget {
  const FlowSafeExpandableCard({
    super.key,
    required this.title,
    required this.icon,
    required this.summary,
    required this.details,
    this.tone = FlowSafeSectionTone.white,
    this.titleTrailing,
  });

  final String title;
  final IconData icon;
  final Widget summary;
  final Widget details;
  final FlowSafeSectionTone tone;
  final Widget? titleTrailing;

  @override
  State<FlowSafeExpandableCard> createState() => _FlowSafeExpandableCardState();
}

class _FlowSafeExpandableCardState extends State<FlowSafeExpandableCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FlowSafeSectionCard(
      tone: widget.tone,
      icon: widget.icon,
      title: widget.title,
      titleTrailing: widget.titleTrailing,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          widget.summary,
          AnimatedSize(
            duration: Motion.fast,
            curve: Motion.gentle,
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    padding: const EdgeInsets.only(top: Insets.sm),
                    child: widget.details,
                  )
                : const SizedBox(width: double.infinity),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              expanded: _open,
              label: '${_open ? 'Show less' : 'Read more'}: ${widget.title}',
              excludeSemantics: true,
              button: true,
              onTap: () => setState(() => _open = !_open),
              child: TextButton(
                onPressed: () => setState(() => _open = !_open),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 40),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  alignment: Alignment.centerLeft,
                  foregroundColor: theme.colorScheme.primary,
                ),
                child: Text(_open ? 'Show less' : 'Read more'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
