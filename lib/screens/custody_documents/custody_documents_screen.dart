// lib/screens/custody_documents/custody_documents_screen.dart
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/custody_document.dart';
import '../../services/custody_pdf_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/haptics.dart';
import '../../widgets/common_widgets.dart';
import '../documents_vault/document_viewer_screen.dart';
import 'custody_document_form_screen.dart';

class CustodyDocumentsScreen extends StatefulWidget {
  final int? initialItemId;
  const CustodyDocumentsScreen({super.key, this.initialItemId});

  @override
  State<CustodyDocumentsScreen> createState() => _CustodyDocumentsScreenState();
}

class _CustodyDocumentsScreenState extends State<CustodyDocumentsScreen> {
  final _db = DatabaseHelper();
  final _searchCtrl = TextEditingController();
  StreamSubscription<List<CustodyDocument>>? _sub;

  List<CustodyDocument> _all = [];
  List<CustodyDocument> _filtered = [];
  String _sourceFilter = 'all';
  String _query = '';
  bool _loading = true;
  bool _isExporting = false;
  bool _handledInitial = false;

  final Set<int> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedCustodyDocuments;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _sub = _db.watchCustodyDocuments().listen((docs) {
      if (!mounted) {
        return;
      }
      final validIds =
          docs.where((d) => d.id != null).map((d) => d.id!).toSet();
      _selectedIds.removeWhere((id) => !validIds.contains(id));
      _all = docs;
      _loading = false;
      _applyFilter();
      if (!_handledInitial && widget.initialItemId != null) {
        final match =
            docs.where((d) => d.id == widget.initialItemId).firstOrNull;
        if (match != null) {
          _handledInitial = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _showDocActions(match);
            }
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyFilter() {
    final q = _query.trim().toLowerCase();
    setState(() {
      _filtered = _all.where((d) {
        if (_sourceFilter != 'all' && d.sourceType != _sourceFilter) {
          return false;
        }
        if (q.isEmpty) {
          return true;
        }
        return d.documentNumber.toLowerCase().contains(q) ||
            d.title.toLowerCase().contains(q) ||
            d.employeeName.toLowerCase().contains(q) ||
            d.items.any((it) =>
                it.deviceName.toLowerCase().contains(q) ||
                it.deviceNumber.toLowerCase().contains(q) ||
                it.serialNumber.toLowerCase().contains(q));
      }).toList();
    });
  }

  void _toggleSelection(int id) {
    AppHaptics.tap(context, HapticStrength.selection);
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _openCreateCustom() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CustodyDocumentFormScreen()),
    );
  }

  Future<void> _openViewer(CustodyDocument doc) async {
    final file = await CustodyPdfService.ensureCustodyPdfFile(doc);
    if (!mounted) {
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DocumentViewerScreen(
          title: '${doc.documentNumber} · ${doc.employeeName}',
          filePath: file.path,
          isPdf: true,
          emailRecipient: doc.employeeEmail,
          emailEmployeeName: doc.employeeName,
          emailDeviceLabel: doc.items.map((e) => e.deviceName).join(', '),
        ),
      ),
    );
  }

  Future<void> _bulkExportSelected() async {
    if (_selectedIds.isEmpty || _isExporting) {
      return;
    }
    setState(() => _isExporting = true);
    try {
      final selectedDocs = _all
          .where((d) => d.id != null && _selectedIds.contains(d.id!))
          .toList();
      final mergedPdf =
          await CustodyPdfService.generateBulkCustodyDocumentsPdf(selectedDocs);
      if (!mounted) {
        return;
      }
      setState(() => _selectedIds.clear());
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DocumentViewerScreen(
            title: 'Bulk Custody Export (${selectedDocs.length})',
            filePath: mergedPdf.path,
            isPdf: true,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Bulk export failed: $e', error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _deleteSelected() async {
    final count = _selectedIds.length;
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Custody Documents',
      message:
          'Permanently delete $count selected custody document${count == 1 ? '' : 's'}?',
      confirmText: 'Delete ($count)',
    );
    if (!ok || !mounted) {
      return;
    }
    final ids = _selectedIds.toList();
    setState(() => _selectedIds.clear());
    await _db.deleteCustodyDocumentsByIds(ids);
    if (mounted) {
      showSnack(
        context,
        'Deleted $count custody document${count == 1 ? '' : 's'}',
      );
    }
  }

  void _showDocActions(CustodyDocument doc) {
    final items = doc.items;
    showTechnicalInspectorSheet(
      context: context,
      tag: doc.sourceType.toUpperCase(),
      title: doc.title,
      subtitle: '${doc.documentNumber} · ${doc.employeeName}',
      rows: [
        TechnicalSpecRow(
          label: 'Document No.',
          value: doc.documentNumber,
          monospace: true,
          copyable: true,
        ),
        TechnicalSpecRow(label: 'Recipient', value: doc.employeeName),
        TechnicalSpecRow(label: 'Handover Date', value: doc.handoverDate, monospace: true),
        TechnicalSpecRow(label: 'Return Due', value: doc.dueDate, monospace: true),
        TechnicalSpecRow(
          label: 'Equipment',
          value: items.map((e) => '${e.deviceName} (${e.deviceNumber})').join('\n'),
        ),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'View PDF',
          icon: Icons.picture_as_pdf_rounded,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openViewer(doc);
          },
        ),
        TechnicalInspectorAction(
          label: 'Share',
          icon: Icons.share_rounded,
          onPressed: () async {
            Navigator.pop(context);
            final file = await CustodyPdfService.ensureCustodyPdfFile(doc);
            await CustodyPdfService.shareCustodyFile(
              file,
              doc.employeeName,
              doc.documentNumber,
            );
          },
        ),
        if (doc.sourceType == 'custom')
          TechnicalInspectorAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CustodyDocumentFormScreen(existing: doc),
                ),
              );
            },
          ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () async {
            Navigator.pop(context);
            final ok = await showConfirmDialog(
              context,
              title: 'Delete Document',
              message: 'Delete custody document ${doc.documentNumber}?',
              confirmText: 'Delete',
            );
            if (ok && doc.id != null) {
              await _db.deleteCustodyDocument(doc.id!);
              if (mounted) {
                showSnack(context, 'Custody document deleted');
              }
            }
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Custody slips',
        subtitle: '${_all.length} archived & custom receipts',
      ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _searchCtrl,
            hint: 'Search doc #, employee, device or tag...',
            onChanged: (v) {
              _query = v;
              _applyFilter();
            },
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _deleteSelected,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered.where((d) => d.id != null).map((d) => d.id!),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
            trailingActions: [
              IconButton(
                icon: _isExporting
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.textPrimary,
                        ),
                      )
                    : Icon(Icons.picture_as_pdf_rounded, size: 19, color: p.textPrimary),
                visualDensity: VisualDensity.compact,
                tooltip: 'Bulk PDF',
                onPressed: _isExporting ? null : _bulkExportSelected,
              ),
              const SizedBox(width: 4),
            ],
          ),
          TechnicalFilterBar(
            children: [
              for (final entry in const [
                ('all', 'All'),
                ('custom', 'Custom'),
                ('borrow', 'Borrowed'),
                ('laptop', 'Laptops'),
              ])
                TechnicalFilterPill(
                  label: entry.$2,
                  selected: _sourceFilter == entry.$1,
                  onTap: () {
                    setState(() => _sourceFilter = entry.$1);
                    _applyFilter();
                  },
                ),
            ],
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : _filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.assignment_turned_in_outlined,
                        title: 'No custody documents',
                        subtitle: _query.isNotEmpty || _sourceFilter != 'all'
                            ? 'No custody documents match your current filter'
                            : 'Create a custom custody receipt or generate one from Borrows or Laptops',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.04,
                        ),
                        itemCount: _filtered.length,
                        itemBuilder: (ctx, i) {
                          final doc = _filtered[i];
                          final id = doc.id ?? -1;
                          final isSelected = _selectedIds.contains(id);
                          final items = doc.items;
                          final primaryItem = items.isNotEmpty
                              ? items.first.deviceName
                              : 'Equipment';
                          final extraCount =
                              items.length > 1 ? ' +${items.length - 1}' : '';
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: doc.sourceType.toUpperCase(),
                              title: doc.employeeName,
                              spec: doc.documentNumber,
                              footer: '$primaryItem$extraCount',
                              footerTrailing: !_isSelectionMode
                                  ? GestureDetector(
                                      onTap: () => _openViewer(doc),
                                      child: Icon(
                                        Icons.picture_as_pdf_outlined,
                                        size: 14,
                                        color: p.textMuted,
                                      ),
                                    )
                                  : null,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: () {
                                if (_isSelectionMode && doc.id != null) {
                                  _toggleSelection(doc.id!);
                                } else {
                                  _showDocActions(doc);
                                }
                              },
                              onLongPress: doc.id != null
                                  ? () => _toggleSelection(doc.id!)
                                  : null,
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
                onPressed: _openCreateCustom,
                icon: Icons.note_add_outlined,
                tooltip: 'New custom custody slip',
              ),
            ),
    );
  }
}
