import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/electronic.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import 'electronic_form_screen.dart';

class ElectronicsScreen extends StatefulWidget {
  final int? initialItemId;
  const ElectronicsScreen({super.key, this.initialItemId});
  @override
  State<ElectronicsScreen> createState() => _ElectronicsScreenState();
}

class _ElectronicsScreenState extends State<ElectronicsScreen>
    with AutomaticKeepAliveClientMixin {
  final _db = DatabaseHelper();
  StreamSubscription<List<Electronic>>? _sub;
  final _search = TextEditingController();
  List<Electronic> _all = [];
  List<Electronic> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = <int>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedElectronics;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _sub = _db.watchElectronics().listen((list) {
      if (mounted) {
        setState(() {
          _all = list;
          _applyFilter();
          _loading = false;
        });
        if (!_handledInitial && widget.initialItemId != null) {
          final match =
              list.where((e) => e.id == widget.initialItemId).firstOrNull;
          if (match != null) {
            _handledInitial = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _showDetail(match);
              }
            });
          }
        }
      }
    });
    _search.addListener(_applyFilter);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool showLoader = false}) async {
    if (showLoader || _all.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      final list = await _db.getElectronics();
      if (!mounted) {
        return;
      }
      setState(() {
        _all = list;
        _applyFilter();
      });
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Failed to load electronics: $e', error: true);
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
      _filtered = _all.where((e) {
        return e.deviceName.toLowerCase().contains(q) ||
            e.deviceNumber.toLowerCase().contains(q) ||
            e.details.toLowerCase().contains(q);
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
      message: 'Delete ${_selectedIds.length} electronics?',
      confirmText: 'Delete',
    );
    if (!confirm || !mounted) {
      return;
    }
    int deleted = 0;
    int skippedBorrowed = 0;
    for (final id in _selectedIds) {
      if (await _db.isDeviceBorrowed('electronic', id)) {
        skippedBorrowed++;
        continue;
      }
      try {
        await _db.deleteElectronic(id);
        deleted++;
      } catch (_) {}
    }
    if (!mounted) {
      return;
    }
    if (skippedBorrowed > 0) {
      showSnack(
        context,
        '$deleted devices deleted. $skippedBorrowed skipped because actively borrowed.',
        error: skippedBorrowed > 0 && deleted == 0,
      );
    } else {
      showSnack(context, '$deleted devices deleted');
    }
    _selectedIds.clear();
    _load();
  }

  Future<void> _openForm([Electronic? e]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ElectronicFormScreen(electronic: e)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(Electronic e, {bool confirm = true}) async {
    final isBorrowed = await _db.isDeviceBorrowed('electronic', e.id!);
    if (!mounted) {
      return;
    }
    if (isBorrowed) {
      showSnack(
        context,
        'Cannot delete "${e.deviceName}" while actively borrowed. Return it first.',
        error: true,
      );
      return;
    }
    bool ok = true;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete Device',
        message: 'Delete "${e.deviceName}"?',
      );
    }
    if (!ok || !mounted) {
      return;
    }
    try {
      await _db.deleteElectronic(e.id!);
      if (!mounted) {
        return;
      }
      if (confirm) {
        showSnack(context, 'Device deleted');
      }
      _load();
    } catch (err) {
      if (!mounted) {
        return;
      }
      showSnack(context, 'Error deleting device: $err', error: true);
    }
  }

  void _showDetail(Electronic e) {
    final p = TechnicalPalette.of(context);
    final borrowed = e.status == 'Borrowed';
    showTechnicalInspectorSheet(
      context: context,
      tag: '#${e.deviceNumber}',
      title: e.deviceName,
      statusDotColor: borrowed ? p.caution : p.positive,
      statusLabel: e.status,
      rows: [
        TechnicalSpecRow(label: 'Device Tag', value: e.deviceNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Device Name', value: e.deviceName),
        TechnicalSpecRow(label: 'Specifications', value: e.details),
        TechnicalSpecRow(
          label: 'Borrowable',
          value: e.excludeFromBorrowing ? 'No (Office Only)' : 'Yes',
        ),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openForm(e);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(e);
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
          : const TechnicalAppBar(title: 'Electronics', subtitle: 'Peripherals & gear'),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search gadgets, screens, peripherals...',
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
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : _filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.devices_other_rounded,
                        title: _search.text.isEmpty
                            ? 'No electronics yet'
                            : 'No results',
                        subtitle: _search.text.isEmpty
                            ? 'Tap + to register electronics'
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
                          final e = _filtered[i];
                          final isSelected = _selectedIds.contains(e.id);
                          final borrowed = e.status == 'Borrowed';
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: '#${e.deviceNumber}',
                              title: e.deviceName,
                              spec: e.details.isNotEmpty ? e.details : null,
                              footer: e.status,
                              statusDotColor: borrowed ? p.caution : p.positive,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(e.id!)
                                  : () => _showDetail(e),
                              onLongPress: () => _toggleSelection(e.id!),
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
                tooltip: 'Add electronic',
              ),
            )
          : null,
    );
  }
}
