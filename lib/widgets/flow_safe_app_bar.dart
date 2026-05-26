import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/flow_safe_colors.dart';
import '../app/flow_safe_tokens.dart';

/// Standard FlowSafe top bar. Use this on every screen instead of a raw
/// [AppBar] so chrome (status bar style, sage tinting, lock action) stays
/// consistent.
///
/// For the five primary tabs prefer [FlowSafeSliverAppBar.large], which
/// renders the screen title as the hero on first paint and shrinks on scroll.
class FlowSafeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FlowSafeAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.showLockShortcut = true,
    this.centerTitle = false,
  });

  final String title;
  final Widget? leading;
  final List<Widget>? actions;

  /// Adds a default lock action that pushes `/app-lock`. Disable on screens
  /// that already provide their own actions related to security.
  final bool showLockShortcut;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 8);

  @override
  Widget build(BuildContext context) {
    final defaultActions = <Widget>[
      if (showLockShortcut)
        IconButton(
          tooltip: 'Privacy & app lock',
          onPressed: () => context.push('/app-lock'),
          icon: const Icon(Icons.lock_outline_rounded),
        ),
    ];

    return AppBar(
      titleSpacing: leading == null ? Insets.lg : 0,
      title: Text(title),
      centerTitle: centerTitle,
      leading: leading,
      actions: [...?actions, ...defaultActions],
    );
  }
}

/// Large collapsing variant for the primary tabs. Renders the title as a
/// [headlineMedium]-style hero when expanded and shrinks to standard
/// toolbar height on scroll.
class FlowSafeSliverAppBar extends StatelessWidget {
  const FlowSafeSliverAppBar.large({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.showLockShortcut = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showLockShortcut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultActions = <Widget>[
      if (showLockShortcut)
        IconButton(
          tooltip: 'Privacy & app lock',
          onPressed: () => context.push('/app-lock'),
          icon: const Icon(Icons.lock_outline_rounded),
        ),
    ];

    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;

    return SliverAppBar(
      pinned: true,
      stretch: true,
      automaticallyImplyLeading: leading != null,
      leading: leading,
      backgroundColor: theme.scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      shadowColor: FlowSafeColors.sage.withValues(alpha: 0.06),
      elevation: 0,
      scrolledUnderElevation: 0,
      expandedHeight: hasSubtitle ? 132 : 116,
      collapsedHeight: kToolbarHeight,
      toolbarHeight: kToolbarHeight,
      actions: [...?actions, ...defaultActions],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.fromSTEB(
          Insets.xl,
          0,
          Insets.xl,
          Insets.md,
        ),
        expandedTitleScale: 1.0,
        title: _CollapsibleTitle(title: title, subtitle: subtitle),
      ),
    );
  }
}

class _CollapsibleTitle extends StatelessWidget {
  const _CollapsibleTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    final t =
        ((settings?.currentExtent ?? 0) - (settings?.minExtent ?? 0)) /
        ((settings?.maxExtent ?? 1) - (settings?.minExtent ?? 0));
    final clamped = t.clamp(0.0, 1.0);

    return AnimatedDefaultTextStyle(
      duration: Motion.fast,
      curve: Motion.gentle,
      style: theme.textTheme.headlineMedium!.copyWith(
        fontSize: 22 + (10 * clamped),
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.bottomStart,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (subtitle != null && subtitle!.isNotEmpty && clamped > 0.25)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
