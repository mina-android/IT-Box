import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/mifi.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import 'mifi_form_screen.dart';

class MiFisScreen extends StatefulWidget {
  final int? initialItemId;
  const MiFisScreen({super.key, this.initialItemId});
  @override
  State<MiFisScreen> createState() => _MiFisScreenState();
}

class _MiFisScreenState extends State<MiFisScreen>
    with AutomaticKeepAliveClientMixin {
  final _db = DatabaseHelper();
  StreamSubscription<List<MiFi>>? _sub;
  final _search = TextEditingController();
  List<MiFi> _all = [];
  List<MiFi> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = <int>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedMiFis;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _sub = _db.watchMiFis().listen((list) {
      if (mounted) {
        setState(() {
          _all = list;
          _applyFilter();
          _loading = false;
        });
        if (!_handledInitial && widget.initialItemId != null) {
          final match =
              list.where((m) => m.id == widget.initialItemId).firstOrNull;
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
      final list = await _db.getMiFis();
      if (!mounted) {
        return;
      }
      setState(() {
        _all = list;
        _applyFilter();
      });
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Failed to load MiFis: $e', error: true);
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
      _filtered = _all.where((m) {
        return m.model.toLowerCase().contains(q) ||
            m.deviceNumber.toLowerCase().contains(q) ||
            m.phoneNumber.toLowerCase().contains(q) ||
            m.wifiName.toLowerCase().contains(q) ||
            m.serviceProvider.toLowerCase().contains(q) ||
            m.tag.toLowerCase().contains(q);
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
      message: 'Delete ${_selectedIds.length} MiFis?',
      confirmText: 'Delete',
    );
    if (!confirm || !mounted) {
      return;
    }
    int deleted = 0;
    int skippedBorrowed = 0;
    for (final id in _selectedIds) {
      if (await _db.isDeviceBorrowed('mifi', id)) {
        skippedBorrowed++;
        continue;
      }
      try {
        await _db.deleteMiFi(id);
        deleted++;
      } catch (_) {}
    }
    if (!mounted) {
      return;
    }
    if (skippedBorrowed > 0) {
      showSnack(
        context,
        '$deleted MiFis deleted. $skippedBorrowed skipped because actively borrowed.',
        error: skippedBorrowed > 0 && deleted == 0,
      );
    } else {
      showSnack(context, '$deleted MiFis deleted');
    }
    _selectedIds.clear();
    _load();
  }

  Future<void> _duplicate() async {
    if (_selectedIds.length != 1) {
      return;
    }
    final original = _all.firstWhere((m) => m.id == _selectedIds.first);
    final clone = MiFi(
      deviceNumber: '${original.deviceNumber}-copy',
      model: original.model,
      phoneNumber: original.phoneNumber,
      wifiName: original.wifiName,
      wifiPassword: original.wifiPassword,
      quota: original.quota,
      serviceProvider: original.serviceProvider,
      gateway: original.gateway,
      adminPassword: original.adminPassword,
      tag: original.tag,
      excludeFromBorrowing: original.excludeFromBorrowing,
    );
    await _db.insertMiFi(clone);
    if (!mounted) {
      return;
    }
    showSnack(context, 'Duplicated: ${clone.deviceNumber}');
    _selectedIds.clear();
    _load();
  }

  Future<void> _openForm([MiFi? m]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => MiFiFormScreen(mifi: m)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(MiFi m, {bool confirm = true}) async {
    final isBorrowed = await _db.isDeviceBorrowed('mifi', m.id!);
    if (!mounted) {
      return;
    }
    if (isBorrowed) {
      showSnack(
        context,
        'Cannot delete "${m.model}" while actively borrowed. Return it first.',
        error: true,
      );
      return;
    }
    bool ok;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete MiFi?',
        message: 'Delete "${m.model}" (${m.deviceNumber})?',
      );
    } else {
      ok = true;
    }
    if (!ok || !mounted) {
      return;
    }
    try {
      await _db.deleteMiFi(m.id!);
      if (!mounted) {
        return;
      }
      if (confirm) {
        showSnack(context, 'MiFi deleted');
      }
      _load();
    } catch (err) {
      if (!mounted) {
        return;
      }
      showSnack(context, 'Error deleting MiFi: $err', error: true);
    }
  }

  void _showDetail(MiFi m) {
    final p = TechnicalPalette.of(context);
    final borrowed = m.status == 'Borrowed';
    showTechnicalInspectorSheet(
      context: context,
      tag: '#${m.deviceNumber}',
      title: m.model,
      subtitle: m.tag.isNotEmpty ? m.tag : m.serviceProvider,
      statusDotColor: borrowed ? p.caution : p.positive,
      statusLabel: m.status,
      rows: [
        TechnicalSpecRow(label: 'Device Number', value: m.deviceNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Phone No.', value: m.phoneNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Provider', value: m.serviceProvider),
        TechnicalSpecRow(label: 'Data Quota', value: m.quota, monospace: true),
        TechnicalSpecRow(label: 'Gateway IP', value: m.gateway, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Wi-Fi SSID', value: m.wifiName, copyable: true),
        if (m.wifiPassword.isNotEmpty)
          TechnicalSecretRow(label: 'Wi-Fi Key', secret: m.wifiPassword),
        if (m.adminPassword.isNotEmpty)
          TechnicalSecretRow(label: 'Admin Key', secret: m.adminPassword),
        TechnicalSpecRow(label: 'Tag', value: m.tag),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openForm(m);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(m);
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
          : const TechnicalAppBar(title: 'MiFis', subtitle: 'Portable hotspots'),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search MiFi, quota, SIM...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered.where((m) => m.id != null).map((m) => m.id!),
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
                        icon: Icons.wifi_tethering_rounded,
                        title: _search.text.isEmpty
                            ? 'No MiFis yet'
                            : 'No results',
                        subtitle: _search.text.isEmpty
                            ? 'Tap + to add a portable MiFi'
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
                          final m = _filtered[i];
                          final isSelected = _selectedIds.contains(m.id);
                          final borrowed = m.status == 'Borrowed';
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: '#${m.deviceNumber}',
                              title: m.model,
                              spec: m.quota.isNotEmpty
                                  ? m.quota
                                  : m.phoneNumber,
                              footer: m.tag.isNotEmpty
                                  ? m.tag
                                  : (m.wifiName.isNotEmpty
                                      ? m.wifiName
                                      : m.status),
                              statusDotColor: borrowed ? p.caution : p.positive,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(m.id!)
                                  : () => _showDetail(m),
                              onLongPress: () => _toggleSelection(m.id!),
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
                tooltip: 'Add MiFi',
              ),
            )
          : null,
    );
  }
}
