// lib/screens/dashboard/dashboard_screen.dart
import 'dart:io';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/database_helper.dart';
import '../../models/borrow_log.dart';
import '../../models/log_entry.dart';
import '../../models/subscription.dart';
import '../../widgets/common_widgets.dart';
import '../../theme/app_theme.dart';
import '../../services/company_service.dart';
import '../../services/currency_service.dart';
import '../../services/global_search_service.dart';
import '../home_screen.dart' show HomeShellScope;
import '../employees/employee_360_screen.dart';
import '../employees/employees_screen.dart';
import '../expenses/expenses_screen.dart';
import '../bills/bills_screen.dart';
import '../subscriptions/subscriptions_screen.dart';
import '../laptops/laptops_screen.dart';
import '../network_devices/network_devices_screen.dart';
import '../mifis/mifis_screen.dart';
import '../access_points/access_points_screen.dart';
import '../printers/printers_screen.dart';
import '../electronics/electronics_screen.dart';
import '../others/other_devices_screen.dart';
import '../wifi_networks/wifi_networks_screen.dart';
import '../accounts_passwords/accounts_passwords_screen.dart';
import '../network_tools/static_ip_list_screen.dart';
import '../network_tools/network_scanner_screen.dart';
import '../vendor_contacts/vendor_contacts_screen.dart';
import '../custody_documents/custody_documents_screen.dart';
import '../documents_vault/documents_vault_screen.dart';
import '../logs/log_form_screen.dart';
import '../maintenance/maintenance_calendar_screen.dart';

class _TimelineEntry {
  final DateTime sortDate;
  final String dateLabel;
  final String title;
  final String subtitle;
  final int severity; // 0 = negative, 1 = caution, 2 = normal
  final VoidCallback onTap;

  const _TimelineEntry({
    required this.sortDate,
    required this.dateLabel,
    required this.title,
    required this.subtitle,
    required this.severity,
    required this.onTap,
  });
}

class DashboardScreen extends StatefulWidget {
  final void Function(int tabIndex, {int subTab, int? focusItemId})? onSwitchTab;
  final TextEditingController? searchController;
  final FocusNode? searchFocusNode;
  final bool searchActive;
  final VoidCallback? onCloseSearch;
  final VoidCallback? onOpenMore;

  const DashboardScreen({
    super.key,
    this.onSwitchTab,
    this.searchController,
    this.searchFocusNode,
    this.searchActive = false,
    this.onCloseSearch,
    this.onOpenMore,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _db = DatabaseHelper();
  bool _loading = true;

  Map<String, int> _counts = {};
  double _thisMonthExpenses = 0.0;
  List<double> _sixMonthTotals = List.filled(6, 0.0);
  List<String> _sixMonthLabels = List.filled(6, '');
  List<BorrowLog> _activeBorrows = [];
  List<BorrowLog> _overdueBorrows = [];
  List<LogEntry> _openTickets = [];
  List<Subscription> _subscriptions = [];
  List<Map<String, dynamic>> _maintenanceLogs = [];

  StreamSubscription<Map<String, int>>? _countsSub;
  late final TextEditingController _localSearchCtrl = TextEditingController();
  TextEditingController get _searchCtrl => widget.searchController ?? _localSearchCtrl;
  final _searchService = GlobalSearchService();
  Timer? _searchDebounce;
  static const _recentSearchesKey = 'dashboard_recent_searches';
  List<String> _recentSearches = [];
  List<SearchResultItem> _searchResults = [];
  SearchCategory? _selectedCategory;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _hydrateFromCache();
    _countsSub = _db.watchCounts().listen((counts) {
      if (mounted) {
        setState(() => _counts = counts);
      }
    });
    _db.addListener(_onDbChanged);
    CurrencyService().addListener(_onServiceChanged);
    CompanyService().addListener(_onServiceChanged);
    _searchCtrl.addListener(_onSearchChanged);
    _loadRecentSearches();
    _loadData(showLoader: _loading);
  }

  void _hydrateFromCache() {
    final cCounts = _db.cachedCounts;
    final cExpenses = _db.cachedExpenses;
    final cSubs = _db.cachedSubscriptions;
    final cBorrows = _db.cachedBorrowLogs;
    final cLogs = _db.cachedLogEntries;
    if (cCounts == null && cBorrows == null && cLogs == null) {
      return;
    }
    _applyLoadedData(
      counts: cCounts ?? _counts,
      expenses: cExpenses ?? const [],
      subs: cSubs ?? const [],
      borrows: cBorrows ?? const [],
      logs: cLogs ?? const [],
      maint: _db.cachedMaintenanceLogs ?? const [],
      notify: false,
    );
  }

  void _applyLoadedData({
    required Map<String, int> counts,
    required List<dynamic> expenses,
    required List<Subscription> subs,
    required List<BorrowLog> borrows,
    required List<LogEntry> logs,
    required List<Map<String, dynamic>> maint,
    bool notify = true,
  }) {
    final now = DateTime.now();
    final months = <String>[];
    final labels = <String>[];
    final totals = List<double>.filled(6, 0.0);

    for (int i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      months.add('${d.year}-${d.month.toString().padLeft(2, '0')}');
      labels.add(DateFormat('MMM').format(d));
    }

    for (final e in expenses) {
      final idx = months.indexWhere((m) => (e.date as String).startsWith(m));
      if (idx != -1) {
        totals[idx] += (e.price as num).toDouble();
      }
    }

    final active = borrows.where((l) => !l.isReturned).toList();
    final overdue = active.where((l) => l.isOverdue()).toList();
    final openTickets = logs.where((l) => l.state.toLowerCase() == 'open').toList();

    void assign() {
      _counts = counts;
      _thisMonthExpenses = totals.last;
      _sixMonthTotals = totals;
      _sixMonthLabels = labels;
      _activeBorrows = active;
      _overdueBorrows = overdue;
      _openTickets = openTickets;
      _subscriptions = subs;
      _maintenanceLogs = maint;
      _loading = false;
    }

    if (notify && mounted) {
      setState(assign);
    } else {
      assign();
    }
  }

  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_recentSearchesKey) ?? [];
    if (mounted) {
      setState(() => _recentSearches = saved.take(8).toList());
    }
  }

  Future<void> _saveRecentSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      return;
    }
    final next = [
      q,
      ..._recentSearches.where((e) => e.toLowerCase() != q.toLowerCase()),
    ].take(8).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentSearchesKey, next);
    if (mounted) {
      setState(() => _recentSearches = next);
    }
  }

  Future<void> _clearRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentSearchesKey);
    if (mounted) {
      setState(() => _recentSearches = []);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _localSearchCtrl.dispose();
    _countsSub?.cancel();
    _db.removeListener(_onDbChanged);
    CurrencyService().removeListener(_onServiceChanged);
    CompanyService().removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) {
      setState(() {});
      if (_searchCtrl.text.trim().isNotEmpty) {
        _runSearch(_searchCtrl.text);
      }
    }
  }

  void _onDbChanged() {
    if (mounted) {
      _loadData(showLoader: false);
    }
  }

  void _onSearchChanged() {
    final q = _searchCtrl.text.trim();
    _searchDebounce?.cancel();
    if (q.isEmpty) {
      if (mounted) {
        setState(() {
          _searchResults = [];
          _selectedCategory = null;
          _searching = false;
        });
      }
      return;
    }
    if (mounted) {
      setState(() => _searching = true);
    }
    _searchDebounce = Timer(const Duration(milliseconds: 180), () => _runSearch(q));
  }

  Future<void> _runSearch(String query) async {
    final res = await _searchService.search(query);
    if (!mounted) {
      return;
    }
    setState(() {
      _searchResults = res;
      _searching = false;
    });
  }

  Future<void> _loadData({bool showLoader = true}) async {
    if (showLoader && mounted && _loading) {
      setState(() => _loading = true);
    }
    final results = await Future.wait([
      _db.getCounts(),
      _db.getExpenses(),
      _db.getSubscriptions(),
      _db.getBorrowLogs(),
      _db.getLogEntries(),
      _db.getAllMaintenanceLogs().catchError((_) => <Map<String, dynamic>>[]),
    ]);
    if (!mounted) {
      return;
    }
    _applyLoadedData(
      counts: results[0] as Map<String, int>,
      expenses: results[1] as List<dynamic>,
      subs: results[2] as List<Subscription>,
      borrows: results[3] as List<BorrowLog>,
      logs: results[4] as List<LogEntry>,
      maint: results[5] as List<Map<String, dynamic>>,
      notify: true,
    );
  }

  int get _totalAssets =>
      (_counts['electronics'] ?? 0) +
      (_counts['mifis'] ?? 0);

  String _relativeDateLabel(DateTime target, DateTime today) {
    final t = DateTime(target.year, target.month, target.day);
    final base = DateTime(today.year, today.month, today.day);
    final diff = t.difference(base).inDays;
    if (diff == 0) {
      return 'Today';
    }
    if (diff == 1) {
      return 'Tmrw';
    }
    if (diff < 0) {
      return '${diff}d';
    }
    return DateFormat('MMM d').format(t);
  }

  List<_TimelineEntry> _buildTimelineEntries() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final entries = <_TimelineEntry>[];

    for (final b in _overdueBorrows) {
      final due = DateTime.tryParse(b.dueDate ?? '') ?? today;
      entries.add(_TimelineEntry(
        sortDate: due,
        dateLabel: _relativeDateLabel(due, today),
        title: '${b.deviceName} overdue',
        subtitle: 'Borrow · ${b.employeeName}',
        severity: 0,
        onTap: () => widget.onSwitchTab?.call(2, subTab: 0, focusItemId: b.id),
      ));
    }

    for (final t in _openTickets.take(4)) {
      final dt = DateTime.tryParse(t.date) ?? today;
      final isHigh = t.priority == 'High';
      entries.add(_TimelineEntry(
        sortDate: isHigh ? today : dt,
        dateLabel: isHigh ? 'Today' : DateFormat('MMM d').format(dt),
        title: t.problem,
        subtitle: 'Ticket · ${t.priority} · ${t.employeeName}',
        severity: isHigh ? 0 : (t.priority == 'Medium' ? 1 : 2),
        onTap: () => widget.onSwitchTab?.call(2, subTab: 1, focusItemId: t.id),
      ));
    }

    for (final b in _activeBorrows.where((x) => !x.isOverdue() && (x.dueDate ?? '').isNotEmpty).take(3)) {
      final due = DateTime.tryParse(b.dueDate!) ?? today;
      entries.add(_TimelineEntry(
        sortDate: due,
        dateLabel: _relativeDateLabel(due, today),
        title: '${b.deviceName} due back',
        subtitle: 'Borrow · ${b.employeeName}',
        severity: 2,
        onTap: () => widget.onSwitchTab?.call(2, subTab: 0, focusItemId: b.id),
      ));
    }

    for (final s in _subscriptions) {
      final r = DateTime.tryParse(s.renewalDate);
      if (r != null && !r.isBefore(today) && r.difference(today).inDays <= 30) {
        entries.add(_TimelineEntry(
          sortDate: r,
          dateLabel: _relativeDateLabel(r, today),
          title: '${s.service} renewal',
          subtitle: 'Subscription · ${CurrencyService().format(s.price)}',
          severity: 2,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionsScreen())),
        ));
      }
    }

    for (final m in _maintenanceLogs.take(4)) {
      final status = (m['status'] ?? '').toString().toLowerCase();
      final dateStr = (m['maintenance_date'] ?? m['date'] ?? '').toString();
      final dt = DateTime.tryParse(dateStr);
      if (dt != null && status == 'planned' && !dt.isBefore(today)) {
        entries.add(_TimelineEntry(
          sortDate: dt,
          dateLabel: _relativeDateLabel(dt, today),
          title: (m['description'] ?? 'Scheduled service').toString(),
          subtitle: 'Maintenance · ${(m['device_label'] ?? '').toString()}',
          severity: 2,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MaintenanceCalendarScreen())),
        ));
      }
    }

    entries.sort((a, b) {
      if (a.severity != b.severity && (a.severity == 0 || b.severity == 0)) {
        return a.severity.compareTo(b.severity);
      }
      return a.sortDate.compareTo(b.sortDate);
    });

    return entries.take(8).toList();
  }

  Future<void> _navigateToSearchResult(SearchResultItem item) async {
    await _saveRecentSearch(_searchCtrl.text);
    FocusManager.instance.primaryFocus?.unfocus();
    Widget? screen;
    switch (item.category) {
      case SearchCategory.laptop:
        screen = LaptopsScreen(initialItemId: item.id);
        break;
      case SearchCategory.networkDevice:
        screen = NetworkDevicesScreen(initialItemId: item.id);
        break;
      case SearchCategory.mifi:
        screen = MiFisScreen(initialItemId: item.id);
        break;
      case SearchCategory.accessPoint:
        screen = AccessPointsScreen(initialItemId: item.id);
        break;
      case SearchCategory.printer:
        screen = PrintersScreen(initialItemId: item.id);
        break;
      case SearchCategory.electronic:
        screen = ElectronicsScreen(initialItemId: item.id);
        break;
      case SearchCategory.otherDevice:
        screen = OtherDevicesScreen(initialItemId: item.id);
        break;
      case SearchCategory.employee:
        final emps = await _db.getEmployees();
        final emp = emps.where((e) => e.id == item.id).firstOrNull;
        if (!mounted) {
          return;
        }
        screen = emp != null
            ? Employee360Screen(employee: emp)
            : EmployeesScreen(initialItemId: item.id);
        break;
      case SearchCategory.borrow:
        widget.onSwitchTab?.call(2, subTab: 0, focusItemId: item.id);
        return;
      case SearchCategory.ticket:
        widget.onSwitchTab?.call(2, subTab: 1, focusItemId: item.id);
        return;
      case SearchCategory.email:
        widget.onSwitchTab?.call(3, focusItemId: item.id);
        return;
      case SearchCategory.wifiNetwork:
        screen = WifiNetworksScreen(initialItemId: item.id);
        break;
      case SearchCategory.accountPassword:
        screen = AccountsPasswordsScreen(initialItemId: item.id);
        break;
      case SearchCategory.staticIp:
        screen = StaticIpListScreen(initialItemId: item.id);
        break;
      case SearchCategory.vendorContact:
        screen = VendorContactsScreen(initialItemId: item.id);
        break;
      case SearchCategory.expense:
        screen = ExpensesScreen(initialItemId: item.id);
        break;
      case SearchCategory.bill:
        screen = BillsScreen(initialItemId: item.id);
        break;
      case SearchCategory.subscription:
        screen = SubscriptionsScreen(initialItemId: item.id);
        break;
      case SearchCategory.custodyDocument:
        screen = CustodyDocumentsScreen(initialItemId: item.id);
        break;
      case SearchCategory.vaultDocument:
        screen = DocumentsVaultScreen(initialItemId: item.id);
        break;
    }
    if (!mounted) {
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen!));
  }

  String _labelForCategory(SearchCategory c) {
    switch (c) {
      case SearchCategory.laptop:
        return 'Laptop';
      case SearchCategory.networkDevice:
        return 'Router';
      case SearchCategory.mifi:
        return 'MiFi';
      case SearchCategory.accessPoint:
        return 'AP';
      case SearchCategory.printer:
        return 'Printer';
      case SearchCategory.electronic:
        return 'Electronic';
      case SearchCategory.otherDevice:
        return 'Other';
      case SearchCategory.employee:
        return 'Employee';
      case SearchCategory.borrow:
        return 'Borrow';
      case SearchCategory.ticket:
        return 'Ticket';
      case SearchCategory.email:
        return 'Email';
      case SearchCategory.wifiNetwork:
        return 'Wi-Fi';
      case SearchCategory.accountPassword:
        return 'Password';
      case SearchCategory.staticIp:
        return 'Static IP';
      case SearchCategory.vendorContact:
        return 'Vendor';
      case SearchCategory.expense:
        return 'Expense';
      case SearchCategory.bill:
        return 'Bill';
      case SearchCategory.subscription:
        return 'Subscription';
      case SearchCategory.custodyDocument:
        return 'Custody';
      case SearchCategory.vaultDocument:
        return 'Vault';
    }
  }

  Widget _buildSearchOverlay(TechnicalPalette p, double bottomInset) {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent searches',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: p.textSecondary,
                ),
              ),
              if (_recentSearches.isNotEmpty)
                TextButton(
                  onPressed: _clearRecentSearches,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Clear',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (_recentSearches.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.hairline, width: 1),
              ),
              child: Text(
                'Your recent searches will appear here',
                style: TextStyle(fontSize: 12.5, color: p.textMuted),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.hairline, width: 1),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < _recentSearches.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: p.hairline),
                    InkWell(
                      borderRadius: BorderRadius.circular(
                        i == 0 || i == _recentSearches.length - 1 ? 14 : 0,
                      ),
                      onTap: () {
                        final term = _recentSearches[i];
                        _searchCtrl.text = term;
                        _searchCtrl.selection =
                            TextSelection.collapsed(offset: term.length);
                        _saveRecentSearch(term);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.history_rounded,
                                size: 16, color: p.textMuted),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _recentSearches[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            Icon(Icons.north_west_rounded,
                                size: 14, color: p.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    }

    final categories = _searchResults.map((e) => e.category).toSet().toList();
    final filtered = _selectedCategory == null
        ? _searchResults
        : _searchResults.where((e) => e.category == _selectedCategory).toList();

    if (_searching) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (filtered.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No results',
        subtitle: 'Try another serial, name, IP, or keyword',
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset),
      children: [
        if (categories.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  TechnicalFilterPill(
                    label: 'All (${_searchResults.length})',
                    selected: _selectedCategory == null,
                    onTap: () => setState(() => _selectedCategory = null),
                  ),
                  for (final cat in categories) ...[
                    const SizedBox(width: 6),
                    TechnicalFilterPill(
                      label: _labelForCategory(cat),
                      selected: _selectedCategory == cat,
                      onTap: () => setState(() => _selectedCategory = cat),
                    ),
                  ],
                ],
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.hairline, width: 1),
          ),
          child: Column(
            children: [
              for (int i = 0; i < filtered.length; i++) ...[
                if (i > 0) Divider(height: 1, color: p.hairline),
                InkWell(
                  onTap: () => _navigateToSearchResult(filtered[i]),
                  borderRadius: BorderRadius.circular(i == 0 || i == filtered.length - 1 ? 14 : 0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                filtered[i].title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: p.textPrimary,
                                ),
                              ),
                              if (filtered[i].subtitle.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  filtered[i].subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: credentialFont(fontSize: 11.5, color: p.textMuted),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _labelForCategory(filtered[i].category),
                          style: TextStyle(fontSize: 11, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMiniBarChart(TechnicalPalette p) {
    final maxVal = _sixMonthTotals.fold<double>(0.0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: 62,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < _sixMonthTotals.length; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: maxVal <= 0
                            ? 0.08
                            : (_sixMonthTotals[i] / maxVal).clamp(0.08, 1.0),
                        widthFactor: 1.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: i == 5 ? p.barActive : p.barMuted,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _sixMonthLabels[i],
                    maxLines: 1,
                    style: credentialFont(
                      fontSize: 10,
                      color: i == 5 ? p.textPrimary : p.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final bottomInset = HomeShellScope.of(context);
    final topPadding = MediaQuery.paddingOf(context).top;
    final company = CompanyService().name.isNotEmpty ? CompanyService().name : 'IT Box';
    final hasLogo = CompanyService().hasLogo;
    final logoPath = CompanyService().logoPath;
    final isSearching = widget.searchActive || _searchCtrl.text.trim().isNotEmpty;

    final totalAssets = _totalAssets;
    final availableAssets = (totalAssets - _activeBorrows.length).clamp(0, totalAssets);
    final timeline = _buildTimelineEntries();

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isSearching)
            Padding(
              padding: EdgeInsets.fromLTRB(12, topPadding + 10, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_rounded, size: 21, color: p.textPrimary),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      _searchCtrl.clear();
                      FocusManager.instance.primaryFocus?.unfocus();
                      widget.onCloseSearch?.call();
                    },
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TechnicalThumbSearchBar(
                      controller: _searchCtrl,
                      focusNode: widget.searchFocusNode,
                      autofocus: true,
                      hint: 'Search assets, serials, IPs',
                      onSubmitted: (val) => _saveRecentSearch(val),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: EdgeInsets.fromLTRB(16, topPadding + 12, 16, 12),
              child: Row(
                children: [
                  if (hasLogo) ...[
                    Image.file(
                      File(logoPath),
                      height: 28,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.business_rounded,
                        size: 20,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: p.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: isSearching
                ? _buildSearchOverlay(p, bottomInset)
                : _loading
                    ? const ShimmerListLoader()
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: ListView(
                          padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset),
                          children: [
                            // ── Hero Fleet Availability Module ──────────────────
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => widget.onSwitchTab?.call(1),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: p.card,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: p.hairline, width: 1),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Fleet availability',
                                              style: TextStyle(fontSize: 12, color: p.textMuted),
                                            ),
                                            const SizedBox(height: 4),
                                            RichText(
                                              text: TextSpan(
                                                children: [
                                                  TextSpan(
                                                    text: '$availableAssets',
                                                    style: credentialFont(
                                                      fontSize: 26,
                                                      fontWeight: FontWeight.w500,
                                                      color: p.textPrimary,
                                                    ),
                                                  ),
                                                  TextSpan(
                                                    text: ' / $totalAssets',
                                                    style: credentialFont(
                                                      fontSize: 14,
                                                      color: p.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            GestureDetector(
                                              onTap: () => widget.onSwitchTab?.call(2, subTab: 0),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: 6,
                                                    height: 6,
                                                    decoration: BoxDecoration(
                                                      color: _overdueBorrows.isNotEmpty
                                                          ? p.negative
                                                          : p.positive,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    '${_overdueBorrows.length} overdue',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: _overdueBorrows.isNotEmpty
                                                          ? p.negative
                                                          : p.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            GestureDetector(
                                              onTap: () => widget.onSwitchTab?.call(2, subTab: 1),
                                              child: Text(
                                                '${_openTickets.length} open tickets',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: p.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    TechnicalCapacityBar(
                                      value: availableAssets,
                                      total: totalAssets == 0 ? 1 : totalAssets,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),

                            // ── Asymmetric 60 / 40 Workbench Split ─────────────
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    flex: 15,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: p.card,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: p.hairline, width: 1),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Monthly burn',
                                                  style: TextStyle(fontSize: 12, color: p.textMuted),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  CurrencyService().format(_thisMonthExpenses),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: credentialFont(
                                                    fontSize: 19,
                                                    fontWeight: FontWeight.w500,
                                                    color: p.textPrimary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            _buildMiniBarChart(p),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 10,
                                    child: Column(
                                      children: [
                                        Expanded(
                                          child: _UtilityTile(
                                            icon: Icons.confirmation_number_outlined,
                                            label: 'New ticket',
                                            onTap: () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => const LogFormScreen(),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Expanded(
                                          child: _UtilityTile(
                                            icon: Icons.radar_rounded,
                                            label: 'LAN sweep',
                                            onTap: () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => const NetworkScannerScreen(),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),

                            // ── Chronological Operations Timeline ──────────────
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Operations timeline',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: p.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${timeline.length} upcoming',
                                  style: credentialFont(fontSize: 11.5, color: p.textMuted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (timeline.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: p.card,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: p.hairline, width: 1),
                                ),
                                child: Text(
                                  'No overdue borrows, open tickets, or upcoming renewals',
                                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                                ),
                              )
                            else
                              for (int i = 0; i < timeline.length; i++)
                                TechnicalTimelineItem(
                                  dateLabel: timeline[i].dateLabel,
                                  title: timeline[i].title,
                                  subtitle: timeline[i].subtitle,
                                  dotColor: timeline[i].severity == 0
                                      ? p.negative
                                      : (timeline[i].severity == 1 ? p.caution : p.textMuted),
                                  showConnector: i < timeline.length - 1,
                                  onTap: timeline[i].onTap,
                                ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _UtilityTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _UtilityTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.hairline, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 19, color: p.textPrimary),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
