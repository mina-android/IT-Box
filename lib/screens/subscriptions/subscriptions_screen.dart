import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/subscription.dart';
import '../../services/currency_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'subscription_form_screen.dart';

class SubscriptionsScreen extends StatefulWidget {
  final int? initialItemId;
  const SubscriptionsScreen({super.key, this.initialItemId});
  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  final _db = DatabaseHelper();
  final _searchCtrl = TextEditingController();
  List<Subscription> _all = [];
  List<Subscription> _filtered = [];
  String? _typeFilter;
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
      title: 'Delete Subscriptions',
      message: 'Delete ${_selectedIds.length} subscription(s)?',
    );
    if (!ok || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteSubscription(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count subscription(s) deleted');
    setState(() => _selectedIds.clear());
    _load();
  }

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedSubscriptions;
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
      final subs = await _db.getSubscriptions();
      if (!mounted) {
        return;
      }
      setState(() {
        _all = subs;
        _applyFilter();
        _loading = false;
      });
      if (!_handledInitial && widget.initialItemId != null) {
        final match =
            subs.where((s) => s.id == widget.initialItemId).firstOrNull;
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
      showSnack(context, 'Error loading subscriptions: $e', error: true);
    }
  }

  void _applyFilter() {
    final q = _query.trim().toLowerCase();
    _filtered = _all.where((s) {
      if (_typeFilter != null && s.type != _typeFilter) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      return s.service.toLowerCase().contains(q) ||
          s.type.toLowerCase().contains(q) ||
          s.renewalDate.toLowerCase().contains(q) ||
          s.notes.toLowerCase().contains(q);
    }).toList();
  }

  void _setFilter(String? type) {
    setState(() {
      _typeFilter = type;
      _applyFilter();
    });
  }

  Future<void> _openForm([Subscription? s]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SubscriptionFormScreen(subscription: s),
      ),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(Subscription s, {bool confirm = true}) async {
    bool ok;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete Subscription',
        message: 'Delete "${s.service}"?',
      );
    } else {
      ok = true;
    }
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteSubscription(s.id!);
    if (!mounted) {
      return;
    }
    if (confirm) {
      showSnack(context, 'Subscription deleted');
    }
    _load();
  }

  void _showDetail(Subscription s) {
    showTechnicalInspectorSheet(
      context: context,
      tag: s.type,
      title: s.service,
      subtitle: '${CurrencyService().format(s.price)} / ${s.type.toLowerCase()}',
      rows: [
        TechnicalSpecRow(label: 'Billing Interval', value: s.type),
        TechnicalSpecRow(
          label: 'Monthly Equivalent',
          value: '≈ ${CurrencyService().format(s.monthlyEquivalent)} / mo',
          monospace: true,
        ),
        TechnicalSpecRow(
          label: 'Renewal Date',
          value: s.renewalDate,
          monospace: true,
          copyable: s.renewalDate.isNotEmpty,
        ),
        TechnicalSpecRow(label: 'Notes / Account', value: s.notes),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openForm(s);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(s);
          },
        ),
      ],
    );
  }

  double get _totalMonthlyEquivalent =>
      _filtered.fold(0.0, (s, sub) => s + sub.monthlyEquivalent);

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    const intervals = [null, 'Monthly', 'Yearly', 'Weekly'];

    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Subscriptions',
        subtitle: _filtered.isEmpty
            ? 'Software licenses & memberships'
            : '${_filtered.length} active · ${CurrencyService().format(_totalMonthlyEquivalent)}/mo',
      ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _searchCtrl,
            hint: 'Search service, cadence, renewal or notes...',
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
                  _filtered.where((s) => s.id != null).map((s) => s.id!),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
          ),
          TechnicalFilterBar(
            children: [
              for (final interval in intervals)
                TechnicalFilterPill(
                  label: interval ?? 'All cadences',
                  selected: _typeFilter == interval,
                  onTap: () => _setFilter(interval),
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
                      'Monthly burn',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                    const Spacer(),
                    Text(
                      '≈ ${CurrencyService().format(_totalMonthlyEquivalent)} / mo',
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
                        icon: Icons.all_inclusive_rounded,
                        title: 'No subscriptions logged',
                        subtitle:
                            'Tap + to add software or service subscriptions',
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
                          final s = _filtered[i];
                          final isSelected = _selectedIds.contains(s.id);
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: s.type,
                              title: s.service,
                              spec: CurrencyService().format(s.price),
                              footer: s.renewalDate.isNotEmpty
                                  ? 'Renews ${s.renewalDate}'
                                  : s.notes,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(s.id!)
                                  : () => _showDetail(s),
                              onLongPress: () => _toggleSelection(s.id!),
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
                tooltip: 'Add subscription',
              ),
            ),
    );
  }
}
