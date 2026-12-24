import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:signature/signature.dart';
import '../../database/database_helper.dart';
import '../../models/laptop.dart';
import '../../models/employee.dart';
import '../../services/custody_pdf_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import '../maintenance/device_maintenance_screen.dart';
import 'laptop_form_screen.dart';

class LaptopsScreen extends StatefulWidget {
  final int? initialItemId;
  const LaptopsScreen({super.key, this.initialItemId});
  @override
  State<LaptopsScreen> createState() => _LaptopsScreenState();
}

class _LaptopsScreenState extends State<LaptopsScreen>
    with AutomaticKeepAliveClientMixin {
  final _db = DatabaseHelper();
  StreamSubscription<List<Laptop>>? _sub;
  final _search = TextEditingController();
  List<Laptop> _all = [];
  List<Laptop> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = <int>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedLaptops;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _sub = _db.watchLaptops().listen((list) {
      if (mounted) {
        setState(() {
          _all = list;
          _applyFilter();
          _loading = false;
        });
        if (!_handledInitial && widget.initialItemId != null) {
          final match =
              list.where((l) => l.id == widget.initialItemId).firstOrNull;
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
      final list = await _db.getLaptops();
      if (!mounted) {
        return;
      }
      setState(() {
        _all = list;
        _applyFilter();
      });
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Failed to load laptops: $e', error: true);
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
      _filtered = _all.where((l) {
        return l.model.toLowerCase().contains(q) ||
            l.laptopNumber.toLowerCase().contains(q) ||
            l.user.toLowerCase().contains(q) ||
            l.cpu.toLowerCase().contains(q) ||
            l.gpu.toLowerCase().contains(q) ||
            l.ram.toLowerCase().contains(q) ||
            l.storage.toLowerCase().contains(q);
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
      message: 'Are you sure you want to delete ${_selectedIds.length} laptops?',
      confirmText: 'Delete',
    );
    if (!confirm || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteLaptop(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count laptops deleted');
    _selectedIds.clear();
    _load(showLoader: false);
  }

  Future<void> _openForm([Laptop? l]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => LaptopFormScreen(laptop: l)),
    );
    if (ok == true && mounted) {
      _load(showLoader: false);
    }
  }

  Future<void> _delete(Laptop l, {bool confirm = true}) async {
    bool ok = false;
    if (confirm) {
      ok = await showConfirmDialog(
        context,
        title: 'Delete Laptop?',
        message: 'Delete ${l.model} (#${l.laptopNumber})?',
      );
    } else {
      ok = true;
    }
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteLaptop(l.id!);
    if (!mounted) {
      return;
    }
    if (confirm) {
      showSnack(context, 'Laptop deleted');
    }
    _load(showLoader: false);
  }

  Color _conditionDot(TechnicalPalette p, String condition) {
    return switch (condition.toLowerCase()) {
      'good' => p.positive,
      'fair' => p.caution,
      _ => p.negative,
    };
  }

  void _showDetail(Laptop l) {
    final p = TechnicalPalette.of(context);
    showTechnicalInspectorSheet(
      context: context,
      tag: '#${l.laptopNumber}',
      title: l.model,
      subtitle: l.user.isNotEmpty ? 'Assigned to ${l.user}' : 'Unassigned',
      statusDotColor: _conditionDot(p, l.condition),
      statusLabel: l.condition,
      rows: [
        TechnicalSpecRow(label: 'Laptop Number', value: l.laptopNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'CPU', value: l.cpu, copyable: true),
        TechnicalSpecRow(label: 'GPU', value: l.gpu),
        TechnicalSpecRow(label: 'RAM', value: l.ram, monospace: true),
        TechnicalSpecRow(label: 'Storage', value: l.storage, monospace: true),
        TechnicalSpecRow(
          label: 'Assigned User',
          value: l.user.isNotEmpty ? l.user : 'Unassigned',
        ),
        if (l.password.isNotEmpty)
          TechnicalSecretRow(label: 'Password', secret: l.password),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Custody Slip',
          icon: Icons.assignment_turned_in_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openCustodySlip(l);
          },
        ),
        TechnicalInspectorAction(
          label: 'Maintenance',
          icon: Icons.build_circle_outlined,
          onPressed: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DeviceMaintenanceScreen(
                  deviceType: 'laptop',
                  deviceId: l.id!,
                  deviceName: l.model,
                  deviceNumber: l.laptopNumber,
                ),
              ),
            );
          },
        ),
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          onPressed: () {
            Navigator.pop(context);
            _openForm(l);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _delete(l);
          },
        ),
      ],
    );
  }

  Future<void> _openCustodySlip(Laptop l) async {
    final employees = await _db.getEmployees();
    Employee? emp;
    if (l.user.isNotEmpty) {
      for (final e in employees) {
        if (e.name.toLowerCase() == l.user.toLowerCase()) {
          emp = e;
          break;
        }
      }
    }
    String empEmail = '';
    final empPhone = emp?.phoneNumber ?? '';
    final empName = l.user.isNotEmpty ? l.user : 'Assigned Recipient';

    final emails = await _db.getEmailAccounts();
    for (final ea in emails) {
      if (emp?.id != null && ea.employeeId == emp!.id) {
        empEmail = ea.email;
        break;
      }
      if (ea.employeeName.isNotEmpty &&
          ea.employeeName.toLowerCase() == l.user.toLowerCase()) {
        empEmail = ea.email;
        break;
      }
    }

    final sigCtrl = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.transparent,
    );

    if (!mounted) {
      sigCtrl.dispose();
      return;
    }

    await showTechnicalBottomSheet(
      context: context,
      title: 'Custody Slip Signature',
      subtitle: '${l.model} (#${l.laptopNumber})',
      child: Builder(
        builder: (ctx) {
          final p = TechnicalPalette.of(ctx);
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assigned to $empName',
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
                const SizedBox(height: 12),
                Text(
                  'Sign below to acknowledge laptop custody',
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
                          final sigBytes = await sigCtrl.toPngBytes();
                          final today =
                              DateFormat('yyyy-MM-dd').format(DateTime.now());
                          final specs = {
                            'Processor (CPU)': l.cpu,
                            'Graphics (GPU)': l.gpu,
                            'Memory (RAM)': l.ram,
                            'Storage': l.storage,
                          };
                          final docNum =
                              await _db.generateNextCustodyDocumentNumber();
                          final file =
                              await CustodyPdfService.generateCustodyPdf(
                            documentNumber: docNum,
                            employeeName: empName,
                            employeePhone: empPhone,
                            employeeEmail: empEmail,
                            deviceType: 'Laptop',
                            deviceName: l.model,
                            deviceNumber: l.laptopNumber,
                            condition: l.condition,
                            serialNumber: l.laptopNumber,
                            handoverDate: today,
                            dueDate: 'Indefinite / Employment Duration',
                            signatureBytes: sigBytes,
                            extraSpecs: specs,
                          );
                          await CustodyPdfService.archiveGeneratedSlip(
                            documentNumber: docNum,
                            tempPdfFile: file,
                            sourceType: 'laptop',
                            sourceId: l.id,
                            employeeName: empName,
                            employeePhone: empPhone,
                            employeeEmail: empEmail,
                            deviceType: 'Laptop',
                            deviceName: l.model,
                            deviceNumber: l.laptopNumber,
                            condition: l.condition,
                            serialNumber: l.laptopNumber,
                            handoverDate: today,
                            dueDate: 'Indefinite / Employment Duration',
                            signatureBytes: sigBytes,
                            extraSpecs: specs,
                          );
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }
                          await CustodyPdfService.shareCustodyFile(
                            file,
                            empName,
                            l.model,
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
                          final sigBytes = await sigCtrl.toPngBytes();
                          final today =
                              DateFormat('yyyy-MM-dd').format(DateTime.now());
                          final specs = {
                            'Processor (CPU)': l.cpu,
                            'Graphics (GPU)': l.gpu,
                            'Memory (RAM)': l.ram,
                            'Storage': l.storage,
                          };
                          final docNum =
                              await _db.generateNextCustodyDocumentNumber();
                          final file =
                              await CustodyPdfService.generateCustodyPdf(
                            documentNumber: docNum,
                            employeeName: empName,
                            employeePhone: empPhone,
                            employeeEmail: empEmail,
                            deviceType: 'Laptop',
                            deviceName: l.model,
                            deviceNumber: l.laptopNumber,
                            condition: l.condition,
                            serialNumber: l.laptopNumber,
                            handoverDate: today,
                            dueDate: 'Indefinite / Employment Duration',
                            signatureBytes: sigBytes,
                            extraSpecs: specs,
                          );
                          await CustodyPdfService.archiveGeneratedSlip(
                            documentNumber: docNum,
                            tempPdfFile: file,
                            sourceType: 'laptop',
                            sourceId: l.id,
                            employeeName: empName,
                            employeePhone: empPhone,
                            employeeEmail: empEmail,
                            deviceType: 'Laptop',
                            deviceName: l.model,
                            deviceNumber: l.laptopNumber,
                            condition: l.condition,
                            serialNumber: l.laptopNumber,
                            handoverDate: today,
                            dueDate: 'Indefinite / Employment Duration',
                            signatureBytes: sigBytes,
                            extraSpecs: specs,
                          );
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }
                          await CustodyPdfService.emailCustodyDirect(
                            file: file,
                            recipientEmail: empEmail,
                            employeeName: empName,
                            device: l.model,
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = TechnicalPalette.of(context);
    final shellInset = HomeShellScope.of(context);
    final isEmbedded = shellInset > 0;

    return Scaffold(
      appBar: isEmbedded
          ? null
          : const TechnicalAppBar(title: 'Laptops', subtitle: 'Hardware inventory'),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search model, number, user, specs...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered.where((l) => l.id != null).map((l) => l.id!),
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
                        icon: Icons.laptop_mac_rounded,
                        title: _search.text.isEmpty
                            ? 'No laptops yet'
                            : 'No results',
                        subtitle: _search.text.isEmpty
                            ? 'Tap + to add a laptop'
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
                          childAspectRatio: 0.96,
                        ),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final l = _filtered[i];
                          final isSelected = _selectedIds.contains(l.id);
                          final memParts = [
                            if (l.ram.isNotEmpty) l.ram,
                            if (l.storage.isNotEmpty) l.storage,
                          ].join(' · ');
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: '#${l.laptopNumber}',
                              title: l.model,
                              spec: l.cpu.isNotEmpty ? l.cpu : memParts,
                              secondarySpec: l.cpu.isNotEmpty ? memParts : null,
                              footer: l.user.isNotEmpty ? l.user : 'Unassigned',
                              statusDotColor: _conditionDot(p, l.condition),
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(l.id!)
                                  : () => _showDetail(l),
                              onLongPress: () => _toggleSelection(l.id!),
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
                tooltip: 'Add laptop',
              ),
            )
          : null,
    );
  }
}
