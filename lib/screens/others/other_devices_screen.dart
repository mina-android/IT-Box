// lib/screens/others/other_devices_screen.dart
import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/other_device.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import 'other_device_form_screen.dart';

class OtherDevicesScreen extends StatefulWidget {
  final int? initialItemId;
  const OtherDevicesScreen({super.key, this.initialItemId});
  @override
  State<OtherDevicesScreen> createState() => _OtherDevicesScreenState();
}

class _OtherDevicesScreenState extends State<OtherDevicesScreen>
    with AutomaticKeepAliveClientMixin {
  final _db = DatabaseHelper();
  late final Listenable _tablesListenable;
  final _search = TextEditingController();
  List<OtherDevice> _all = [];
  List<OtherDevice> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = <int>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedOtherDevices;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _tablesListenable = _db.tables(['other_devices']);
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
      final list = await _db.getOtherDevices();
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
        showSnack(context, 'Failed to load devices: $e', error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _applyFilter() {
    final q = _search.text.toLowerCase().trim();
    setState(() {
      _filtered = _all.where((d) {
        return d.deviceType.toLowerCase().contains(q) ||
            d.deviceName.toLowerCase().contains(q) ||
            d.model.toLowerCase().contains(q) ||
            d.notes.toLowerCase().contains(q);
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
      message: 'Delete ${_selectedIds.length} devices from Others inventory?',
      confirmText: 'Delete',
    );
    if (!confirm || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteOtherDevice(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count devices removed');
    _selectedIds.clear();
    _load();
  }

  Future<void> _openForm([OtherDevice? existing]) async {
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => OtherDeviceFormScreen(device: existing)),
    );
    if (res == true && mounted) {
      _load();
    }
  }

  void _showDetail(OtherDevice d) {
    showTechnicalInspectorSheet(
      context: context,
      tag: d.deviceType,
      title: d.deviceName,
      subtitle: d.model.isNotEmpty ? d.model : null,
      rows: [
        TechnicalSpecRow(label: 'Device Type', value: d.deviceType),
        TechnicalSpecRow(label: 'Device Name', value: d.deviceName, copyable: true),
        TechnicalSpecRow(label: 'Model', value: d.model, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Notes / Specs', value: d.notes, copyable: true),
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
          onPressed: () async {
            Navigator.pop(context);
            final ok = await showConfirmDialog(
              context,
              title: 'Delete Hardware?',
              message:
                  'Are you sure you want to remove "${d.deviceName}" from inventory?',
              confirmText: 'Delete',
            );
            if (ok && d.id != null) {
              await _db.deleteOtherDevice(d.id!);
              if (mounted) {
                _load();
                showSnack(context, 'Device deleted');
              }
            }
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final shellInset = HomeShellScope.of(context);
    final isEmbedded = shellInset > 0;

    return Scaffold(
      appBar: isEmbedded
          ? null
          : const TechnicalAppBar(title: 'Other devices', subtitle: 'Miscellaneous assets'),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search type, name, model or notes...',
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
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : _filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.devices_other_rounded,
                        title: _search.text.isEmpty
                            ? 'No other devices yet'
                            : 'No results',
                        subtitle: _search.text.isEmpty
                            ? 'Tap + to add miscellaneous hardware'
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
                        itemBuilder: (ctx, i) {
                          final d = _filtered[i];
                          final isSel = _selectedIds.contains(d.id);
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: d.deviceType,
                              title: d.deviceName,
                              spec: d.model.isNotEmpty ? d.model : null,
                              footer: d.notes.isNotEmpty ? d.notes : d.deviceType,
                              selected: isSel,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(d.id!)
                                  : () => _showDetail(d),
                              onLongPress: () {
                                if (d.id != null) {
                                  _toggleSelection(d.id!);
                                }
                              },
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
                tooltip: 'Add device',
              ),
            )
          : null,
    );
  }
}
