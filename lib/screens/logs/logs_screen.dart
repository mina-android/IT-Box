import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../database/database_helper.dart';
import '../../models/log_entry.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import 'log_form_screen.dart';

class LogsScreen extends StatefulWidget {
  final bool embedded;
  final int? initialItemId;
  final int? focusRequestToken;
  const LogsScreen({
    super.key,
    this.embedded = false,
    this.initialItemId,
    this.focusRequestToken,
  });

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  Timer? _debounce;
  final _db = DatabaseHelper();
  final _searchCtrl = TextEditingController();

  List<LogEntry> _all = [];
  List<LogEntry> _filtered = [];
  List<int> _availableYears = [];

  int? _selectedYear;
  int? _selectedMonth;
  String _searchMode = 'problem';
  String? _stateFilter;

  bool _loading = true;
  bool _handledInitial = false;
  int? _lastHandledToken;
  String _sortField = 'date';
  bool _sortAsc = false;
  final Set<int> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;
  StreamSubscription<List<LogEntry>>? _logsSubscription;

  static const _monthNames = [
    '',
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedLogEntries;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _searchCtrl.addListener(() {
      if (_debounce?.isActive ?? false) {
        _debounce!.cancel();
      }
      _debounce = Timer(const Duration(milliseconds: 250), _applyFilter);
    });
    _load(showLoader: _loading);
  }

  @override
  void dispose() {
    _logsSubscription?.cancel();
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool showLoader = true}) async {
    if (showLoader && _all.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      _availableYears = await _db.getLogYears();
      final now = DateTime.now().year;
      _selectedYear ??= _availableYears.isNotEmpty
          ? (_availableYears.contains(now) ? now : _availableYears.first)
          : now;

      await _fetchEntries();
      await _tryOpenInitialItem();
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void didUpdateWidget(LogsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialItemId != null &&
        widget.focusRequestToken != _lastHandledToken) {
      _handledInitial = false;
      _tryOpenInitialItem();
    }
  }

  Future<void> _tryOpenInitialItem() async {
    final targetId = widget.initialItemId;
    if (targetId == null || _handledInitial) {
      return;
    }
    var match = _all.where((e) => e.id == targetId).firstOrNull;
    if (match == null) {
      final allEntries = await _db.getLogEntries();
      match = allEntries.where((e) => e.id == targetId).firstOrNull;
      if (match != null) {
        final parsedYear = DateTime.tryParse(match.date)?.year;
        if (parsedYear != null && parsedYear != _selectedYear) {
          _selectedYear = parsedYear;
          _selectedMonth = null;
          await _fetchEntries();
        }
      }
    }
    if (match != null && mounted) {
      _handledInitial = true;
      _lastHandledToken = widget.focusRequestToken;
      final target = match;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showTicketDetails(target);
        }
      });
    }
  }

  Future<void> _fetchEntries() async {
    _logsSubscription?.cancel();
    _logsSubscription = _db
        .watchLogEntries(year: _selectedYear, month: _selectedMonth)
        .listen((entries) {
      if (mounted) {
        setState(() {
          _all = entries;
          _applyFilter();
        });
      }
    });
    if (_selectedYear == null) {
      _all = await _db.getLogEntries();
    } else if (_selectedMonth != null) {
      _all = await _db.getLogEntriesByMonth(_selectedYear!, _selectedMonth!);
    } else {
      _all = await _db.getLogEntriesByYear(_selectedYear!);
    }
    _applyFilter();
  }

  void _applyFilter() {
    final q = _searchCtrl.text.trim().toLowerCase();
    List<LogEntry> result = List.of(_all);

    if (q.isNotEmpty) {
      if (_searchMode == 'employee') {
        result = result
            .where((e) => e.employeeName.toLowerCase().contains(q))
            .toList();
      } else {
        result =
            result.where((e) => e.problem.toLowerCase().contains(q)).toList();
      }
    }

    if (_stateFilter == 'Open') {
      result = result.where((e) => e.state.toLowerCase() == 'open').toList();
    } else if (_stateFilter == 'Closed') {
      result = result
          .where((e) =>
              e.state.toLowerCase() == 'closed' ||
              e.state.toLowerCase() == 'resolved')
          .toList();
    } else if (_stateFilter == 'High') {
      result = result
          .where((e) => e.state.toLowerCase() == 'open' && e.priority == 'High')
          .toList();
    }

    result.sort((a, b) {
      int cmp;
      switch (_sortField) {
        case 'priority':
          const order = {'High': 0, 'Medium': 1, 'Low': 2};
          cmp = (order[a.priority] ?? 1).compareTo(order[b.priority] ?? 1);
          break;
        case 'state':
          cmp = a.state.compareTo(b.state);
          break;
        default:
          cmp = a.date.compareTo(b.date);
      }
      return _sortAsc ? cmp : -cmp;
    });

    if (mounted) {
      setState(() => _filtered = result);
    }
  }

  void _showFilterAndSortSheet() {
    final allYears = {..._availableYears, DateTime.now().year}.toList()
      ..sort((a, b) => b.compareTo(a));

    showTechnicalBottomSheet(
      context: context,
      title: 'Filter & Sort Tickets',
      subtitle: 'Organize IT support logs',
      child: StatefulBuilder(
        builder: (ctx, setS) {
          final p = TechnicalPalette.of(ctx);
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Time period',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: p.textSecondary,
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        setState(() {
                          _selectedYear = DateTime.now().year;
                          _selectedMonth = null;
                          _sortField = 'date';
                          _sortAsc = false;
                        });
                        setS(() {});
                        await _fetchEntries();
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TechnicalFilterPill(
                      label: 'All years',
                      selected: _selectedYear == null,
                      onTap: () async {
                        setState(() {
                          _selectedYear = null;
                          _selectedMonth = null;
                        });
                        setS(() {});
                        await _fetchEntries();
                      },
                    ),
                    ...allYears.map(
                      (y) => TechnicalFilterPill(
                        label: '$y',
                        selected: _selectedYear == y,
                        onTap: () async {
                          setState(() {
                            _selectedYear = y;
                            _selectedMonth = null;
                          });
                          setS(() {});
                          await _fetchEntries();
                        },
                      ),
                    ),
                  ],
                ),
                if (_selectedYear != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      TechnicalFilterPill(
                        label: 'All months',
                        selected: _selectedMonth == null,
                        onTap: () async {
                          setState(() => _selectedMonth = null);
                          setS(() {});
                          await _fetchEntries();
                        },
                      ),
                      for (int m = 1; m <= 12; m++)
                        TechnicalFilterPill(
                          label: _monthNames[m].substring(0, 3),
                          selected: _selectedMonth == m,
                          onTap: () async {
                            setState(() => _selectedMonth = m);
                            setS(() {});
                            await _fetchEntries();
                          },
                        ),
                    ],
                  ),
                ],
                Divider(height: 24, color: p.hairline),
                Text(
                  'Sort ordering',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final pair in const [
                  ('date', 'Date Added'),
                  ('priority', 'Ticket Priority'),
                  ('state', 'Current Status'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: TechnicalListTile(
                      title: pair.$2,
                      selected: _sortField == pair.$1,
                      trailing: _sortField == pair.$1
                          ? IconButton(
                              icon: Icon(
                                _sortAsc
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 18,
                                color: p.textPrimary,
                              ),
                              onPressed: () {
                                setState(() => _sortAsc = !_sortAsc);
                                setS(() {});
                                _applyFilter();
                              },
                            )
                          : null,
                      onTap: () {
                        setState(() => _sortField = pair.$1);
                        setS(() {});
                        _applyFilter();
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openForm([LogEntry? entry]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => LogFormScreen(entry: entry)),
    );
    if (ok == true && mounted) {
      _availableYears = await _db.getLogYears();
      await _fetchEntries();
    }
  }

  Future<void> _delete(LogEntry e) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Ticket',
      message: 'Are you sure you want to delete this IT log entry?',
    );
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteLogEntry(e.id!);
    if (!mounted) {
      return;
    }
    showSnack(context, 'Ticket deleted');
    _load();
  }

  Future<void> _bulkDelete() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Tickets',
      message: 'Delete ${_selectedIds.length} ticket log(s)?',
    );
    if (!ok || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteLogEntry(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count ticket(s) deleted');
    setState(() => _selectedIds.clear());
    _load();
  }

  String _fmtDate(String d) {
    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(d));
    } catch (_) {
      return d;
    }
  }

  Map<String, List<LogEntry>> _grouped() {
    final map = <String, List<LogEntry>>{};
    for (final e in _filtered) {
      try {
        final d = DateTime.parse(e.date);
        final key = DateFormat('MMMM yyyy').format(d);
        map.putIfAbsent(key, () => []).add(e);
      } catch (_) {
        map.putIfAbsent('Other', () => []).add(e);
      }
    }
    return map;
  }

  Color _dotForEntry(TechnicalPalette p, LogEntry e) {
    if (e.state.toLowerCase() == 'closed' || e.state.toLowerCase() == 'resolved') {
      return p.positive;
    }
    if (e.priority == 'High') {
      return p.negative;
    }
    return p.caution;
  }

  void _showTicketDetails(LogEntry entry) {
    final p = TechnicalPalette.of(context);
    showTechnicalInspectorSheet(
      context: context,
      tag: '#${entry.id ?? 0}',
      title: entry.problem,
      subtitle: _fmtDate(entry.date),
      statusDotColor: _dotForEntry(p, entry),
      statusLabel: '${entry.state} · ${entry.priority}',
      rows: [
        TechnicalSpecRow(label: 'Status', value: entry.state),
        TechnicalSpecRow(label: 'Priority', value: entry.priority),
        TechnicalSpecRow(label: 'Date', value: _fmtDate(entry.date), monospace: true),
        TechnicalSpecRow(
          label: 'Reported By',
          value: entry.employeeName.isNotEmpty ? entry.employeeName : 'Unassigned',
        ),
        TechnicalSpecRow(label: 'Resolution', value: entry.solution),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openForm(entry);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(entry);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final shellInset = HomeShellScope.of(context);
    final isEmbedded = widget.embedded || shellInset > 0;

    final openTickets =
        _all.where((e) => e.state.toLowerCase() == 'open').toList();
    final closedTickets =
        _all.where((e) => e.state.toLowerCase() == 'closed' || e.state.toLowerCase() == 'resolved').toList();
    final highPriorityOpen =
        openTickets.where((e) => e.priority == 'High').length;
    final hasActiveFilterOrSort = _selectedMonth != null ||
        _selectedYear != DateTime.now().year ||
        _sortField != 'date' ||
        _sortAsc;

    final content = Column(
      children: [
        TechnicalSearchSelectionBar(
          controller: _searchCtrl,
          hint: _searchMode == 'problem'
              ? 'Search problem description...'
              : 'Search requester employee...',
          selectionActive: _isSelectionMode,
          selectedCount: _selectedIds.length,
          totalCount: _filtered.length,
          onClearSelection: () => setState(() => _selectedIds.clear()),
          onDeleteSelected: _bulkDelete,
          onSelectAll: () {
            setState(() {
              _selectedIds.addAll(
                _filtered.where((e) => e.id != null).map((e) => e.id!),
              );
            });
          },
          onDeselectAll: () => setState(() => _selectedIds.clear()),
          searchTrailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TechnicalActionButton(
                icon: _searchMode == 'problem'
                    ? Icons.report_problem_outlined
                    : Icons.person_outline_rounded,
                tooltip: _searchMode == 'problem'
                    ? 'Switch to user search'
                    : 'Switch to issue search',
                isActive: _searchMode == 'employee',
                onTap: () {
                  setState(() {
                    _searchMode =
                        _searchMode == 'problem' ? 'employee' : 'problem';
                  });
                  _applyFilter();
                },
              ),
              const SizedBox(width: 6),
              TechnicalActionButton(
                icon: Icons.tune_rounded,
                tooltip: 'Filter & Sort Tickets',
                isActive: hasActiveFilterOrSort,
                onTap: _showFilterAndSortSheet,
              ),
            ],
          ),
        ),
        if (_all.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
            child: TechnicalSectionCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Resolution rate',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                      Text(
                        '${((_all.isEmpty ? 0 : closedTickets.length / _all.length) * 100).round()}% · ${closedTickets.length}/${_all.length}',
                        style: credentialFont(
                          fontSize: 11.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TechnicalCapacityBar(
                    value: closedTickets.length,
                    total: _all.length,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      TechnicalFilterPill(
                        label: 'Open (${openTickets.length})',
                        selected: _stateFilter == 'Open',
                        onTap: () => setState(() {
                          _stateFilter = _stateFilter == 'Open' ? null : 'Open';
                          _applyFilter();
                        }),
                      ),
                      TechnicalFilterPill(
                        label: 'High ($highPriorityOpen)',
                        selected: _stateFilter == 'High',
                        onTap: () => setState(() {
                          _stateFilter = _stateFilter == 'High' ? null : 'High';
                          _applyFilter();
                        }),
                      ),
                      TechnicalFilterPill(
                        label: 'Resolved (${closedTickets.length})',
                        selected: _stateFilter == 'Closed',
                        onTap: () => setState(() {
                          _stateFilter =
                              _stateFilter == 'Closed' ? null : 'Closed';
                          _applyFilter();
                        }),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: _filtered.isEmpty
              ? const EmptyState(
                  icon: Icons.confirmation_number_outlined,
                  title: 'No IT tickets found',
                  subtitle: 'Tap + to report or log an IT support ticket',
                )
              : _buildGroupedGrid(isEmbedded ? shellInset : 92),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: isEmbedded ? Colors.transparent : null,
      appBar: isEmbedded
          ? null
          : TechnicalAppBar(
              title: 'Tickets',
              subtitle: '${_filtered.length} logged tickets',
            ),
      body: _loading ? const ShimmerListLoader() : content,
      floatingActionButton: (!isEmbedded && !_isSelectionMode)
          ? SmoothExitFab(
              child: TechnicalFab(
                onPressed: () => _openForm(),
                tooltip: 'Add ticket',
              ),
            )
          : null,
    );
  }

  Widget _buildGroupedGrid(double bottomPadding) {
    final p = TechnicalPalette.of(context);
    final grouped = _grouped();
    final monthKeys = grouped.keys.toList();

    return CustomScrollView(
      slivers: [
        for (final monthKey in monthKeys) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      monthKey,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                  Text(
                    '${grouped[monthKey]!.length}',
                    style: credentialFont(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.04,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  final e = grouped[monthKey]![i];
                  final isSelected = _selectedIds.contains(e.id);
                  return SlideInAndFade(
                    index: i,
                    child: TechnicalGridCard(
                      tag: '#${e.id ?? 0} · ${e.priority}',
                      title: e.problem,
                      spec: _fmtDate(e.date),
                      footer: e.employeeName.isNotEmpty
                          ? e.employeeName
                          : e.state,
                      statusDotColor: _dotForEntry(p, e),
                      selected: isSelected,
                      selectionMode: _isSelectionMode,
                      onTap: _isSelectionMode
                          ? () => _toggleSelection(e.id!)
                          : () => _showTicketDetails(e),
                      onLongPress: () => _toggleSelection(e.id!),
                    ),
                  );
                },
                childCount: grouped[monthKey]!.length,
              ),
            ),
          ),
        ],
        SliverPadding(padding: EdgeInsets.only(bottom: bottomPadding)),
      ],
    );
  }
}
