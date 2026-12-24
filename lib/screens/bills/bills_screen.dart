import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/bill.dart';
import '../../services/currency_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'bill_form_screen.dart';

class BillsScreen extends StatefulWidget {
  final int? initialItemId;
  const BillsScreen({super.key, this.initialItemId});
  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  final _db = DatabaseHelper();
  final _searchCtrl = TextEditingController();
  List<Bill> _all = [];
  List<Bill> _filtered = [];
  String? _catFilter;
  String _query = '';
  bool _loading = true;
  bool _handledInitial = false;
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

  Future<void> _bulkDelete() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Bills',
      message: 'Delete ${_selectedIds.length} bill(s)?',
    );
    if (!ok || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteBill(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count bill(s) deleted');
    setState(() => _selectedIds.clear());
    _load();
  }

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedBills;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _db.addListener(_onDbChanged);
    _load(showLoader: _loading);
  }

  @override
  void dispose() {
    _db.removeListener(_onDbChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onDbChanged() {
    if (mounted) {
      _load(showLoader: false);
    }
  }

  Future<void> _load({bool showLoader = true}) async {
    if (!mounted) {
      return;
    }
    if (showLoader && _all.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      final bills = await _db.getBills();
      if (!mounted) {
        return;
      }
      setState(() {
        _all = bills;
        _applyFilter();
        _loading = false;
      });
      if (!_handledInitial && widget.initialItemId != null) {
        final match =
            bills.where((b) => b.id == widget.initialItemId).firstOrNull;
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
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      showSnack(context, 'Error loading bills: $e', error: true);
    }
  }

  void _applyFilter() {
    final q = _query.trim().toLowerCase();
    _filtered = _all.where((b) {
      if (_catFilter != null && b.category != _catFilter) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      return b.number.toLowerCase().contains(q) ||
          b.category.toLowerCase().contains(q) ||
          b.person.toLowerCase().contains(q) ||
          b.notes.toLowerCase().contains(q);
    }).toList();
  }

  void _setFilter(String? cat) {
    setState(() {
      _catFilter = cat;
      _applyFilter();
    });
  }

  void _showDetail(Bill b) {
    showTechnicalInspectorSheet(
      context: context,
      tag: b.category,
      title: b.number,
      subtitle: CurrencyService().format(b.price),
      rows: [
        TechnicalSpecRow(label: 'Category', value: b.category),
        TechnicalSpecRow(label: 'Account / Number', value: b.number, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Amount', value: CurrencyService().format(b.price), monospace: true),
        TechnicalSpecRow(label: 'Responsible', value: b.person),
        TechnicalSpecRow(label: 'Notes / Provider', value: b.notes),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openForm(b);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(b);
          },
        ),
      ],
    );
  }

  Future<void> _openForm([Bill? b]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BillFormScreen(bill: b)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(Bill b, {bool confirm = true}) async {
    bool ok = false;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete Bill',
        message: 'Delete bill for ${b.number}?',
      );
    } else {
      ok = true;
    }
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteBill(b.id!);
    if (!mounted) {
      return;
    }
    if (confirm) {
      showSnack(context, 'Bill deleted');
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final totalSum = _filtered.fold(0.0, (s, b) => s + b.price);

    const categories = [
      null,
      'MiFis',
      '4G Internet',
      'Landline Internet',
      'Landline Phone',
      'Mobile Phone',
    ];

    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Recurring bills',
        subtitle: _filtered.isEmpty
            ? 'Fixed lines & cellular services'
            : '${_filtered.length} active · ${CurrencyService().format(totalSum)}',
      ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _searchCtrl,
            hint: 'Search number, category, person or notes...',
            onChanged: (v) {
              setState(() {
                _query = v;
                _applyFilter();
              });
            },
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered.where((b) => b.id != null).map((b) => b.id!),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
          ),
          TechnicalFilterBar(
            children: [
              for (final cat in categories)
                TechnicalFilterPill(
                  label: cat ?? 'All bills',
                  selected: _catFilter == cat,
                  onTap: () => _setFilter(cat),
                ),
            ],
          ),
          if (_filtered.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: TechnicalSectionCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Text(
                      '${_filtered.length} bill${_filtered.length > 1 ? 's' : ''}',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                    const Spacer(),
                    Text(
                      CurrencyService().format(totalSum),
                      style: credentialFont(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : _filtered.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_rounded,
                        title: 'No bills logged',
                        subtitle: 'Tap + to register internet or phone bills',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.08,
                        ),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final b = _filtered[i];
                          final isSelected = _selectedIds.contains(b.id);
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: b.category,
                              title: CurrencyService().format(b.price),
                              spec: b.number,
                              footer: b.person.isNotEmpty ? b.person : b.notes,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(b.id!)
                                  : () => _showDetail(b),
                              onLongPress: () => _toggleSelection(b.id!),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : SmoothExitFab(
              child: TechnicalFab(
                onPressed: () => _openForm(),
                tooltip: 'Add bill',
              ),
            ),
    );
  }
}
