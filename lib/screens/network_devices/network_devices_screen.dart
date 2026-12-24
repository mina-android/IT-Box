import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/network_device.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import '../maintenance/device_maintenance_screen.dart';
import 'network_device_form_screen.dart';

class NetworkDevicesScreen extends StatefulWidget {
  final int? initialItemId;
  const NetworkDevicesScreen({super.key, this.initialItemId});
  @override
  State<NetworkDevicesScreen> createState() => _NetworkDevicesScreenState();
}

class _NetworkDevicesScreenState extends State<NetworkDevicesScreen>
    with AutomaticKeepAliveClientMixin {
  final _db = DatabaseHelper();
  late final Listenable _tablesListenable;
  final _search = TextEditingController();
  List<NetworkDevice> _all = [];
  List<NetworkDevice> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = <int>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedNetworkDevices;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _tablesListenable = _db.tables(['network_devices']);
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
      final list = await _db.getNetworkDevices();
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
        showSnack(context, 'Failed to load network devices: $e', error: true);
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
            d.phoneNumber.toLowerCase().contains(q) ||
            d.deviceLocation.toLowerCase().contains(q) ||
            d.serviceProvider.toLowerCase().contains(q) ||
            d.wifiName.toLowerCase().contains(q);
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
      message: 'Delete ${_selectedIds.length} network devices?',
      confirmText: 'Delete',
    );
    if (!confirm || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteNetworkDevice(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count devices deleted');
    _selectedIds.clear();
    _load();
  }

  Future<void> _openForm([NetworkDevice? d]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NetworkDeviceFormScreen(device: d)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(NetworkDevice d, {bool confirm = true}) async {
    bool ok;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete Device',
        message: 'Delete "${d.model}" (${d.deviceNumber})?',
      );
    } else {
      ok = true;
    }
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteNetworkDevice(d.id!);
    if (!mounted) {
      return;
    }
    if (confirm) {
      showSnack(context, 'Device deleted');
    }
    _load();
  }

  void _showDetail(NetworkDevice d) {
    showTechnicalInspectorSheet(
      context: context,
      tag: '#${d.deviceNumber}',
      title: d.model,
      subtitle: d.deviceLocation.isNotEmpty
          ? d.deviceLocation
          : (d.serviceProvider.isNotEmpty ? d.serviceProvider : null),
      rows: [
        TechnicalSpecRow(label: 'Device Number', value: d.deviceNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Phone No.', value: d.phoneNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Location', value: d.deviceLocation),
        TechnicalSpecRow(label: 'Provider', value: d.serviceProvider),
        TechnicalSpecRow(label: 'Gateway IP', value: d.gateway, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Wi-Fi SSID', value: d.wifiName, copyable: true),
        if (d.wifiPassword.isNotEmpty)
          TechnicalSecretRow(label: 'Wi-Fi Key', secret: d.wifiPassword),
        if (d.adminPassword.isNotEmpty)
          TechnicalSecretRow(label: 'Admin Key', secret: d.adminPassword),
        TechnicalSpecRow(label: 'Notes', value: d.notes),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Maintenance',
          icon: Icons.build_circle_outlined,
          onPressed: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DeviceMaintenanceScreen(
                  deviceType: 'router',
                  deviceId: d.id!,
                  deviceName: d.model,
                  deviceNumber: d.deviceNumber,
                ),
              ),
            );
          },
        ),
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
    final shellInset = HomeShellScope.of(context);
    final isEmbedded = shellInset > 0;

    return Scaffold(
      appBar: isEmbedded
          ? null
          : const TechnicalAppBar(title: 'Routers', subtitle: 'Network devices'),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search routers, SIMs, Wi-Fi...',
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
                        icon: Icons.router_rounded,
                        title: _search.text.isEmpty
                            ? 'No network devices'
                            : 'No results',
                        subtitle: _search.text.isEmpty
                            ? 'Tap + to add a router or network device'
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
                              spec: d.gateway.isNotEmpty
                                  ? d.gateway
                                  : d.phoneNumber,
                              footer: d.deviceLocation.isNotEmpty
                                  ? d.deviceLocation
                                  : d.serviceProvider,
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
                tooltip: 'Add router',
              ),
            )
          : null,
    );
  }
}
