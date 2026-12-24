// lib/screens/audit_trail/activity_feed_screen.dart
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../database/database_helper.dart';
import '../../services/audit_export_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class ActivityFeedScreen extends StatefulWidget {
  const ActivityFeedScreen({super.key});

  @override
  State<ActivityFeedScreen> createState() => _ActivityFeedScreenState();
}

class _ActivityFeedScreenState extends State<ActivityFeedScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  final TextEditingController _searchCtrl = TextEditingController();
  late final Listenable _tablesListenable;
  Timer? _debounce;

  List<Map<String, dynamic>> _activities = [];
  List<Map<String, dynamic>> _filtered = [];
  DateTimeRange? _dateRange;
  bool _loading = true;
  final Set<int> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _bulkDeleteSelected() async {
    final count = _selectedIds.length;
    if (count == 0) {
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Audit Events',
      message: 'Permanently delete $count selected audit event${count == 1 ? '' : 's'}?',
      confirmText: 'Delete',
    );
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteAuditActivities(_selectedIds.toList());
    if (!mounted) {
      return;
    }
    setState(() => _selectedIds.clear());
    showSnack(context, '$count audit event${count == 1 ? '' : 's'} deleted');
    _load();
  }

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedAuditActivities;
    if (cached != null) {
      _activities = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _tablesListenable = _db.tables(['audit_activities']);
    _tablesListenable.addListener(_onChanged);
    _load();
  }

  @override
  void dispose() {
    _tablesListenable.removeListener(_onChanged);
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await _db.getAuditActivities(limit: 300);
    if (!mounted) {
      return;
    }
    _activities = data;
    _loading = false;
    _applyFilters();
  }

  void _applyFilters() {
    final q = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      _filtered = _activities.where((a) {
        if (_dateRange != null) {
          final tsStr = a['timestamp']?.toString() ?? '';
          final dt = DateTime.tryParse(tsStr);
          if (dt == null) {
            return false;
          }
          final day = DateTime(dt.year, dt.month, dt.day);
          final start = DateTime(
            _dateRange!.start.year,
            _dateRange!.start.month,
            _dateRange!.start.day,
          );
          final end = DateTime(
            _dateRange!.end.year,
            _dateRange!.end.month,
            _dateRange!.end.day,
          );
          if (day.isBefore(start) || day.isAfter(end)) {
            return false;
          }
        }
        if (q.isEmpty) {
          return true;
        }
        final action = (a['action_type'] ?? '').toString().toLowerCase();
        final entity = (a['entity_type'] ?? '').toString().toLowerCase();
        final desc = (a['description'] ?? '').toString().toLowerCase();
        return action.contains(q) || entity.contains(q) || desc.contains(q);
      }).toList();
    });
  }

  Future<void> _pickDateRange() async {
    final picked = await showTechnicalDateRangePickerSheet(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialRange: _dateRange,
    );
    if (picked != null && mounted) {
      _dateRange = picked;
      _applyFilters();
    }
  }

  Future<void> _exportCsv() async {
    try {
      await AuditExportService().exportAuditCsv();
    } catch (e) {
      if (!mounted) {
        return;
      }
      showSnack(context, 'Failed to export CSV: $e', error: true);
    }
  }

  Future<void> _exportPdf() async {
    try {
      await AuditExportService().exportAuditPdf();
    } catch (e) {
      if (!mounted) {
        return;
      }
      showSnack(context, 'Failed to export PDF: $e', error: true);
    }
  }

  Future<void> _clearAuditTrail() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Clear Audit Trail',
      message:
          'Permanently clear all audit activity records? This action cannot be undone.',
      confirmText: 'Clear All',
    );
    if (!ok || !mounted) {
      return;
    }
    await _db.clearAuditActivities();
    if (mounted) {
      _load();
      showSnack(context, 'Audit trail cleared');
    }
  }

  Color _dotForAction(TechnicalPalette p, String action) {
    if (action == 'CREATE' || action == 'ONBOARD') {
      return p.positive;
    }
    if (action == 'DELETE' || action == 'OFFBOARD') {
      return p.negative;
    }
    return p.caution;
  }

  String _shortDate(String ts) {
    final dt = DateTime.tryParse(ts);
    if (dt == null) {
      return ts.length >= 5 ? ts.substring(0, 5) : ts;
    }
    return DateFormat('MM/dd').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Audit trail',
        subtitle: '${_filtered.length} recorded events',
        actions: [
          TechnicalIconButton(
            icon: Icons.date_range_rounded,
            tooltip: 'Filter date range',
            iconColor: _dateRange != null ? p.textPrimary : null,
            onPressed: _pickDateRange,
          ),
          if (_activities.isNotEmpty) ...[
            TechnicalIconButton(
              icon: Icons.table_chart_outlined,
              tooltip: 'Export CSV',
              onPressed: _exportCsv,
            ),
            TechnicalIconButton(
              icon: Icons.picture_as_pdf_outlined,
              tooltip: 'Export PDF',
              onPressed: _exportPdf,
            ),
            TechnicalIconButton(
              icon: Icons.delete_sweep_outlined,
              tooltip: 'Clear audit trail',
              iconColor: p.negative,
              onPressed: _clearAuditTrail,
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _searchCtrl,
            hint: 'Search action, entity, or description...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDeleteSelected,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered
                      .map((a) => a['id'])
                      .whereType<int>(),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 250), () {
                if (mounted) {
                  _applyFilters();
                }
              });
            },
          ),
          if (_dateRange != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
              child: Row(
                children: [
                  TechnicalFilterPill(
                    label:
                        '${DateFormat('yyyy-MM-dd').format(_dateRange!.start)} → ${DateFormat('yyyy-MM-dd').format(_dateRange!.end)}',
                    selected: true,
                    icon: Icons.date_range_rounded,
                    onDeleted: () {
                      _dateRange = null;
                      _applyFilters();
                    },
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : _filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.history_rounded,
                        title: 'No audit events',
                        subtitle:
                            _searchCtrl.text.isNotEmpty || _dateRange != null
                                ? 'No audit activities match your filters'
                                : 'No operational activities logged yet',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                        itemCount: _filtered.length,
                        itemBuilder: (ctx, i) {
                          final a = _filtered[i];
                          final id = a['id'] as int?;
                          final action = a['action_type'] as String? ?? 'ACTION';
                          final entity = a['entity_type'] as String? ?? 'SYSTEM';
                          final desc = a['description'] as String? ?? '';
                          final rawTs = a['timestamp'] as String? ?? '';
                          final ts = rawTs.replaceAll('T', ' ').split('.').first;
                          final isSelected = id != null && _selectedIds.contains(id);

                          return SlideInAndFade(
                            index: i,
                            child: TechnicalTimelineItem(
                              dateLabel: _shortDate(rawTs),
                              title: desc.isNotEmpty ? desc : '$action · $entity',
                              subtitle: '$action · $entity · $ts',
                              dotColor: _dotForAction(p, action),
                              showConnector: i < _filtered.length - 1,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: (_isSelectionMode && id != null)
                                  ? () => _toggleSelection(id)
                                  : null,
                              onLongPress: id != null ? () => _toggleSelection(id) : null,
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
