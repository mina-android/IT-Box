import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/access_point.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import 'access_point_form_screen.dart';

class AccessPointsScreen extends StatefulWidget {
  final int? initialItemId;
  const AccessPointsScreen({super.key, this.initialItemId});
  @override
  State<AccessPointsScreen> createState() => _AccessPointsScreenState();
}

class _AccessPointsScreenState extends State<AccessPointsScreen>
    with AutomaticKeepAliveClientMixin {
  final _db = DatabaseHelper();
  late final Listenable _tablesListenable;
  final _search = TextEditingController();
  List<AccessPoint> _all = [];
  List<AccessPoint> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = <int>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedAccessPoints;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _tablesListenable = _db.tables(['access_points']);
    _tablesListenable.addListener(_onDbChanged);
    _load(showLoader: _loading);
    _search.addListener(_applyFilter);
  }

  void _onDbChanged() {
    if (mounted) {
      _load(showLoader: false);
    }
  }

  @override
  void dispose() {
    _tablesListenable.removeListener(_onDbChanged);
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool showLoader = false}) async {
    if (showLoader || _all.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      final list = await _db.getAccessPoints();
      if (!mounted) {
        return;
      }
      setState(() {
        _all = list;
        _applyFilter();
      });
      if (!_handledInitial && widget.initialItemId != null) {
        final match =
            list.where((d) => d.id == widget.initialItemId).firstOrNull;
        if (match != null) {
          _handledInitial = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _showDetail(match);
            }
          });
        }
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Failed to load access points: $e', error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _applyFilter() {
    final q = _search.text.toLowerCase();
    setState(() {
      _filtered = _all.where((d) {
        return d.model.toLowerCase().contains(q) ||
            d.deviceNumber.toLowerCase().contains(q) ||
            d.portNumber.toLowerCase().contains(q) ||
            d.location.toLowerCase().contains(q);
      }).toList();
    });
  }

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _bulkDelete() async {
    final confirm = await showConfirmDialog(
      context,
      title: 'Delete Selected?',
      message: 'Delete ${_selectedIds.length} access points?',
      confirmText: 'Delete',
    );
    if (!confirm || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteAccessPoint(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count APs deleted');
    _selectedIds.clear();
    _load();
  }

  Future<void> _duplicate() async {
    if (_selectedIds.length != 1) {
      return;
    }
    final original = _all.firstWhere((d) => d.id == _selectedIds.first);
    final clone = AccessPoint(
      deviceNumber: '${original.deviceNumber}-copy',
      model: original.model,
      portNumber: original.portNumber,
      location: original.location,
    );
    await _db.insertAccessPoint(clone);
    if (!mounted) {
      return;
    }
    showSnack(context, 'Duplicated: ${clone.deviceNumber}');
    _selectedIds.clear();
    _load();
  }

  Future<void> _openForm([AccessPoint? ap]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AccessPointFormScreen(ap: ap)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(AccessPoint d, {bool confirm = true}) async {
    bool ok;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete AP?',
        message: 'Delete "${d.model}" (${d.deviceNumber})?',
      );
    } else {
      ok = true;
    }
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteAccessPoint(d.id!);
    if (!mounted) {
      return;
    }
    if (confirm) {
      showSnack(context, 'Access Point deleted');
    }
    _load();
  }

  void _showDetail(AccessPoint d) {
    showTechnicalInspectorSheet(
      context: context,
      tag: '#${d.deviceNumber}',
      title: d.model,
      subtitle: d.location.isNotEmpty ? d.location : null,
      rows: [
        TechnicalSpecRow(label: 'Device Tag', value: d.deviceNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Model', value: d.model),
        TechnicalSpecRow(label: 'Switch Port', value: d.portNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Physical Location', value: d.location),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openForm(d);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(d);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = TechnicalPalette.of(context);
    final shellInset = HomeShellScope.of(context);
    final isEmbedded = shellInset > 0;

    return Scaffold(
      appBar: isEmbedded
          ? null
          : const TechnicalAppBar(title: 'Access points', subtitle: 'Wireless infrastructure'),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search APs, ports, rooms...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered.where((d) => d.id != null).map((d) => d.id!),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
            trailingActions: [
              if (_selectedIds.length == 1)
                IconButton(
                  icon: Icon(Icons.copy_rounded, size: 18, color: p.textSecondary),
                  visualDensity: VisualDensity.compact,
                  onPressed: _duplicate,
                  tooltip: 'Duplicate',
                ),
            ],
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : _filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.cell_tower_rounded,
                        title: _search.text.isEmpty
                            ? 'No access points'
                            : 'No results',
                        subtitle: _search.text.isEmpty
                            ? 'Tap + to add an access point'
                            : 'Try a different search',
                      )
                    : GridView.builder(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          6,
                          16,
                          isEmbedded ? shellInset : 92,
                        ),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.08,
                        ),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final d = _filtered[i];
                          final isSelected = _selectedIds.contains(d.id);
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: '#${d.deviceNumber}',
                              title: d.model,
                              spec: d.portNumber.isNotEmpty
                                  ? 'Port ${d.portNumber}'
                                  : null,
                              footer: d.location.isNotEmpty ? d.location : 'Unassigned',
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(d.id!)
                                  : () => _showDetail(d),
                              onLongPress: () => _toggleSelection(d.id!),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: (!isEmbedded && !_isSelectionMode)
          ? SmoothExitFab(
              child: TechnicalFab(
                onPressed: () => _openForm(),
                tooltip: 'Add access point',
              ),
            )
          : null,
    );
  }
}
