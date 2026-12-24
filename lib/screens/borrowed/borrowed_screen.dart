import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:signature/signature.dart';
import '../../database/database_helper.dart';
import '../../models/borrow_log.dart';
import '../../services/custody_pdf_service.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import 'add_borrow_screen.dart';

class BorrowedScreen extends StatefulWidget {
  final bool embedded;
  final int? initialItemId;
  final int? focusRequestToken;
  const BorrowedScreen({
    super.key,
    this.embedded = false,
    this.initialItemId,
    this.focusRequestToken,
  });
  @override
  State<BorrowedScreen> createState() => _BorrowedScreenState();
}

class _BorrowedScreenState extends State<BorrowedScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _db = DatabaseHelper();
  List<BorrowLog> _all = [], _active = [], _history = [];
  bool _loading = true;
  int? _lastHandledToken;
  bool _handledInitial = false;

  String? _filterEmployee;
  bool _filterOverdueOnly = false;
  String _sortField = 'out_date';
  bool _sortAsc = false;
  final TextEditingController _searchCtrl = TextEditingController();
  StreamSubscription<List<BorrowLog>>? _borrowSubscription;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedBorrowLogs;
    if (cached != null) {
      _all = cached;
      _applyFilter();
      _loading = false;
    }
    _searchCtrl.addListener(() {
      if (mounted) {
        setState(() => _applyFilter());
      }
    });
    _tabs.addListener(() {
      if (mounted && !_tabs.indexIsChanging) {
        setState(() {});
      }
    });
    _borrowSubscription = _db.watchBorrowLogs().listen((logs) {
      if (mounted) {
        setState(() {
          _all = logs;
          _applyFilter();
          _loading = false;
        });
        _tryOpenInitialItem();
      }
    });
  }

  @override
  void didUpdateWidget(BorrowedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialItemId != null &&
        widget.focusRequestToken != _lastHandledToken) {
      _handledInitial = false;
      _tryOpenInitialItem();
    }
  }

  void _tryOpenInitialItem() {
    final targetId = widget.initialItemId;
    if (targetId == null || _loading || _handledInitial) {
      return;
    }
    final match = _all.where((l) => l.id == targetId).firstOrNull;
    if (match == null) {
      return;
    }
    _handledInitial = true;
    _lastHandledToken = widget.focusRequestToken;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final targetTab = match.isReturned ? 1 : 0;
      if (_tabs.index != targetTab) {
        _tabs.animateTo(targetTab);
      }
      _showBorrowDetail(match);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _borrowSubscription?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load({bool showLoader = true}) async {
    if (showLoader && _all.isEmpty) {
      setState(() => _loading = true);
    }
    _all = await _db.getBorrowLogs();
    _applyFilter();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  void _applyFilter() {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _all.where((l) {
      if (_filterEmployee != null &&
          _filterEmployee!.isNotEmpty &&
          l.employeeName != _filterEmployee) {
        return false;
      }
      if (_filterOverdueOnly && !l.isOverdue()) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchesDevice = l.deviceName.toLowerCase().contains(q);
        final matchesEmployee = l.employeeName.toLowerCase().contains(q);
        final matchesTag = l.deviceNumber.toLowerCase().contains(q);
        final matchesReason = l.reason.toLowerCase().contains(q);
        if (!matchesDevice && !matchesEmployee && !matchesTag && !matchesReason) {
          return false;
        }
      }
      return true;
    }).toList();
    _active = filtered.where((l) => !l.isReturned).toList();
    _history = filtered.where((l) => l.isReturned).toList();

    int compareLogs(BorrowLog a, BorrowLog b, {required bool isHistory}) {
      int cmp;
      switch (_sortField) {
        case 'due_return_date':
          final da =
              isHistory ? (a.backDate ?? a.outDate) : (a.dueDate ?? '9999-99-99');
          final db =
              isHistory ? (b.backDate ?? b.outDate) : (b.dueDate ?? '9999-99-99');
          cmp = da.compareTo(db);
          break;
        case 'device_name':
          cmp = a.deviceName.toLowerCase().compareTo(b.deviceName.toLowerCase());
          break;
        case 'employee_name':
          cmp = a.employeeName
              .toLowerCase()
              .compareTo(b.employeeName.toLowerCase());
          break;
        case 'out_date':
        default:
          cmp = a.outDate.compareTo(b.outDate);
          if (cmp == 0) {
            cmp = (a.id ?? 0).compareTo(b.id ?? 0);
          }
          break;
      }
      return _sortAsc ? cmp : -cmp;
    }

    _active.sort((a, b) => compareLogs(a, b, isHistory: false));
    _history.sort((a, b) => compareLogs(a, b, isHistory: true));
  }

  String _fmt(String d) {
    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(d));
    } catch (_) {
      return d;
    }
  }

  void _showFilterModal() {
    final employees = _all.map((l) => l.employeeName).toSet().toList()..sort();

    showTechnicalBottomSheet(
      context: context,
      title: 'Filter & Sort Borrows',
      subtitle: 'Organize active & returned checkouts',
      child: StatefulBuilder(
        builder: (ctx, setMState) {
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
                      'Status & borrower',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: p.textSecondary,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _filterEmployee = null;
                          _filterOverdueOnly = false;
                          _sortField = 'out_date';
                          _sortAsc = false;
                          _applyFilter();
                        });
                        setMState(() {});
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
                      label: 'Overdue only',
                      icon: Icons.warning_amber_rounded,
                      selected: _filterOverdueOnly,
                      onTap: () {
                        setState(() {
                          _filterOverdueOnly = !_filterOverdueOnly;
                          _applyFilter();
                        });
                        setMState(() {});
                      },
                    ),
                    TechnicalFilterPill(
                      label: 'All employees',
                      selected: _filterEmployee == null,
                      onTap: () {
                        setState(() {
                          _filterEmployee = null;
                          _applyFilter();
                        });
                        setMState(() {});
                      },
                    ),
                    ...employees.map((emp) {
                      final selected = _filterEmployee == emp;
                      return TechnicalFilterPill(
                        label: emp,
                        selected: selected,
                        onTap: () {
                          setState(() {
                            _filterEmployee = selected ? null : emp;
                            _applyFilter();
                          });
                          setMState(() {});
                        },
                      );
                    }),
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
                for (final entry in const [
                  ('out_date', 'Checkout Date'),
                  ('due_return_date', 'Due / Return Date'),
                  ('device_name', 'Device Name'),
                  ('employee_name', 'Employee Name'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: TechnicalListTile(
                      title: entry.$2,
                      selected: _sortField == entry.$1,
                      trailing: _sortField == entry.$1
                          ? IconButton(
                              icon: Icon(
                                _sortAsc
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 18,
                                color: p.textPrimary,
                              ),
                              tooltip: _sortAsc ? 'Ascending' : 'Descending',
                              onPressed: () {
                                setState(() {
                                  _sortAsc = !_sortAsc;
                                  _applyFilter();
                                });
                                setMState(() {});
                              },
                            )
                          : null,
                      onTap: () {
                        setState(() {
                          _sortField = entry.$1;
                          _applyFilter();
                        });
                        setMState(() {});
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

  Future<void> _markReturned(BorrowLog log) async {
    final now = DateTime.now();
    final outDate = DateTime.tryParse(log.outDate) ?? now;
    final initial = now.isBefore(outDate) ? outDate : now;
    final picked = await showTechnicalDatePickerSheet(
      context: context,
      initialDate: initial,
      firstDate: outDate,
      lastDate: now.isAfter(outDate) ? now : outDate,
      title: 'Return date',
    );
    if (picked == null || !mounted) {
      return;
    }
    await _db.markReturned(
      log.id!,
      log.deviceId,
      log.deviceType,
      DateFormat('yyyy-MM-dd').format(picked),
    );
    if (log.id != null) {
      await NotificationService().cancelReminder(log.id!);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, 'Device marked as returned');
    _load(showLoader: false);
  }

  Future<void> _delete(BorrowLog log) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Record?',
      message:
          'Delete borrow record for ${log.deviceName} (${log.employeeName})?',
    );
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteBorrowLog(log.id!);
    if (log.id != null) {
      await NotificationService().cancelReminder(log.id!);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, 'Borrow record deleted');
    _load(showLoader: false);
  }

  Future<void> _generateCustodySlip(BorrowLog log) async {
    final sigCtrl = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );

    final emps = await _db.getEmployees();
    final emails = await _db.getEmailAccounts();
    final emp = emps
        .where((e) => e.name.toLowerCase() == log.employeeName.toLowerCase())
        .firstOrNull;
    final empEmail = emails
            .where((e) =>
                e.employeeName.toLowerCase() == log.employeeName.toLowerCase())
            .firstOrNull
            ?.email ??
        '';

    if (!mounted) {
      sigCtrl.dispose();
      return;
    }

    String selectedCondition = 'Good / Verified';
    const conditions = [
      'Good / Verified',
      'Fair / Operational',
      'Needs Maintenance',
      'Damaged',
    ];

    await showTechnicalBottomSheet(
      context: context,
      title: 'Custody Slip',
      subtitle: '${log.deviceName} (#${log.deviceNumber})',
      child: StatefulBuilder(
        builder: (ctx, setS) {
          final p = TechnicalPalette.of(ctx);
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Issued to ${log.employeeName}',
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
                const SizedBox(height: 12),
                TechnicalDropdown<String>(
                  value: selectedCondition,
                  labelText: 'Device Condition',
                  items: conditions
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setS(() => selectedCondition = val);
                    }
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Sign below to acknowledge receipt',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    border: Border.all(color: p.hairlineStrong),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Signature(
                      controller: sigCtrl,
                      height: 160,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => sigCtrl.clear(),
                    icon: const Icon(Icons.clear_rounded, size: 16),
                    label: const Text('Clear signature'),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final sigBytes = sigCtrl.isNotEmpty
                              ? await sigCtrl.toPngBytes()
                              : null;
                          final docNum =
                              await _db.generateNextCustodyDocumentNumber();
                          final file =
                              await CustodyPdfService.generateCustodyPdf(
                            documentNumber: docNum,
                            employeeName: log.employeeName,
                            employeePhone: emp?.phoneNumber ?? '',
                            employeeEmail: empEmail,
                            deviceType: log.deviceType,
                            deviceName: log.deviceName,
                            deviceNumber: log.deviceNumber,
                            condition: selectedCondition,
                            serialNumber: log.deviceNumber,
                            handoverDate: log.outDate,
                            dueDate: log.dueDate ?? '',
                            adminNotes: log.notes,
                            signatureBytes: sigBytes,
                          );
                          await CustodyPdfService.archiveGeneratedSlip(
                            documentNumber: docNum,
                            tempPdfFile: file,
                            sourceType: 'borrow',
                            sourceId: log.id,
                            employeeName: log.employeeName,
                            employeePhone: emp?.phoneNumber ?? '',
                            employeeEmail: empEmail,
                            deviceType: log.deviceType,
                            deviceName: log.deviceName,
                            deviceNumber: log.deviceNumber,
                            condition: selectedCondition,
                            serialNumber: log.deviceNumber,
                            handoverDate: log.outDate,
                            dueDate: log.dueDate ?? '',
                            adminNotes: log.notes,
                            signatureBytes: sigBytes,
                          );
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }
                          await CustodyPdfService.shareCustodyFile(
                            file,
                            log.employeeName,
                            log.deviceName,
                          );
                        },
                        icon: const Icon(Icons.share_rounded, size: 17),
                        label: const Text('Share PDF'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final sigBytes = sigCtrl.isNotEmpty
                              ? await sigCtrl.toPngBytes()
                              : null;
                          final docNum =
                              await _db.generateNextCustodyDocumentNumber();
                          final file =
                              await CustodyPdfService.generateCustodyPdf(
                            documentNumber: docNum,
                            employeeName: log.employeeName,
                            employeePhone: emp?.phoneNumber ?? '',
                            employeeEmail: empEmail,
                            deviceType: log.deviceType,
                            deviceName: log.deviceName,
                            deviceNumber: log.deviceNumber,
                            condition: selectedCondition,
                            serialNumber: log.deviceNumber,
                            handoverDate: log.outDate,
                            dueDate: log.dueDate ?? '',
                            adminNotes: log.notes,
                            signatureBytes: sigBytes,
                          );
                          await CustodyPdfService.archiveGeneratedSlip(
                            documentNumber: docNum,
                            tempPdfFile: file,
                            sourceType: 'borrow',
                            sourceId: log.id,
                            employeeName: log.employeeName,
                            employeePhone: emp?.phoneNumber ?? '',
                            employeeEmail: empEmail,
                            deviceType: log.deviceType,
                            deviceName: log.deviceName,
                            deviceNumber: log.deviceNumber,
                            condition: selectedCondition,
                            serialNumber: log.deviceNumber,
                            handoverDate: log.outDate,
                            dueDate: log.dueDate ?? '',
                            adminNotes: log.notes,
                            signatureBytes: sigBytes,
                          );
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }
                          await CustodyPdfService.emailCustodyDirect(
                            file: file,
                            recipientEmail: empEmail,
                            employeeName: log.employeeName,
                            device: log.deviceName,
                          );
                        },
                        icon: const Icon(Icons.email_outlined, size: 17),
                        label: const Text('Email User'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    sigCtrl.dispose();
  }

  void _showBorrowDetail(BorrowLog log) {
    final p = TechnicalPalette.of(context);
    final isOverdue = log.isOverdue();
    final statusLabel =
        log.isReturned ? 'Returned' : (isOverdue ? 'Overdue' : 'Borrowed');
    final statusColor =
        log.isReturned ? p.positive : (isOverdue ? p.negative : p.caution);

    showTechnicalInspectorSheet(
      context: context,
      tag: '#${log.deviceNumber}',
      title: log.deviceName,
      subtitle: log.employeeName,
      statusDotColor: statusColor,
      statusLabel: statusLabel,
      rows: [
        TechnicalSpecRow(label: 'Device Tag', value: log.deviceNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Type', value: log.deviceType == 'mifi' ? 'MiFi' : 'Electronic'),
        TechnicalSpecRow(label: 'Borrower', value: log.employeeName),
        TechnicalSpecRow(label: 'Reason', value: log.reason),
        TechnicalSpecRow(label: 'Out Date', value: _fmt(log.outDate), monospace: true),
        if (log.dueDate != null && log.dueDate!.isNotEmpty)
          TechnicalSpecRow(
            label: 'Due Date',
            value: _fmt(log.dueDate!),
            monospace: true,
            valueColor: isOverdue ? p.negative : null,
          ),
        if (log.backDate != null && log.backDate!.isNotEmpty)
          TechnicalSpecRow(label: 'Returned', value: _fmt(log.backDate!), monospace: true),
        TechnicalSpecRow(label: 'Notes', value: log.notes),
      ],
      actions: [
        if (!log.isReturned)
          TechnicalInspectorAction(
            label: 'Mark Returned',
            icon: Icons.keyboard_return_rounded,
            isPrimary: true,
            onPressed: () {
              Navigator.pop(context);
              _markReturned(log);
            },
          ),
        TechnicalInspectorAction(
          label: 'Custody Slip',
          icon: Icons.picture_as_pdf_outlined,
          isPrimary: log.isReturned,
          onPressed: () {
            Navigator.pop(context);
            _generateCustodySlip(log);
          },
        ),
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          onPressed: () async {
            Navigator.pop(context);
            final ok = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => AddBorrowScreen(logToEdit: log),
              ),
            );
            if (ok == true && mounted) {
              _load(showLoader: false);
            }
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(log);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final shellInset = HomeShellScope.of(context);
    final isEmbedded = widget.embedded || shellInset > 0;
    final hasActiveFilter = _filterEmployee != null ||
        _filterOverdueOnly ||
        _sortField != 'out_date' ||
        _sortAsc;

    final bodyContent = Column(
      children: [
        TechnicalSearchBar(
          controller: _searchCtrl,
          hint: 'Search device, employee or tag...',
          trailing: TechnicalActionButton(
            icon: Icons.tune_rounded,
            tooltip: 'Filter & Sort Borrows',
            isActive: hasActiveFilter,
            onTap: _showFilterModal,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: TechnicalSegmentedControl<int>(
            selectedValue: _tabs.index,
            items: [
              TechnicalSegmentItem(
                value: 0,
                label: 'Active',
                badge: '${_active.length}',
              ),
              TechnicalSegmentItem(
                value: 1,
                label: 'History',
                badge: '${_history.length}',
              ),
            ],
            onValueChanged: (idx) {
              _tabs.animateTo(idx);
              setState(() {});
            },
          ),
        ),
        if (_filterEmployee != null || _filterOverdueOnly)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: TechnicalSectionCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.filter_list_rounded, size: 15, color: p.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Filtered: ${_filterEmployee ?? ''}${_filterOverdueOnly ? ' Overdue' : ''}'.trim(),
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() {
                      _filterEmployee = null;
                      _filterOverdueOnly = false;
                      _applyFilter();
                    }),
                    child: Icon(Icons.close_rounded, size: 16, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: _loading
              ? const ShimmerListLoader()
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _buildGrid(
                      logs: _active,
                      emptyIcon: Icons.swap_horiz_rounded,
                      emptyTitle: 'No active borrows',
                      emptySubtitle: 'All devices are currently in inventory',
                      showSummary: true,
                      bottomPadding: isEmbedded ? shellInset : 92,
                    ),
                    _buildGrid(
                      logs: _history,
                      emptyIcon: Icons.history_rounded,
                      emptyTitle: 'No return history',
                      emptySubtitle: 'Returned device records will appear here',
                      showSummary: false,
                      bottomPadding: isEmbedded ? shellInset : 92,
                    ),
                  ],
                ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: isEmbedded ? Colors.transparent : null,
      appBar: isEmbedded
          ? null
          : TechnicalAppBar(
              title: 'Borrows',
              subtitle: '${_active.length} active checkouts',
            ),
      body: bodyContent,
      floatingActionButton: isEmbedded
          ? null
          : SmoothExitFab(
              child: TechnicalFab(
                onPressed: () async {
                  final ok = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => const AddBorrowScreen()),
                  );
                  if (ok == true && mounted) {
                    _load(showLoader: false);
                  }
                },
                tooltip: 'New borrow',
              ),
            ),
    );
  }

  Widget _buildGrid({
    required List<BorrowLog> logs,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptySubtitle,
    required bool showSummary,
    required double bottomPadding,
  }) {
    final p = TechnicalPalette.of(context);
    final activeCount = _all.where((l) => !l.isReturned).length;
    final overdueCount = _all.where((l) => l.isOverdue()).length;
    final returnedCount = _all.where((l) => l.isReturned).length;

    return CustomScrollView(
      slivers: [
        if (showSummary && _all.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: TechnicalSectionCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Checkout ratio',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                        Text(
                          '$activeCount active · $returnedCount returned${overdueCount > 0 ? ' · $overdueCount overdue' : ''}',
                          style: credentialFont(
                            fontSize: 11.5,
                            color: overdueCount > 0 ? p.negative : p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TechnicalCapacityBar(
                      value: activeCount,
                      total: _all.length,
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (logs.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: emptyIcon,
              title: emptyTitle,
              subtitle: emptySubtitle,
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPadding),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.04,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  final log = logs[i];
                  final isOverdue = log.isOverdue();
                  final dotColor = log.isReturned
                      ? p.positive
                      : (isOverdue ? p.negative : p.caution);
                  final dateSpec = log.isReturned
                      ? 'Ret ${log.backDate != null ? _fmt(log.backDate!) : ''}'
                      : (log.dueDate != null && log.dueDate!.isNotEmpty
                          ? 'Due ${_fmt(log.dueDate!)}'
                          : 'Out ${_fmt(log.outDate)}');
                  return SlideInAndFade(
                    index: i,
                    child: TechnicalGridCard(
                      tag: '#${log.deviceNumber}',
                      title: log.deviceName,
                      spec: dateSpec,
                      footer: log.employeeName,
                      statusDotColor: dotColor,
                      onTap: () => _showBorrowDetail(log),
                    ),
                  );
                },
                childCount: logs.length,
              ),
            ),
          ),
      ],
    );
  }
}
