import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../data/models/flow_level.dart';
import '../../../widgets/flow_safe_app_header.dart';

class _DayMarkers {
  const _DayMarkers(this.day, this.levels);

  final int day;
  final List<FlowLevel> levels;
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _visibleMonth;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _visibleMonth = DateTime(n.year, n.month);
    _syncSelectionForVisibleMonth();
  }

  static const _sampleMarkers = <int, List<FlowLevel>>{
    4: [FlowLevel.light],
    5: [FlowLevel.light, FlowLevel.heavy],
    6: [FlowLevel.heavy, FlowLevel.heavy, FlowLevel.heavy],
    7: [FlowLevel.heavy, FlowLevel.heavy],
    8: [FlowLevel.light],
  };

  List<_DayMarkers> _recentLogs() {
    return const [
      _DayMarkers(8, [FlowLevel.light]),
      _DayMarkers(7, [FlowLevel.heavy]),
      _DayMarkers(6, [FlowLevel.medium]),
    ];
  }

  void _syncSelectionForVisibleMonth() {
    final now = DateTime.now();
    final cur = DateTime(now.year, now.month, now.day);
    if (cur.year == _visibleMonth.year && cur.month == _visibleMonth.month) {
      _selectedDate = cur;
    } else {
      _selectedDate = null;
    }
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
      _syncSelectionForVisibleMonth();
    });
  }

  void _onDayTapped(int day) {
    final tapped = DateTime(_visibleMonth.year, _visibleMonth.month, day);
    setState(() => _selectedDate = tapped);
    _openDaySheet(context, tapped);
  }

  void _openDaySheet(BuildContext context, DateTime date) {
    final theme = Theme.of(context);
    final title = DateFormat('EEEE, MMMM d').format(date);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: FlowSafeColors.creamSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Log flow for this day',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF6B6B6B),
                  ),
                ),
                const SizedBox(height: 16),
                for (final level in FlowLevel.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: level.flowBackground,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${level.label} saved for ${DateFormat('MMM d').format(date)}',
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.water_drop_rounded,
                                color: level.flowForeground,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                level.label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: level.flowForeground,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _isDaySelected(int day) {
    if (_selectedDate == null) return false;
    return _selectedDate!.year == _visibleMonth.year &&
        _selectedDate!.month == _visibleMonth.month &&
        _selectedDate!.day == day;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monthTitle = DateFormat('MMMM').format(_visibleMonth);
    final firstWeekday = DateTime(_visibleMonth.year, _visibleMonth.month).weekday % 7;
    final daysInMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;

    return Scaffold(
      backgroundColor: FlowSafeColors.creamSurface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            const FlowSafeAppHeader(),
            Text(
              'Calendar',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              shadowColor: FlowSafeColors.sage.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => _shiftMonth(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                          color: FlowSafeColors.sage,
                        ),
                        Expanded(
                          child: Text(
                            monthTitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF2C2C2C),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _shiftMonth(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                          color: FlowSafeColors.sage,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                          .map(
                            (d) => Expanded(
                              child: Text(
                                d,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: const Color(0xFF9CA3A0),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: firstWeekday + daysInMonth,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisExtent: 52,
                      ),
                      itemBuilder: (context, index) {
                        if (index < firstWeekday) return const SizedBox.shrink();
                        final day = index - firstWeekday + 1;
                        final isSelected = _isDaySelected(day);
                        final markers = _sampleMarkers[day] ?? const <FlowLevel>[];

                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _onDayTapped(day),
                            customBorder: const CircleBorder(),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    curve: Curves.easeOut,
                                    width: 36,
                                    height: 36,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isSelected ? FlowSafeColors.sage : null,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$day',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight:
                                            isSelected ? FontWeight.w700 : FontWeight.w500,
                                        color: isSelected
                                            ? Colors.white
                                            : const Color(0xFF2C2C2C),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  SizedBox(
                                    height: 6,
                                    child: markers.isEmpty
                                        ? null
                                        : Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              for (final m in markers.take(3))
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(horizontal: 1),
                                                  child: Container(
                                                    width: 5,
                                                    height: 5,
                                                    decoration: BoxDecoration(
                                                      color: m.markerDot,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Recent Logs',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 12),
            for (final log in _recentLogs())
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RecentLogRow(
                  monthLabel: DateFormat('MMM').format(_visibleMonth),
                  day: log.day,
                  primary: log.levels.first,
                  subtitle: log.levels.first.label +
                      (log.levels.length > 1 ? ' + more' : ''),
                ),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _RecentLogRow extends StatelessWidget {
  const _RecentLogRow({
    required this.monthLabel,
    required this.day,
    required this.primary,
    required this.subtitle,
  });

  final String monthLabel;
  final int day;
  final FlowLevel primary;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkDrop = primary == FlowLevel.heavy ||
        primary == FlowLevel.veryHeavy ||
        primary == FlowLevel.medium;
    final circleBg = primary.flowBackground;
    final iconColor = isDarkDrop ? Colors.white : primary.flowForeground;

    return Card(
      elevation: 1,
      shadowColor: FlowSafeColors.sage.withValues(alpha: 0.06),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: circleBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.water_drop_rounded, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$monthLabel $day',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF6B6B6B),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: FlowSafeColors.sage.withValues(alpha: 0.5)),
            ],
          ),
        ),
      ),
    );
  }
}
