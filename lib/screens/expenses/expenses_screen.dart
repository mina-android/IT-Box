import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../database/database_helper.dart';
import '../../models/expense.dart';
import '../../services/currency_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../documents_vault/document_viewer_screen.dart';
import 'expense_form_screen.dart';

class ExpensesScreen extends StatefulWidget {
  final int? initialItemId;
  const ExpensesScreen({super.key, this.initialItemId});
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _db = DatabaseHelper();
  List<Expense> _expenses = [];
  List<int> _availableYears = [];
  int? _selectedYear;
  bool _initializedYear = false;
  bool _loading = true;
  bool _handledInitial = false;
  String _sortField = 'date';
  bool _sortAsc = false;
  final Set<int> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  double _monthlyTotal = 0;
  double _yearlyTotal = 0;
  List<double> _monthlyTrend = List.filled(12, 0.0);
  Map<String, List<Expense>> _grouped = {};
  List<String> _monthKeys = [];
  final TextEditingController _searchCtrl = TextEditingController();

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
      title: 'Delete Expenses',
      message: 'Delete ${_selectedIds.length} expense(s)?',
    );
    if (!ok || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteExpense(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count expense(s) deleted');
    setState(() => _selectedIds.clear());
    _load();
  }

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedExpenses;
    if (cached != null) {
      _expenses = cached;
      _loading = false;
    }
    _db.addListener(_onDbChanged);
    _searchCtrl.addListener(_onSearchChanged);
    _load(showLoader: _loading);
  }

  @override
  void dispose() {
    _db.removeListener(_onDbChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(_compute);
  }

  void _onDbChanged() {
    if (mounted) {
      _load(showLoader: false);
    }
  }

  Future<void> _load({bool showLoader = true}) async {
    if (showLoader && _expenses.isEmpty) {
      setState(() => _loading = true);
    }
    _availableYears = await _db.getExpenseYears();
    final now = DateTime.now().year;
    if (!_initializedYear) {
      _initializedYear = true;
      if (_availableYears.isNotEmpty) {
        _selectedYear =
            _availableYears.contains(now) ? now : _availableYears.first;
      } else {
        _selectedYear = now;
      }
    }
    _expenses = _selectedYear != null
        ? await _db.getExpensesByYear(_selectedYear!)
        : await _db.getExpenses();

    if (!_handledInitial && widget.initialItemId != null) {
      var match =
          _expenses.where((e) => e.id == widget.initialItemId).firstOrNull;
      if (match == null) {
        final all = await _db.getExpenses();
        match = all.where((e) => e.id == widget.initialItemId).firstOrNull;
        if (match != null) {
          final parsedYear = DateTime.tryParse(match.date)?.year;
          if (parsedYear != null) {
            _selectedYear = parsedYear;
            _expenses = await _db.getExpensesByYear(parsedYear);
          } else {
            _selectedYear = null;
            _expenses = all;
          }
        }
      }
      if (match != null) {
        _handledInitial = true;
        final target = match;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showDetail(target);
          }
        });
      }
    }

    _compute();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadYear(int? year) async {
    setState(() {
      _selectedYear = year;
      _loading = true;
    });
    _expenses = year != null
        ? await _db.getExpensesByYear(year)
        : await _db.getExpenses();
    _compute();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  void _compute() {
    final now = DateTime.now();
    final curMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final selectedYearStr = '${_selectedYear ?? now.year}';
    _monthlyTotal = 0;
    _yearlyTotal = 0;
    _grouped = {};
    _monthlyTrend = List.filled(12, 0.0);

    final q = _searchCtrl.text.toLowerCase().trim();
    for (final e in _expenses) {
      if (e.date.startsWith(curMonth)) {
        _monthlyTotal += e.price;
      }
      if (_selectedYear == null || e.date.startsWith(selectedYearStr)) {
        _yearlyTotal += e.price;
      }
      try {
        final d = DateTime.parse(e.date);
        if (d.year == (_selectedYear ?? now.year)) {
          _monthlyTrend[d.month - 1] += e.price;
        }

        final matchesQuery = q.isEmpty ||
            e.item.toLowerCase().contains(q) ||
            e.details.toLowerCase().contains(q) ||
            e.price.toString().contains(q);

        if (matchesQuery) {
          final key = DateFormat('MMMM yyyy').format(d);
          _grouped.putIfAbsent(key, () => []).add(e);
        }
      } catch (_) {}
    }
    _monthKeys = _grouped.keys.toList();

    for (final key in _monthKeys) {
      _grouped[key]!.sort((a, b) {
        int cmp;
        switch (_sortField) {
          case 'price':
            cmp = a.price.compareTo(b.price);
            break;
          case 'item':
            cmp = a.item.compareTo(b.item);
            break;
          default:
            cmp = a.date.compareTo(b.date);
        }
        return _sortAsc ? cmp : -cmp;
      });
    }
  }

  void _showFilterAndSortSheet() {
    final allYears = {..._availableYears, DateTime.now().year}.toList()
      ..sort((a, b) => b.compareTo(a));

    showTechnicalBottomSheet(
      context: context,
      title: 'Filter & Sort Expenses',
      subtitle: 'Organize spending & departmental budget',
      child: StatefulBuilder(
        builder: (ctx, setS) {
          final p = TechnicalPalette.of(ctx);
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Time period',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: p.textSecondary,
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        setState(() {
                          _sortField = 'date';
                          _sortAsc = false;
                        });
                        await _loadYear(DateTime.now().year);
                        setS(() {});
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TechnicalFilterPill(
                      label: 'All years',
                      selected: _selectedYear == null,
                      onTap: () async {
                        await _loadYear(null);
                        setS(() {});
                      },
                    ),
                    ...allYears.map(
                      (y) => TechnicalFilterPill(
                        label: '$y',
                        selected: _selectedYear == y,
                        onTap: () async {
                          await _loadYear(y);
                          setS(() {});
                        },
                      ),
                    ),
                  ],
                ),
                Divider(height: 24, color: p.hairline),
                Text(
                  'Sort ordering',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final pair in const [
                  ('date', 'Transaction Date'),
                  ('price', 'Amount / Cost'),
                  ('item', 'Item Name'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: TechnicalListTile(
                      title: pair.$2,
                      selected: _sortField == pair.$1,
                      trailing: _sortField == pair.$1
                          ? IconButton(
                              icon: Icon(
                                _sortAsc
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 18,
                                color: p.textPrimary,
                              ),
                              onPressed: () {
                                setState(() {
                                  _sortAsc = !_sortAsc;
                                  _compute();
                                });
                                setS(() {});
                              },
                            )
                          : null,
                      onTap: () {
                        setState(() {
                          _sortField = pair.$1;
                          _compute();
                        });
                        setS(() {});
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showDetail(Expense e) {
    showTechnicalInspectorSheet(
      context: context,
      tag: _fmtDate(e.date),
      title: e.item,
      subtitle: CurrencyService().format(e.price),
      rows: [
        TechnicalSpecRow(label: 'Date', value: _fmtDate(e.date), monospace: true),
        TechnicalSpecRow(
          label: 'Amount',
          value: CurrencyService().format(e.price),
          monospace: true,
          copyable: true,
        ),
        TechnicalSpecRow(label: 'Notes', value: e.details),
        if (e.receiptPath.isNotEmpty)
          const TechnicalSpecRow(label: 'Receipt', value: 'Attached'),
      ],
      actions: [
        if (e.receiptPath.isNotEmpty)
          TechnicalInspectorAction(
            label: 'Receipt',
            icon: Icons.receipt_long_rounded,
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DocumentViewerScreen(
                    title: 'Receipt · ${e.item}',
                    filePath: e.receiptPath,
                    isPdf: e.receiptPath.toLowerCase().endsWith('.pdf'),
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

  Future<void> _openForm([Expense? e]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ExpenseFormScreen(expense: e)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(Expense e, {bool confirm = true}) async {
    bool ok = false;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete Expense',
        message: 'Delete "${e.item}"?',
      );
    } else {
      ok = true;
    }
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteExpense(e.id!);
    if (!mounted) {
      return;
    }
    if (confirm) {
      showSnack(context, 'Expense deleted');
    }
    _load();
  }

  String _fmtDate(String d) {
    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(d));
    } catch (_) {
      return d;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final hasActiveFilter =
        _selectedYear != DateTime.now().year || _sortField != 'date' || _sortAsc;
    final visibleTotalCount =
        _grouped.values.fold<int>(0, (sum, list) => sum + list.length);

    return Scaffold(
      appBar: const TechnicalAppBar(
        title: 'Expenses',
        subtitle: 'Spending & departmental budget',
      ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _searchCtrl,
            hint: 'Search item, details, amount...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: visibleTotalCount,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                for (final list in _grouped.values) {
                  _selectedIds.addAll(
                    list.where((e) => e.id != null).map((e) => e.id!),
                  );
                }
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
            searchTrailing: TechnicalActionButton(
              icon: Icons.tune_rounded,
              tooltip: 'Filter & Sort',
              isActive: hasActiveFilter,
              onTap: _showFilterAndSortSheet,
            ),
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: TechnicalMetricTile(
                                      label: (_selectedYear == null ||
                                              _selectedYear == DateTime.now().year)
                                          ? 'This month'
                                          : 'Monthly avg',
                                      value: CurrencyService().format(
                                        (_selectedYear == null ||
                                                _selectedYear == DateTime.now().year)
                                            ? _monthlyTotal
                                            : (_yearlyTotal / 12),
                                        decimalDigits: 0,
                                      ),
                                      icon: Icons.calendar_today_outlined,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TechnicalMetricTile(
                                      label: _selectedYear != null
                                          ? '$_selectedYear total'
                                          : 'All-time total',
                                      value: CurrencyService().format(
                                        _yearlyTotal,
                                        decimalDigits: 0,
                                      ),
                                      icon: Icons.calendar_month_outlined,
                                    ),
                                  ),
                                ],
                              ),
                              if (_expenses.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _MonthlyChartCard(
                                  monthlyTrend: _monthlyTrend,
                                  year: _selectedYear ?? DateTime.now().year,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (_expenses.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyState(
                            icon: Icons.receipt_long_rounded,
                            title: 'No expenses logged',
                            subtitle:
                                'Tap + to record your first operational expense',
                          ),
                        )
                      else if (_monthKeys.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'No matching expenses',
                            subtitle: 'No records match "${_searchCtrl.text}"',
                          ),
                        )
                      else
                        for (final monthKey in _monthKeys) ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      monthKey,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    CurrencyService().format(
                                      _grouped[monthKey]!
                                          .fold(0.0, (s, e) => s + e.price),
                                    ),
                                    style: credentialFont(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                                childAspectRatio: 1.08,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (_, i) {
                                  final e = _grouped[monthKey]![i];
                                  final isSelected = _selectedIds.contains(e.id);
                                  return SlideInAndFade(
                                    index: i,
                                    child: TechnicalGridCard(
                                      tag: CurrencyService().format(e.price),
                                      title: e.item,
                                      spec: _fmtDate(e.date),
                                      footer: e.details.isNotEmpty
                                          ? e.details
                                          : (e.receiptPath.isNotEmpty
                                              ? 'Receipt attached'
                                              : 'Expense'),
                                      footerTrailing: e.receiptPath.isNotEmpty
                                          ? Icon(
                                              Icons.attach_file_rounded,
                                              size: 13,
                                              color: p.textMuted,
                                            )
                                          : null,
                                      selected: isSelected,
                                      selectionMode: _isSelectionMode,
                                      onTap: _isSelectionMode
                                          ? () => _toggleSelection(e.id!)
                                          : () => _showDetail(e),
                                      onLongPress: () => _toggleSelection(e.id!),
                                    ),
                                  );
                                },
                                childCount: _grouped[monthKey]!.length,
                              ),
                            ),
                          ),
                        ],
                      const SliverPadding(padding: EdgeInsets.only(bottom: 92)),
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : SmoothExitFab(
              child: TechnicalFab(
                onPressed: () => _openForm(),
                tooltip: 'Add expense',
              ),
            ),
    );
  }
}

class _MonthlyChartCard extends StatelessWidget {
  final List<double> monthlyTrend;
  final int year;
  const _MonthlyChartCard({required this.monthlyTrend, required this.year});

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final maxVal = monthlyTrend.fold(0.0, (m, v) => max(m, v));
    final maxY = (maxVal * 1.25).clamp(100.0, double.infinity);

    return TechnicalSectionCard(
      margin: EdgeInsets.zero,
      title: '$year spending cadence',
      trailing: Text(
        'Peak ${CurrencyService().format(maxVal, decimalDigits: 0)}',
        style: credentialFont(fontSize: 11, color: p.textMuted),
      ),
      child: SizedBox(
        height: 120,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: maxY,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => p.primaryFill,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  const months = [
                    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
                  ];
                  return BarTooltipItem(
                    '${months[group.x.toInt()]}\n${CurrencyService().format(rod.toY)}',
                    credentialFont(
                      color: p.primaryOnFill,
                      fontWeight: FontWeight.w500,
                      fontSize: 11,
                    ),
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  getTitlesWidget: (value, meta) {
                    const months = [
                      'J', 'F', 'M', 'A', 'M', 'J',
                      'J', 'A', 'S', 'O', 'N', 'D',
                    ];
                    final idx = value.toInt();
                    if (idx < 0 || idx >= 12) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        months[idx],
                        style: credentialFont(
                          fontSize: 10,
                          color: p.textMuted,
                        ),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barGroups: List.generate(12, (i) {
              final val = monthlyTrend[i];
              return BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: val,
                    color: val > 0 ? p.barActive : p.barMuted,
                    width: 11,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}
