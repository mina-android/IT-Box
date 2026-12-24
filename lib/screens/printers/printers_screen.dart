import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/printer.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import '../maintenance/device_maintenance_screen.dart';
import 'printer_form_screen.dart';

class PrintersScreen extends StatefulWidget {
  final int? initialItemId;
  const PrintersScreen({super.key, this.initialItemId});
  @override
  State<PrintersScreen> createState() => _PrintersScreenState();
}

class _PrintersScreenState extends State<PrintersScreen>
    with AutomaticKeepAliveClientMixin {
  final _db = DatabaseHelper();
  late final Listenable _tablesListenable;
  final _search = TextEditingController();
  List<Printer> _all = [];
  List<Printer> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = <int>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedPrinters;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _tablesListenable = _db.tables(['printers']);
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
      final list = await _db.getPrinters();
      if (!mounted) {
        return;
      }
      setState(() {
        _all = list;
        _applyFilter();
      });
      if (!_handledInitial && widget.initialItemId != null) {
        final match =
            list.where((p) => p.id == widget.initialItemId).firstOrNull;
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
        showSnack(context, 'Failed to load printers: $e', error: true);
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
      _filtered = _all.where((p) {
        return p.model.toLowerCase().contains(q) ||
            p.printerNumber.toLowerCase().contains(q) ||
            p.location.toLowerCase().contains(q);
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
      message: 'Delete ${_selectedIds.length} printers?',
      confirmText: 'Delete',
    );
    if (!confirm || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deletePrinter(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count printers deleted');
    _selectedIds.clear();
    _load();
  }

  Future<void> _duplicate() async {
    if (_selectedIds.length != 1) {
      return;
    }
    final original = _all.firstWhere((p) => p.id == _selectedIds.first);
    final clone = Printer(
      printerNumber: '${original.printerNumber}-copy',
      model: original.model,
      condition: original.condition,
      location: original.location,
    );
    await _db.insertPrinter(clone);
    if (!mounted) {
      return;
    }
    showSnack(context, 'Duplicated: ${clone.printerNumber}');
    _selectedIds.clear();
    _load();
  }

  Future<void> _openForm([Printer? p]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PrinterFormScreen(printer: p)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(Printer p, {bool confirm = true}) async {
    bool ok;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete Printer?',
        message: 'Delete "${p.model}" (${p.printerNumber})?',
      );
    } else {
      ok = true;
    }
    if (!ok || !mounted) {
      return;
    }
    await _db.deletePrinter(p.id!);
    if (!mounted) {
      return;
    }
    if (confirm) {
      showSnack(context, 'Printer deleted');
    }
    _load();
  }

  Color _conditionDot(TechnicalPalette pal, String condition) {
    return switch (condition.toLowerCase()) {
      'good' => pal.positive,
      'fair' => pal.caution,
      _ => pal.negative,
    };
  }

  void _showDetail(Printer pr) {
    final pal = TechnicalPalette.of(context);
    showTechnicalInspectorSheet(
      context: context,
      tag: '#${pr.printerNumber}',
      title: pr.model,
      subtitle: pr.location.isNotEmpty ? pr.location : null,
      statusDotColor: _conditionDot(pal, pr.condition),
      statusLabel: pr.condition,
      rows: [
        TechnicalSpecRow(label: 'Printer Tag', value: pr.printerNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Model', value: pr.model),
        TechnicalSpecRow(label: 'Condition', value: pr.condition),
        TechnicalSpecRow(label: 'Location / Floor', value: pr.location),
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
                  deviceType: 'printer',
                  deviceId: pr.id!,
                  deviceName: pr.model,
                  deviceNumber: pr.printerNumber,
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
            _openForm(pr);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(pr);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final pal = TechnicalPalette.of(context);
    final shellInset = HomeShellScope.of(context);
    final isEmbedded = shellInset > 0;

    return Scaffold(
      appBar: isEmbedded
          ? null
          : const TechnicalAppBar(title: 'Printers', subtitle: 'Print fleet'),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search printers, locations...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered.where((p) => p.id != null).map((p) => p.id!),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
            trailingActions: [
              if (_selectedIds.length == 1)
                IconButton(
                  icon: Icon(Icons.copy_rounded, size: 18, color: pal.textSecondary),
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
                        icon: Icons.print_rounded,
                        title: _search.text.isEmpty
                            ? 'No printers yet'
                            : 'No results',
                        subtitle: _search.text.isEmpty
                            ? 'Tap + to register a printer'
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
                          final pr = _filtered[i];
                          final isSelected = _selectedIds.contains(pr.id);
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: '#${pr.printerNumber}',
                              title: pr.model,
                              spec: pr.condition,
                              footer: pr.location.isNotEmpty ? pr.location : 'Unassigned',
                              statusDotColor: _conditionDot(pal, pr.condition),
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(pr.id!)
                                  : () => _showDetail(pr),
                              onLongPress: () => _toggleSelection(pr.id!),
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
                tooltip: 'Add printer',
              ),
            )
          : null,
    );
  }
}
