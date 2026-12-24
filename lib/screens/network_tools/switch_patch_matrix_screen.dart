// lib/screens/network_tools/switch_patch_matrix_screen.dart
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/database_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'switch_patch_chassis_form_screen.dart';
import 'switch_patch_port_form_screen.dart';

class PatchPanelChassis {
  final int id;
  String name;
  String type; // 'Switch' or 'Patch Panel'
  int totalPorts; // 8, 12, 16, 24, 48
  String location;

  PatchPanelChassis({
    required this.id,
    required this.name,
    this.type = 'Switch',
    this.totalPorts = 24,
    this.location = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'totalPorts': totalPorts,
        'location': location,
      };

  factory PatchPanelChassis.fromJson(Map<String, dynamic> json) =>
      PatchPanelChassis(
        id: json['id'] as int,
        name: json['name'] as String,
        type: json['type'] as String? ?? 'Switch',
        totalPorts: json['totalPorts'] as int? ?? 24,
        location: json['location'] as String? ?? '',
      );
}

class SwitchPatchMatrixScreen extends StatefulWidget {
  const SwitchPatchMatrixScreen({super.key});

  @override
  State<SwitchPatchMatrixScreen> createState() =>
      _SwitchPatchMatrixScreenState();
}

class _SwitchPatchMatrixScreenState extends State<SwitchPatchMatrixScreen> {
  static final Map<String, List<PatchPanelChassis>> _chassisCache = {};
  static final Map<String, List<Map<String, dynamic>>> _portsCache = {};

  final DatabaseHelper _db = DatabaseHelper();
  String get _prefKey => DatabaseHelper.scopedSwitchChassisKey();

  List<PatchPanelChassis> _chassisList = [];
  PatchPanelChassis? _selectedChassis;
  List<Map<String, dynamic>> _ports = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final cachedChassis = _chassisCache[_prefKey];
    if (cachedChassis != null) {
      _chassisList = cachedChassis;
      _selectedChassis = cachedChassis.isNotEmpty ? cachedChassis.first : null;
      if (_selectedChassis != null) {
        _ports = _portsCache['${_prefKey}_${_selectedChassis!.id}'] ?? [];
      }
      _loading = false;
    }
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    if (_chassisList.isEmpty && _chassisCache[_prefKey] == null) {
      setState(() => _loading = true);
    }
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_prefKey);

    if (rawJson != null) {
      try {
        final List decoded = jsonDecode(rawJson);
        _chassisList =
            decoded.map((e) => PatchPanelChassis.fromJson(e)).toList();
      } catch (_) {
        _chassisList = [];
      }
    } else {
      _chassisList = [
        PatchPanelChassis(
          id: 1,
          name: 'Core Distribution Switch',
          type: 'Switch',
          totalPorts: 24,
          location: 'Server Room Rack 1',
        ),
        PatchPanelChassis(
          id: 2,
          name: 'MDF Patch Panel A',
          type: 'Patch Panel',
          totalPorts: 24,
          location: 'Main Distribution Frame',
        ),
      ];
      await _saveChassisList();
    }

    if (_chassisList.isNotEmpty) {
      _selectedChassis ??= _chassisList.first;
      if (!_chassisList.any((c) => c.id == _selectedChassis?.id)) {
        _selectedChassis = _chassisList.first;
      }
      if (_selectedChassis != null) {
        _ports = await _db.getSwitchPatchPorts(_selectedChassis!.id);
        _portsCache['${_prefKey}_${_selectedChassis!.id}'] = _ports;
      }
    } else {
      _selectedChassis = null;
      _ports = [];
    }
    _chassisCache[_prefKey] = _chassisList;

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveChassisList() async {
    _chassisCache[_prefKey] = _chassisList;
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_chassisList.map((e) => e.toJson()).toList());
    await prefs.setString(_prefKey, encoded);
  }

  Future<void> _selectChassis(PatchPanelChassis chassis) async {
    setState(() {
      _selectedChassis = chassis;
    });
    final p = await _db.getSwitchPatchPorts(chassis.id);
    if (mounted) {
      setState(() => _ports = p);
    }
  }

  Future<void> _showAddOrEditChassisDialog([PatchPanelChassis? toEdit]) async {
    final result = await Navigator.push<PatchPanelChassis>(
      context,
      MaterialPageRoute(
        builder: (_) => SwitchPatchChassisFormScreen(chassis: toEdit),
      ),
    );
    if (result != null && mounted) {
      if (toEdit == null) {
        _chassisList.add(result);
        _selectedChassis = result;
      } else {
        final existingPorts = await _db.getSwitchPatchPorts(result.id);
        for (final p in existingPorts) {
          final pNum = p['port_number'] as int? ?? 0;
          if (pNum > result.totalPorts) {
            final portId = p['id'] as int?;
            if (portId != null) {
              await _db.deleteSwitchPatchPort(portId);
            }
          }
        }
      }
      await _saveChassisList();
      if (_selectedChassis != null) {
        _ports = await _db.getSwitchPatchPorts(_selectedChassis!.id);
      }
      setState(() {});
    }
  }

  Future<void> _deleteChassis(PatchPanelChassis chassis) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Unit',
      message: 'Delete "${chassis.name}" and all associated port mappings?',
      confirmText: 'Delete',
    );
    if (!ok || !mounted) {
      return;
    }

    await _db.deleteSwitchPatchPortsForSwitch(chassis.id);
    _chassisList.removeWhere((c) => c.id == chassis.id);
    await _saveChassisList();

    if (!mounted) {
      return;
    }

    if (_chassisList.isNotEmpty) {
      _selectedChassis = _chassisList.first;
      _ports = await _db.getSwitchPatchPorts(_selectedChassis!.id);
    } else {
      _selectedChassis = null;
      _ports = [];
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _showChassisInspector(PatchPanelChassis chassis) {
    showTechnicalInspectorSheet(
      context: context,
      tag: '${chassis.totalPorts}-PORT',
      title: chassis.name,
      subtitle: chassis.location.isNotEmpty ? chassis.location : chassis.type,
      rows: [
        TechnicalSpecRow(label: 'Type', value: chassis.type),
        TechnicalSpecRow(label: 'Total Ports', value: '${chassis.totalPorts}', monospace: true),
        TechnicalSpecRow(label: 'Location', value: chassis.location),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Edit Unit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _showAddOrEditChassisDialog(chassis);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete Unit',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _deleteChassis(chassis);
          },
        ),
      ],
    );
  }

  Future<void> _configurePort(int portNum) async {
    if (_selectedChassis == null) {
      return;
    }
    final existing = _ports.firstWhere(
      (p) => p['port_number'] == portNum,
      orElse: () => {},
    );
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SwitchPatchPortFormScreen(
          switchDeviceId: _selectedChassis!.id,
          switchName: _selectedChassis!.name,
          portNumber: portNum,
          existing: existing.isNotEmpty ? existing : null,
        ),
      ),
    );
    if (saved == true && mounted) {
      _ports = await _db.getSwitchPatchPorts(_selectedChassis!.id);
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    if (_loading) {
      return const Scaffold(
        appBar: TechnicalAppBar(
          title: 'Patch matrix',
          subtitle: 'Loading chassis & port mappings...',
        ),
        body: ShimmerListLoader(),
      );
    }

    final activePortsCount =
        _ports.where((pt) => pt['status'] == 'Active').length;
    final downPortsCount = _ports.where((pt) => pt['status'] == 'Down').length;
    final disabledPortsCount =
        _ports.where((pt) => pt['status'] == 'Disabled').length;
    final totalPorts = _selectedChassis?.totalPorts ?? 24;
    final availablePorts = (totalPorts - _ports.length).clamp(0, totalPorts);
    final percentUtilized =
        totalPorts > 0 ? ((activePortsCount / totalPorts) * 100).round() : 0;

    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Patch matrix',
        subtitle: _selectedChassis != null
            ? '${_selectedChassis!.name} · ${_selectedChassis!.totalPorts} ports'
            : 'Port mapping & patch bay',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chassis & patch bays',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: p.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _chassisList.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final c = _chassisList[i];
                  final isSel = c.id == _selectedChassis?.id;
                  final isSwitch = c.type == 'Switch';

                  return InkWell(
                    onTap: () => _selectChassis(c),
                    onLongPress: () => _showChassisInspector(c),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: kTechnicalFast,
                      curve: kTechnicalCurve,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSel ? p.primaryFill : p.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSel ? p.primaryFill : p.hairline,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSwitch
                                ? Icons.hub_outlined
                                : Icons.settings_input_component_outlined,
                            color: isSel ? p.primaryOnFill : p.textSecondary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                c.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13,
                                  color: isSel ? p.primaryOnFill : p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${c.type} · ${c.totalPorts}p',
                                style: credentialFont(
                                  fontSize: 11,
                                  color: isSel
                                      ? p.primaryOnFill.withValues(alpha: 0.72)
                                      : p.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            if (_selectedChassis != null) ...[
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF111315),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.hairlineStrong, width: 1),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedChassis!.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (_selectedChassis!.location.isNotEmpty)
                                Text(
                                  _selectedChassis!.location,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    fontSize: 11.5,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                          ),
                          child: Text(
                            '${_selectedChassis!.totalPorts}P ${_selectedChassis!.type.toUpperCase()}',
                            style: credentialFont(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Divider(
                      color: Colors.white.withValues(alpha: 0.12),
                      height: 22,
                    ),
                    Builder(
                      builder: (context) {
                        final expand = _selectedChassis!.totalPorts < 24;
                        final portRows = Column(
                          crossAxisAlignment: expand
                              ? CrossAxisAlignment.stretch
                              : CrossAxisAlignment.start,
                          children: [
                            _buildPortRow(
                              p,
                              1,
                              (_selectedChassis!.totalPorts / 2).ceil(),
                              expand: expand,
                            ),
                            const SizedBox(height: 10),
                            _buildPortRow(
                              p,
                              (_selectedChassis!.totalPorts / 2).ceil() + 1,
                              _selectedChassis!.totalPorts,
                              expand: expand,
                            ),
                          ],
                        );

                        if (expand) {
                          return portRows;
                        }
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: IntrinsicWidth(child: portRows),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              TechnicalSectionCard(
                title: 'Port utilization',
                trailing: Text(
                  '$percentUtilized%',
                  style: credentialFont(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
                children: [
                  TechnicalCapacityBar(
                    value: activePortsCount,
                    total: totalPorts,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _statBadge(p, 'Active', activePortsCount, p.positive),
                      _statBadge(p, 'Down', downPortsCount, p.caution),
                      _statBadge(p, 'Disabled', disabledPortsCount, p.negative),
                      _statBadge(p, 'Open', availablePorts, p.textMuted),
                    ],
                  ),
                ],
              ),

              TechnicalSectionCard(
                title: 'LED legend',
                children: [
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: [
                      _legendItem(p, p.positive, 'Active'),
                      _legendItem(p, p.caution, 'Down / Idle'),
                      _legendItem(p, p.negative, 'Disabled'),
                      _legendItem(p, p.barMuted, 'Unconfigured'),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      floatingActionButton: SmoothExitFab(
        child: TechnicalFab(
          onPressed: () => _showAddOrEditChassisDialog(),
          tooltip: 'Add switch or patch panel',
        ),
      ),
    );
  }

  Widget _statBadge(TechnicalPalette p, String label, int count, Color dot) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              '$count',
              style: credentialFont(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: p.textMuted)),
      ],
    );
  }

  Widget _buildPortRow(
    TechnicalPalette p,
    int start,
    int end, {
    bool expand = false,
  }) {
    if (start > end) {
      return const SizedBox.shrink();
    }
    final items = List.generate(end - start + 1, (index) {
      final portNum = start + index;
      final conf = _ports.firstWhere(
        (pt) => pt['port_number'] == portNum,
        orElse: () => {},
      );

      Color ledColor = const Color(0xFF475569);
      if (conf.isNotEmpty) {
        if (conf['status'] == 'Active') {
          ledColor = p.positive;
        } else if (conf['status'] == 'Down') {
          ledColor = p.caution;
        } else if (conf['status'] == 'Disabled') {
          ledColor = p.negative;
        }
      }

      final portWidget = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.5),
        child: InkWell(
          onTap: () => _configurePort(portNum),
          borderRadius: BorderRadius.circular(7),
          child: Container(
            width: expand ? null : 32,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1D21),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: conf.isNotEmpty
                    ? ledColor.withValues(alpha: 0.55)
                    : Colors.white.withValues(alpha: 0.08),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: ledColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(height: 5),
                Icon(
                  Icons.settings_ethernet_rounded,
                  size: 13,
                  color: Colors.white.withValues(alpha: 0.45),
                ),
                const SizedBox(height: 3),
                Text(
                  '$portNum',
                  style: credentialFont(
                    fontSize: 9.5,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      return expand ? Expanded(child: portWidget) : portWidget;
    });

    return Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: items,
    );
  }

  Widget _legendItem(TechnicalPalette p, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
      ],
    );
  }
}
