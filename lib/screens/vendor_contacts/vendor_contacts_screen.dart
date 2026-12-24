// lib/screens/vendor_contacts/vendor_contacts_screen.dart
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../database/database_helper.dart';
import '../../models/vendor_contact.dart';
import '../../utils/haptics.dart';
import '../../widgets/common_widgets.dart';
import 'vendor_contact_form_screen.dart';

class VendorContactsScreen extends StatefulWidget {
  final int? initialItemId;
  const VendorContactsScreen({super.key, this.initialItemId});

  @override
  State<VendorContactsScreen> createState() => _VendorContactsScreenState();
}

class _VendorContactsScreenState extends State<VendorContactsScreen> {
  final _db = DatabaseHelper();
  late final Listenable _tablesListenable;
  final _searchCtrl = TextEditingController();

  List<VendorContact> _all = [];
  List<VendorContact> _filtered = [];
  String _selectedType = 'All';
  bool _loading = true;
  bool _handledInitial = false;
  final Set<int> _selectedIds = <int>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  static const List<String> _filterTypes = [
    'All',
    'ISP',
    'Vendor',
    'Hardware',
    'Domain/Registrar',
    'Cloud/SaaS',
    'Internal',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedVendorContacts;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _tablesListenable = _db.tables(['vendor_contacts']);
    _tablesListenable.addListener(_onTablesChanged);
    _searchCtrl.addListener(_applyFilters);
    _load();
  }

  @override
  void dispose() {
    _tablesListenable.removeListener(_onTablesChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onTablesChanged() {
    if (mounted) {
      _load();
    }
  }

  Future<void> _load() async {
    final list = await _db.getVendorContacts();
    if (!mounted) {
      return;
    }
    setState(() {
      _all = list;
      _loading = false;
      _applyFilters();
    });
    if (!_handledInitial && widget.initialItemId != null) {
      final match =
          list.where((c) => c.id == widget.initialItemId).firstOrNull;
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

  void _applyFilters() {
    final query = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      _filtered = _all.where((c) {
        final matchesType =
            _selectedType == 'All' || c.contactType == _selectedType;
        if (!matchesType) {
          return false;
        }
        if (query.isEmpty) {
          return true;
        }
        return c.name.toLowerCase().contains(query) ||
            c.company.toLowerCase().contains(query) ||
            c.role.toLowerCase().contains(query) ||
            c.accountNumber.toLowerCase().contains(query) ||
            c.phoneNumber.toLowerCase().contains(query) ||
            c.email.toLowerCase().contains(query);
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

  Future<void> _bulkDelete() async {
    final count = _selectedIds.length;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Contacts',
      message: 'Are you sure you want to delete $count contact(s)?',
    );
    if (!confirmed || !mounted) {
      return;
    }
    for (final id in _selectedIds) {
      await _db.deleteVendorContact(id);
    }
    if (!mounted) {
      return;
    }
    setState(() => _selectedIds.clear());
    showSnack(context, '$count contact(s) deleted');
    _load();
  }

  Future<void> _openForm([VendorContact? contact]) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => VendorContactFormScreen(contact: contact),
      ),
    );
    if (result == true && mounted) {
      _load();
    }
  }

  Future<void> _launchUrlStr(String urlStr) async {
    var formatted = urlStr.trim();
    if (!formatted.startsWith('http://') && !formatted.startsWith('https://')) {
      formatted = 'https://$formatted';
    }
    final uri = Uri.tryParse(formatted);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showDetail(VendorContact c) {
    final subtitle = [c.company, c.role].where((s) => s.isNotEmpty).join(' · ');
    showTechnicalInspectorSheet(
      context: context,
      tag: c.contactType,
      title: c.name,
      subtitle: subtitle.isNotEmpty ? subtitle : null,
      statusLabel: c.slaTier.isNotEmpty ? 'SLA: ${c.slaTier}' : null,
      rows: [
        TechnicalSpecRow(label: 'Company', value: c.company),
        TechnicalSpecRow(label: 'Role', value: c.role),
        TechnicalSpecRow(label: 'SLA Tier', value: c.slaTier),
        TechnicalSpecRow(label: 'Account / CID', value: c.accountNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Phone', value: c.phoneNumber, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Email', value: c.email, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Portal URL', value: c.portalUrl, monospace: true, copyable: true),
        TechnicalSpecRow(label: 'Notes', value: c.notes),
      ],
      actions: [
        if (c.phoneNumber.isNotEmpty)
          TechnicalInspectorAction(
            label: 'Call',
            icon: Icons.phone_outlined,
            isPrimary: true,
            onPressed: () {
              Navigator.pop(context);
              launchUrl(Uri(scheme: 'tel', path: c.phoneNumber));
            },
          ),
        if (c.email.isNotEmpty)
          TechnicalInspectorAction(
            label: 'Email',
            icon: Icons.email_outlined,
            onPressed: () {
              Navigator.pop(context);
              launchUrl(Uri(scheme: 'mailto', path: c.email));
            },
          ),
        if (c.portalUrl.isNotEmpty)
          TechnicalInspectorAction(
            label: 'Portal',
            icon: Icons.open_in_new_rounded,
            onPressed: () {
              Navigator.pop(context);
              _launchUrlStr(c.portalUrl);
            },
          ),
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: c.phoneNumber.isEmpty,
          onPressed: () {
            Navigator.pop(context);
            _openForm(c);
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
              title: 'Delete Contact',
              message: 'Delete "${c.name}" from runbook contacts?',
            );
            if (ok && c.id != null) {
              await _db.deleteVendorContact(c.id!);
              if (mounted) {
                showSnack(context, 'Contact deleted');
                _load();
              }
            }
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Vendor runbook',
        subtitle: '${_all.length} saved support contacts',
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : SmoothExitFab(
              child: TechnicalFab(
                onPressed: () => _openForm(),
                tooltip: 'Add contact',
                icon: Icons.person_add_outlined,
              ),
            ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _searchCtrl,
            hint: 'Search vendor, ISP, company, CID...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: _filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  _filtered.where((c) => c.id != null).map((c) => c.id!),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
          ),
          TechnicalFilterBar(
            children: _filterTypes.map((type) {
              return TechnicalFilterPill(
                label: type,
                selected: _selectedType == type,
                onTap: () {
                  setState(() {
                    _selectedType = type;
                    _applyFilters();
                  });
                },
              );
            }).toList(),
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : _filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.contact_phone_outlined,
                        title: _all.isEmpty
                            ? 'No runbook contacts'
                            : 'No matching contacts',
                        subtitle: _all.isEmpty
                            ? 'Tap + to add ISP, hardware, or software vendor contacts'
                            : 'No contacts match your current search or filter',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.06,
                        ),
                        itemCount: _filtered.length,
                        itemBuilder: (ctx, i) {
                          final c = _filtered[i];
                          final isSelected = _selectedIds.contains(c.id);
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: c.contactType,
                              title: c.name,
                              spec: c.phoneNumber.isNotEmpty
                                  ? c.phoneNumber
                                  : c.accountNumber,
                              footer: c.company.isNotEmpty
                                  ? c.company
                                  : (c.slaTier.isNotEmpty
                                      ? 'SLA ${c.slaTier}'
                                      : c.role),
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(c.id!)
                                  : () => _showDetail(c),
                              onLongPress: () => _toggleSelection(c.id!),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
