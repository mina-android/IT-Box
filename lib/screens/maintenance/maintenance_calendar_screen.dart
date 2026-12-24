// lib/screens/maintenance/maintenance_calendar_screen.dart
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../database/database_helper.dart';
import '../../services/currency_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/haptics.dart';
import '../../widgets/common_widgets.dart';

class MaintenanceCalendarScreen extends StatefulWidget {
  const MaintenanceCalendarScreen({super.key});

  @override
  State<MaintenanceCalendarScreen> createState() =>
      _MaintenanceCalendarScreenState();
}

class _MaintenanceCalendarScreenState extends State<MaintenanceCalendarScreen> {
  final _db = DatabaseHelper();
  late final Listenable _tablesListenable;

  DateTime _selectedMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime? _selectedDay = DateTime.now();

  List<Map<String, dynamic>> _allLogs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedMaintenanceLogs;
    if (cached != null) {
      _allLogs = cached;
      _loading = false;
    }
    _tablesListenable = _db.tables(['device_maintenance_logs']);
    _tablesListenable.addListener(_onTablesChanged);
    _load();
  }

  @override
  void dispose() {
    _tablesListenable.removeListener(_onTablesChanged);
    super.dispose();
  }

  void _onTablesChanged() {
    if (mounted) {
      _load();
    }
  }

  Future<void> _load() async {
    final logs = await _db.getAllMaintenanceLogs();
    if (!mounted) {
      return;
    }
    setState(() {
      _allLogs = logs;
      _loading = false;
    });
  }

  void _prevMonth() {
    AppHaptics.tap(context, HapticStrength.light);
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
      _selectedDay = _selectedMonth;
    });
  }

  void _nextMonth() {
    AppHaptics.tap(context, HapticStrength.light);
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
      _selectedDay = _selectedMonth;
    });
  }

  Map<int, List<Map<String, dynamic>>> _getLogsByDayForMonth() {
    final map = <int, List<Map<String, dynamic>>>{};
    for (final log in _allLogs) {
      final dateStr = (log['is_planned'] == 1 &&
              (log['planned_date'] as String? ?? '').isNotEmpty)
          ? log['planned_date'] as String
          : log['date'] as String? ?? '';
      try {
        final dt = DateTime.parse(dateStr);
        if (dt.year == _selectedMonth.year && dt.month == _selectedMonth.month) {
          map.putIfAbsent(dt.day, () => []).add(log);
        }
      } catch (_) {}
    }
    return map;
  }

  List<Map<String, dynamic>> _getLogsForSelectedDay() {
    if (_selectedDay == null) {
      return const [];
    }
    return _allLogs.where((log) {
      final dateStr = (log['is_planned'] == 1 &&
              (log['planned_date'] as String? ?? '').isNotEmpty)
          ? log['planned_date'] as String
          : log['date'] as String? ?? '';
      try {
        final dt = DateTime.parse(dateStr);
        return dt.year == _selectedDay!.year &&
            dt.month == _selectedDay!.month &&
            dt.day == _selectedDay!.day;
      } catch (_) {
        return false;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final daysInMonth =
        DateUtils.getDaysInMonth(_selectedMonth.year, _selectedMonth.month);
    final firstWeekday =
        DateTime(_selectedMonth.year, _selectedMonth.month, 1).weekday % 7;
    final logsByDay = _getLogsByDayForMonth();
    final dayLogs = _getLogsForSelectedDay();
    final monthName = DateFormat('MMMM yyyy').format(_selectedMonth);

    return Scaffold(
      appBar: const TechnicalAppBar(
        title: 'Maintenance calendar',
        subtitle: 'Planned & completed service timeline',
      ),
      body: _loading
          ? const ShimmerListLoader()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TechnicalIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Previous month',
                        onPressed: _prevMonth,
                      ),
                      Text(
                        monthName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: p.textPrimary,
                        ),
                      ),
                      TechnicalIconButton(
                        icon: Icons.chevron_right_rounded,
                        tooltip: 'Next month',
                        onPressed: _nextMonth,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                        .map((d) => SizedBox(
                              width: 38,
                              child: Text(
                                d,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: p.textMuted,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                TechnicalSectionCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  padding: const EdgeInsets.all(8),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: firstWeekday + daysInMonth,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      childAspectRatio: 1.1,
                    ),
                    itemBuilder: (ctx, i) {
                      if (i < firstWeekday) {
                        return const SizedBox.shrink();
                      }
                      final dayNum = i - firstWeekday + 1;
                      final currentDay = DateTime(
                        _selectedMonth.year,
                        _selectedMonth.month,
                        dayNum,
                      );
                      final isSelected = _selectedDay != null &&
                          _selectedDay!.year == currentDay.year &&
                          _selectedDay!.month == currentDay.month &&
                          _selectedDay!.day == currentDay.day;
                      final isToday =
                          DateUtils.isSameDay(currentDay, DateTime.now());
                      final dayEvents = logsByDay[dayNum] ?? [];

                      return InkWell(
                        onTap: () {
                          AppHaptics.tap(context, HapticStrength.selection);
                          setState(() => _selectedDay = currentDay);
                        },
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? p.primaryFill
                                : (isToday ? p.raised : Colors.transparent),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: isSelected
                                  ? p.primaryFill
                                  : (isToday ? p.hairlineStrong : Colors.transparent),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNum',
                                style: credentialFont(
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                  color: isSelected
                                      ? p.primaryOnFill
                                      : p.textPrimary,
                                  fontSize: 12.5,
                                ),
                              ),
                              if (dayEvents.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? p.primaryOnFill
                                        : p.caution,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Row(
                    children: [
                      Text(
                        _selectedDay != null
                            ? DateFormat('EEEE, MMM d').format(_selectedDay!)
                            : 'Select a day',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                          color: p.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${dayLogs.length} events',
                        style: credentialFont(fontSize: 11.5, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: dayLogs.isEmpty
                      ? const EmptyState(
                          icon: Icons.event_available_rounded,
                          title: 'No scheduled service',
                          subtitle:
                              'No maintenance or service scheduled on this date',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: dayLogs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (ctx, i) {
                            final log = dayLogs[i];
                            final type =
                                log['service_type'] as String? ?? 'Service';
                            final details = log['details'] as String? ?? '';
                            final deviceType =
                                log['device_type'] as String? ?? 'Device';
                            final isPlanned = log['is_planned'] == 1;
                            final cost =
                                (log['cost'] as num? ?? 0.0).toDouble();

                            return TechnicalListTile(
                              leading: IconBox(
                                icon: isPlanned
                                    ? Icons.event_available_outlined
                                    : Icons.build_outlined,
                                size: 36,
                              ),
                              title: '$type · $deviceType',
                              subtitle: [
                                if (details.isNotEmpty) details,
                                isPlanned ? 'Planned' : 'Completed',
                              ].join(' · '),
                              trailing: cost > 0
                                  ? Text(
                                      CurrencyService()
                                          .format(cost, decimalDigits: 0),
                                      style: credentialFont(
                                        fontSize: 12.5,
                                        color: p.textPrimary,
                                      ),
                                    )
                                  : Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: isPlanned
                                            ? p.caution
                                            : p.positive,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
