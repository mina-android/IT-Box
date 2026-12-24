import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../database/database_helper.dart';
import '../../models/employee.dart';
import '../../widgets/common_widgets.dart';
import 'employee_form_screen.dart';
import 'employee_360_screen.dart';

class EmployeesScreen extends StatefulWidget {
  final int? initialItemId;
  const EmployeesScreen({super.key, this.initialItemId});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  Timer? _debounce;
  final _db = DatabaseHelper();
  StreamSubscription<List<Employee>>? _sub;
  final _search = TextEditingController();
  List<Employee> _all = [];
  List<Employee> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedEmployees;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _sub = _db.watchEmployees().listen((list) {
      if (mounted) {
        setState(() {
          _all = list;
          _filter();
          _loading = false;
        });
        if (!_handledInitial && widget.initialItemId != null) {
          final match =
              list.where((e) => e.id == widget.initialItemId).firstOrNull;
          if (match != null) {
            _handledInitial = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _showEmployeeDetails(match);
              }
            });
          }
        }
      }
    });
    _search.addListener(() {
      if (_debounce?.isActive ?? false) {
        _debounce!.cancel();
      }
      _debounce = Timer(const Duration(milliseconds: 250), _filter);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool showLoader = true}) async {
    if (showLoader && _all.isEmpty) {
      setState(() => _loading = true);
    }
    try {
      _all = await _db.getEmployees();
      _filter();
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Failed to load employees: $e', error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _filter() {
    final q = _search.text.toLowerCase().trim();
    setState(() {
      _filtered = q.isEmpty
          ? List.from(_all)
          : _all
              .where((e) =>
                  e.name.toLowerCase().contains(q) ||
                  e.phoneNumber.toLowerCase().contains(q))
              .toList();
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
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Employees',
      message:
          'Are you sure you want to delete ${_selectedIds.length} employee(s)?',
    );
    if (!ok || !mounted) {
      return;
    }
    int deleted = 0;
    int skippedDeps = 0;
    for (final id in _selectedIds) {
      final counts = await _db.getEmployeeDependentCounts(id);
      if ((counts['active_borrows'] ?? 0) > 0 ||
          (counts['laptops'] ?? 0) > 0 ||
          (counts['emails'] ?? 0) > 0) {
        skippedDeps++;
        continue;
      }
      try {
        await _db.deleteEmployee(id);
        deleted++;
      } catch (_) {
        skippedDeps++;
      }
    }
    setState(() => _selectedIds.clear());
    if (!mounted) {
      return;
    }
    if (skippedDeps > 0) {
      showSnack(
        context,
        '$deleted employee(s) deleted. $skippedDeps skipped due to active borrows, assigned laptops, or linked emails.',
        error: deleted == 0,
      );
    } else {
      showSnack(context, '$deleted employee(s) deleted');
    }
    _load();
  }

  Future<void> _openForm([Employee? e]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EmployeeFormScreen(employee: e)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(Employee e) async {
    final counts = await _db.getEmployeeDependentCounts(e.id!);
    if (!mounted) {
      return;
    }
    final activeBorrows = counts['active_borrows'] ?? 0;
    final laptops = counts['laptops'] ?? 0;
    final emails = counts['emails'] ?? 0;
    final tickets = counts['tickets'] ?? 0;

    if (activeBorrows > 0 || laptops > 0 || emails > 0) {
      final blockers = <String>[
        if (activeBorrows > 0) '$activeBorrows active borrow(s)',
        if (laptops > 0) '$laptops assigned laptop(s)',
        if (emails > 0) '$emails linked email(s)',
      ];
      showSnack(
        context,
        'Cannot delete "${e.name}" while linked to ${blockers.join(', ')}. Unassign them first.',
        error: true,
      );
      return;
    }

    String confirmMessage = 'Delete "${e.name}" from your employee directory?';
    if (tickets > 0) {
      confirmMessage =
          'Delete "${e.name}"?\n\nWarning: Associated with $tickets ticket(s).';
    }

    final ok = await showConfirmDialog(
      context,
      title: 'Delete Employee',
      message: confirmMessage,
    );
    if (!ok || !mounted) {
      return;
    }
    try {
      await _db.deleteEmployee(e.id!);
      if (!mounted) {
        return;
      }
      showSnack(context, 'Employee deleted');
      _load();
    } catch (err) {
      if (!mounted) {
        return;
      }
      showSnack(context, 'Error deleting employee: $err', error: true);
    }
  }

  String _initials(String n) => n
      .trim()
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0])
      .take(2)
      .join()
      .toUpperCase();

  void _showEmployeeDetails(Employee emp) {
    showTechnicalInspectorSheet(
      context: context,
      tag: _initials(emp.name),
      title: emp.name,
      subtitle: emp.phoneNumber.isNotEmpty ? emp.phoneNumber : 'No phone recorded',
      rows: [
        TechnicalSpecRow(label: 'Full Name', value: emp.name, copyable: true),
        TechnicalSpecRow(
          label: 'Phone',
          value: emp.phoneNumber.isNotEmpty ? emp.phoneNumber : 'Not provided',
          monospace: emp.phoneNumber.isNotEmpty,
          copyable: emp.phoneNumber.isNotEmpty,
        ),
      ],
      actions: [
        TechnicalInspectorAction(
          label: '360° Dossier',
          icon: Icons.person_search_rounded,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Employee360Screen(employee: emp),
              ),
            );
          },
        ),
        if (emp.phoneNumber.isNotEmpty)
          TechnicalInspectorAction(
            label: 'Copy Phone',
            icon: Icons.copy_rounded,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: emp.phoneNumber));
              Navigator.pop(context);
              showSnack(context, 'Phone number copied');
            },
          ),
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          onPressed: () {
            Navigator.pop(context);
            _openForm(emp);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(emp);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Employees',
        subtitle: '${_all.length} registered personnel',
      ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search by employee name or phone...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered.where((e) => e.id != null).map((e) => e.id!),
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
                        icon: Icons.people_outline_rounded,
                        title: _search.text.isEmpty
                            ? 'No employees found'
                            : 'No matching employees',
                        subtitle: _search.text.isEmpty
                            ? 'Create staff profiles to assign devices and emails'
                            : 'Try adjusting your search criteria',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.15,
                        ),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final e = _filtered[i];
                          final isSelected = _selectedIds.contains(e.id);
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: _initials(e.name),
                              title: e.name,
                              spec: e.phoneNumber.isNotEmpty
                                  ? e.phoneNumber
                                  : 'No phone',
                              footer: '360° profile',
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(e.id!)
                                  : () => _showEmployeeDetails(e),
                              onLongPress: () => _toggleSelection(e.id!),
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
                tooltip: 'Add employee',
              ),
            ),
    );
  }
}
