// lib/screens/wifi_networks/wifi_networks_screen.dart
import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/wifi_network.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'wifi_network_form_screen.dart';

class WifiNetworksScreen extends StatefulWidget {
  final int? initialItemId;
  const WifiNetworksScreen({super.key, this.initialItemId});

  @override
  State<WifiNetworksScreen> createState() => _WifiNetworksScreenState();
}

class _WifiNetworksScreenState extends State<WifiNetworksScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loading = true;
  bool _handledInitial = false;
  String _originFilter = 'All';
  List<WifiNetwork> _allNetworks = [];
  int _routerCount = 0;
  int _mifiCount = 0;
  int _standaloneCount = 0;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedWifiNetworks;
    if (cached != null) {
      _allNetworks = cached;
      _loading = false;
    }
    _searchCtrl.addListener(_onSearchChanged);
    _loadNetworks();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  Future<void> _loadNetworks() async {
    if (_allNetworks.isEmpty) {
      setState(() => _loading = true);
    }
    final routers = await _db.getNetworkDevices();
    final mifis = await _db.getMiFis();
    final standalones = await _db.getWifiNetworks();

    final List<WifiNetwork> combined = [];

    for (final r in routers) {
      if (r.wifiName.isNotEmpty) {
        combined.add(WifiNetwork(
          id: r.id,
          networkName: r.wifiName,
          password: r.wifiPassword,
          phoneNumber: r.phoneNumber,
          locationDevice: r.deviceLocation.isNotEmpty
              ? r.deviceLocation
              : 'Router #${r.deviceNumber} (${r.model})',
          adminUsername: 'admin',
          adminPassword: r.adminPassword,
          notes:
              'Router Hardware (IP: ${r.gateway.isNotEmpty ? r.gateway : '192.168.1.1'})',
          isLinkedDevice: true,
          originType: 'Router',
        ));
      }
    }

    for (final m in mifis) {
      if (m.wifiName.isNotEmpty) {
        combined.add(WifiNetwork(
          id: m.id,
          networkName: m.wifiName,
          password: m.wifiPassword,
          phoneNumber: m.phoneNumber,
          locationDevice: 'MiFi #${m.deviceNumber} (${m.model})',
          adminUsername: 'admin',
          adminPassword: m.adminPassword,
          notes:
              'Provider: ${m.serviceProvider.isNotEmpty ? m.serviceProvider : 'Cellular'} · Quota: ${m.quota.isNotEmpty ? m.quota : 'Unlimited'}',
          isLinkedDevice: true,
          originType: 'MiFi',
        ));
      }
    }

    for (final s in standalones) {
      combined.add(s.copyWith(
        isLinkedDevice: false,
        originType: 'Standalone',
      ));
    }

    combined.sort(
      (a, b) => a.networkName.toLowerCase().compareTo(b.networkName.toLowerCase()),
    );

    if (mounted) {
      setState(() {
        _allNetworks = combined;
        _standaloneCount = combined.where((n) => !n.isLinkedDevice).length;
        _routerCount = combined.where((n) => n.originType == 'Router').length;
        _mifiCount = combined.where((n) => n.originType == 'MiFi').length;
        _loading = false;
      });
      if (!_handledInitial && widget.initialItemId != null) {
        final match = combined
            .where((n) => !n.isLinkedDevice && n.id == widget.initialItemId)
            .firstOrNull;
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

  List<WifiNetwork> get _filtered {
    final q = _searchCtrl.text.toLowerCase().trim();
    return _allNetworks.where((n) {
      if (_originFilter != 'All' && n.originType != _originFilter) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      return n.networkName.toLowerCase().contains(q) ||
          n.locationDevice.toLowerCase().contains(q) ||
          n.phoneNumber.toLowerCase().contains(q) ||
          n.notes.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openForm([WifiNetwork? existing]) async {
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WifiNetworkFormScreen(network: existing),
      ),
    );
    if (res == true && mounted) {
      _loadNetworks();
    }
  }

  Future<void> _deleteStandaloneNetwork(WifiNetwork net) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Wi-Fi Network',
      message:
          'Delete "${net.networkName}"? This action cannot be undone.',
      confirmText: 'Delete',
    );
    if (ok && net.id != null) {
      await _db.deleteWifiNetwork(net.id!);
      if (mounted) {
        _loadNetworks();
        showSnack(context, 'Wi-Fi network removed');
      }
    }
  }

  void _showDetail(WifiNetwork net) {
    showTechnicalInspectorSheet(
      context: context,
      tag: net.originType.toUpperCase(),
      title: net.networkName,
      subtitle: net.locationDevice.isNotEmpty ? net.locationDevice : null,
      rows: [
        TechnicalSpecRow(label: 'SSID', value: net.networkName, monospace: true, copyable: true),
        if (net.password.isNotEmpty)
          TechnicalSecretRow(label: 'Wi-Fi Key', secret: net.password),
        TechnicalSpecRow(label: 'Location / Device', value: net.locationDevice),
        TechnicalSpecRow(label: 'Line / SIM', value: net.phoneNumber, monospace: true, copyable: true),
        if (net.adminUsername.isNotEmpty)
          TechnicalSpecRow(label: 'Admin User', value: net.adminUsername, monospace: true, copyable: true),
        if (net.adminPassword.isNotEmpty)
          TechnicalSecretRow(label: 'Admin Key', secret: net.adminPassword),
        TechnicalSpecRow(label: 'Notes', value: net.notes),
      ],
      actions: [
        if (net.password.isNotEmpty)
          TechnicalInspectorAction(
            label: 'Copy Key',
            icon: Icons.key_rounded,
            isPrimary: net.isLinkedDevice,
            onPressed: () {
              Navigator.pop(context);
              copySensitiveToClipboard(context, net.password, 'Wi-Fi Password');
            },
          ),
        if (!net.isLinkedDevice) ...[
          TechnicalInspectorAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            isPrimary: true,
            onPressed: () {
              Navigator.pop(context);
              _openForm(net);
            },
          ),
          TechnicalInspectorAction(
            label: 'Delete',
            icon: Icons.delete_outline_rounded,
            isDestructive: true,
            onPressed: () {
              Navigator.pop(context);
              _deleteStandaloneNetwork(net);
            },
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final filtered = _filtered;

    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Wi-Fi vault',
        subtitle: '${_allNetworks.length} networks across infrastructure',
      ),
      floatingActionButton: SmoothExitFab(
        child: TechnicalFab(
          onPressed: () => _openForm(),
          tooltip: 'Add Wi-Fi network',
        ),
      ),
      body: Column(
        children: [
          TechnicalSearchBar(
            controller: _searchCtrl,
            hint: 'Search SSID, device, location or notes...',
          ),
          TechnicalFilterBar(
            children: [
              TechnicalFilterPill(
                label: 'All (${_allNetworks.length})',
                selected: _originFilter == 'All',
                onTap: () => setState(() => _originFilter = 'All'),
              ),
              TechnicalFilterPill(
                label: 'Routers ($_routerCount)',
                selected: _originFilter == 'Router',
                onTap: () => setState(() => _originFilter = 'Router'),
              ),
              TechnicalFilterPill(
                label: 'MiFis ($_mifiCount)',
                selected: _originFilter == 'MiFi',
                onTap: () => setState(() => _originFilter = 'MiFi'),
              ),
              TechnicalFilterPill(
                label: 'Custom ($_standaloneCount)',
                selected: _originFilter == 'Standalone',
                onTap: () => setState(() => _originFilter = 'Standalone'),
              ),
            ],
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.wifi_off_rounded,
                        title: _searchCtrl.text.isEmpty
                            ? 'No Wi-Fi networks found'
                            : 'No matching networks',
                        subtitle: _searchCtrl.text.isEmpty
                            ? 'Tap + to register standalone Wi-Fi credentials'
                            : 'No networks match "${_searchCtrl.text}"',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.08,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, i) {
                          final net = filtered[i];
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: net.originType.toUpperCase(),
                              title: net.networkName,
                              spec: net.locationDevice.isNotEmpty
                                  ? net.locationDevice
                                  : net.phoneNumber,
                              footer: net.password.isNotEmpty ? 'WPA key' : 'Open',
                              footerTrailing: net.password.isNotEmpty
                                  ? GestureDetector(
                                      onTap: () => copySensitiveToClipboard(
                                        context,
                                        net.password,
                                        'Wi-Fi Password',
                                      ),
                                      child: Icon(
                                        Icons.copy_rounded,
                                        size: 14,
                                        color: p.textMuted,
                                      ),
                                    )
                                  : null,
                              onTap: () => _showDetail(net),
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
