# flow_safe

A privacy-first offline period tracker. Your data lives only on your device — no accounts, no cloud, no analytics.

## Getting Started

This project is a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Code generation (Drift)

The persistence layer uses [Drift](https://drift.simonbinder.eu/), which generates
`*.g.dart` files from the table and DAO definitions under `lib/data/local_db/`.
Run codegen after pulling new changes or editing any table/DAO/database file:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

Use `dart run build_runner watch` while iterating on schema or DAO changes to
regenerate automatically.

## Tests

```bash
flutter test
```

Repository tests open an in-memory SQLite database via `NativeDatabase.memory()`,
so no platform channels are needed. Widget tests use the `InMemory*Repository`
classes from `lib/data/repositories_memory/` as Riverpod overrides.

## Design system

FlowSafe ships a small, opinionated design system so every screen can be
assembled from the same primitives.

- **Tokens** ([lib/app/flow_safe_tokens.dart](lib/app/flow_safe_tokens.dart)) —
  `Insets`, `Radii`, `Elevations`, and `Motion` (durations + curves). Use these
  instead of magic numbers; never hand-roll a duration or radius.
- **Colors** ([lib/app/flow_safe_colors.dart](lib/app/flow_safe_colors.dart)) —
  the cream surface, sage primary, soft burgundy flow scale, plus the text /
  border / accent tokens. Prefer `colorScheme.*` (driven by these) over raw
  hex literals so dark mode and theming stay consistent.
- **Theme** ([lib/app/theme.dart](lib/app/theme.dart)) — full Material 3
  light + dark themes wired with component themes for buttons, chips, sliders,
  switches, list tiles, dialogs, and bottom sheets. Most surfaces should not
  need to override these.
- **Chrome** — every screen uses
  [`FlowSafeAppBar`](lib/widgets/flow_safe_app_bar.dart) (or its
  `FlowSafeSliverAppBar.large` variant) for a consistent title, lock action,
  and status-bar styling. Avoid raw `AppBar`s in feature code.
- **Section primitives** —
  [`FlowSafeSectionCard`](lib/widgets/flow_safe_section_card.dart),
  [`FlowSafeListTile`](lib/widgets/flow_safe_list_tile.dart),
  [`FlowSafeEmptyState`](lib/widgets/flow_safe_empty_state.dart),
  [`FlowSafeSkeleton`](lib/widgets/flow_safe_skeleton.dart), and the small
  `CustomPainter` set in
  [`flow_safe_illustration.dart`](lib/widgets/flow_safe_illustration.dart)
  cover most screen layouts without bringing in image assets.
- **Day sheet** — the shared
  [`FlowSafeDaySheet`](lib/widgets/flow_safe_day_sheet.dart) collects flow,
  pain, and a note in one save. Both Today and Calendar present it.
- **Haptics** — wrap haptic calls in
  [`Haptics`](lib/services/haptics/haptics_service.dart), which automatically
  respects `MediaQuery.disableAnimations` as a "reduced effects" hint.
- **Motion** — page transitions go through go_router's
  `CustomTransitionPage` fade-through. Tile selection, prediction headlines,
  and day-sheet hand-offs lean on `AnimatedScale`, `AnimatedSwitcher`, and
  `Hero` driven by the durations in `Motion.*`.
