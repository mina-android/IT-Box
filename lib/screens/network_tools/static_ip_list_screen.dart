// lib/screens/network_tools/static_ip_list_screen.dart
import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../widgets/common_widgets.dart';
import 'static_ip_form_screen.dart';

class StaticIpListScreen extends StatefulWidget {
  final int? initialItemId;
  const StaticIpListScreen({super.key, this.initialItemId});

  @override
  State<StaticIpListScreen> createState() => _StaticIpListScreenState();
}

class _StaticIpListScreenState extends State<StaticIpListScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedStaticIps;
    if (cached != null) {
      _items = cached;
      _loading = false;
    }
    _searchCtrl.addListener(_onSearchChanged);
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  Future<void> _load() async {
    if (_items.isEmpty) {
      setState(() => _loading = true);
    }
    final data = await _db.getStaticIps();
    if (mounted) {
      setState(() {
        _items = data;
        _loading = false;
      });
      if (!_handledInitial && widget.initialItemId != null) {
        final match =
            data.where((it) => it['id'] == widget.initialItemId).firstOrNull;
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
    final count = _selectedIds.length;
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Static IPs',
      message: 'Remove $count IP assignment(s) from IPAM registry?',
      confirmText: 'Delete',
    );
    if (!ok || !mounted) {
      return;
    }
    for (final id in _selectedIds) {
      await _db.deleteStaticIp(id);
    }
    if (!mounted) {
      return;
    }
    setState(() => _selectedIds.clear());
    showSnack(context, '$count static IP(s) removed');
    _load();
  }

  Future<void> _openForm([Map<String, dynamic>? item]) async {
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => StaticIpFormScreen(item: item)),
    );
    if (res == true && mounted) {
      _load();
    }
  }

  void _showDetail(Map<String, dynamic> item) {
    final ip = (item['ip_address'] ?? '').toString();
    final dev = (item['assigned_device'] ?? '').toString();
    final type = (item['device_type'] ?? 'Device').toString();
    final notes = (item['notes'] ?? '').toString();

    showTechnicalInspectorSheet(
      context: context,
      tag: type,
      title: ip,
      subtitle: dev.isNotEmpty ? dev : null,
      rows: [
        TechnicalSpecRow(label: 'IP Address', value: ip, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Device Type', value: type),
        TechnicalSpecRow(label: 'Assigned Device', value: dev, copyable: dev.isNotEmpty),
        TechnicalSpecRow(label: 'Notes', value: notes),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openForm(item);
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
              title: 'Delete Static IP',
              message: 'Remove $ip from IPAM registry?',
              confirmText: 'Delete',
            );
            if (!ok || !mounted) {
              return;
            }
            await _db.deleteStaticIp(item['id'] as int);
            if (mounted) {
              showSnack(context, 'Static IP removed');
              _load();
            }
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.toLowerCase().trim();

    final filtered = _items.where((i) {
      if (q.isEmpty) {
        return true;
      }
      final ip = (i['ip_address'] ?? '').toString().toLowerCase();
      final dev = (i['assigned_device'] ?? '').toString().toLowerCase();
      final type = (i['device_type'] ?? '').toString().toLowerCase();
      return ip.contains(q) || dev.contains(q) || type.contains(q);
    }).toList();

    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Static IPs',
        subtitle: '${_items.length} registered IP assignments',
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : SmoothExitFab(
              child: TechnicalFab(
                onPressed: () => _openForm(),
                tooltip: 'Add static IP',
              ),
            ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _searchCtrl,
            hint: 'Search IP, device or type...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  filtered.where((i) => i['id'] is int).map((i) => i['id'] as int),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.lan_outlined,
                        title: _items.isEmpty
                            ? 'No static IPs logged'
                            : 'No matching static IPs',
                        subtitle: _items.isEmpty
                            ? 'Tap + to register a static IP assignment'
                            : 'Try searching for a different IP or device',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.12,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, i) {
                          final item = filtered[i];
                          final id = item['id'] as int?;
                          final isSelected =
                              id != null && _selectedIds.contains(id);
                          final ip = (item['ip_address'] ?? '').toString();
                          final dev = (item['assigned_device'] ?? '').toString();
                          final type = (item['device_type'] ?? 'Device').toString();
                          final notes = (item['notes'] ?? '').toString();

                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: type,
                              title: ip,
                              spec: dev,
                              footer: notes.isNotEmpty ? notes : type,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () {
                                      if (id != null) {
                                        _toggleSelection(id);
                                      }
                                    }
                                  : () => _showDetail(item),
                              onLongPress: () {
                                if (id != null) {
                                  _toggleSelection(id);
                                }
                              },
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
