// lib/screens/accounts_passwords/accounts_passwords_screen.dart
import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../models/account_password.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'account_password_form_screen.dart';

class AccountsPasswordsScreen extends StatefulWidget {
  final int? initialItemId;
  const AccountsPasswordsScreen({super.key, this.initialItemId});

  @override
  State<AccountsPasswordsScreen> createState() =>
      _AccountsPasswordsScreenState();
}

class _AccountsPasswordsScreenState extends State<AccountsPasswordsScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loading = true;
  bool _handledInitial = false;
  List<AccountPassword> _accounts = [];
  final Set<int> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedAccountPasswords;
    if (cached != null) {
      _accounts = cached;
      _loading = false;
    }
    _searchCtrl.addListener(_onSearchChanged);
    _loadAccounts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  Future<void> _loadAccounts() async {
    if (_accounts.isEmpty) {
      setState(() => _loading = true);
    }
    final items = await _db.getAccountPasswords();
    if (mounted) {
      setState(() {
        _accounts = items;
        _loading = false;
      });
      if (!_handledInitial && widget.initialItemId != null) {
        final match =
            items.where((a) => a.id == widget.initialItemId).firstOrNull;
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
  }

  List<AccountPassword> get _filtered {
    final q = _searchCtrl.text.toLowerCase().trim();
    if (q.isEmpty) {
      return _accounts;
    }
    return _accounts.where((a) {
      return a.platform.toLowerCase().contains(q) ||
          a.emailUsername.toLowerCase().contains(q);
    }).toList();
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
      title: 'Delete Credentials',
      message: 'Delete ${_selectedIds.length} stored account(s)?',
      confirmText: 'Delete',
    );
    if (!ok || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteAccountPassword(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count account(s) removed');
    setState(() => _selectedIds.clear());
    _loadAccounts();
  }

  Future<void> _openForm([AccountPassword? existing]) async {
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AccountPasswordFormScreen(account: existing),
      ),
    );
    if (res == true && mounted) {
      _loadAccounts();
    }
  }

  Future<void> _deleteAccount(AccountPassword acc) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Account Credentials',
      message:
          'Delete credentials for "${acc.platform}" (${acc.emailUsername})? This action cannot be undone.',
      confirmText: 'Delete',
    );
    if (ok && acc.id != null) {
      await _db.deleteAccountPassword(acc.id!);
      if (mounted) {
        _loadAccounts();
        showSnack(context, 'Account credentials removed');
      }
    }
  }

  void _showDetail(AccountPassword acc) {
    showTechnicalInspectorSheet(
      context: context,
      tag: 'VAULT',
      title: acc.platform,
      subtitle: acc.emailUsername,
      rows: [
        TechnicalSpecRow(label: 'Platform', value: acc.platform),
        TechnicalSpecRow(
          label: 'Username',
          value: acc.emailUsername,
          monospace: true,
          copyable: true,
        ),
        if (acc.password.isNotEmpty)
          TechnicalSecretRow(label: 'Password', secret: acc.password),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Copy Key',
          icon: Icons.key_rounded,
          onPressed: () {
            Navigator.pop(context);
            copySensitiveToClipboard(context, acc.password, 'Password');
          },
        ),
        TechnicalInspectorAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          isPrimary: true,
          onPressed: () {
            Navigator.pop(context);
            _openForm(acc);
          },
        ),
        TechnicalInspectorAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onPressed: () {
            Navigator.pop(context);
            _deleteAccount(acc);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final filtered = _filtered;

    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Passwords vault',
        subtitle: '${_accounts.length} credentials stored offline',
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : SmoothExitFab(
              child: TechnicalFab(
                onPressed: () => _openForm(),
                tooltip: 'Add account',
              ),
            ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _searchCtrl,
            hint: 'Search platform, email, or username...',
            selectionActive: _isSelectionMode,
            selectedCount: _selectedIds.length,
            totalCount: filtered.length,
            onClearSelection: () => setState(() => _selectedIds.clear()),
            onDeleteSelected: _bulkDelete,
            onSelectAll: () {
              setState(() {
                _selectedIds.addAll(
                  filtered.where((a) => a.id != null).map((a) => a.id!),
                );
              });
            },
            onDeselectAll: () => setState(() => _selectedIds.clear()),
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.vpn_key_off_outlined,
                        title: _searchCtrl.text.isEmpty
                            ? 'No accounts stored yet'
                            : 'No matching accounts',
                        subtitle: _searchCtrl.text.isEmpty
                            ? 'Tap + to save platform logins and passwords'
                            : 'No accounts match "${_searchCtrl.text}"',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.08,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, i) {
                          final acc = filtered[i];
                          final isSelected = _selectedIds.contains(acc.id);
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: 'LOGIN',
                              title: acc.platform,
                              spec: acc.emailUsername,
                              footer: '••••••••',
                              footerTrailing: (!_isSelectionMode &&
                                      acc.password.isNotEmpty)
                                  ? GestureDetector(
                                      onTap: () => copySensitiveToClipboard(
                                        context,
                                        acc.password,
                                        'Password',
                                      ),
                                      child: Icon(
                                        Icons.copy_rounded,
                                        size: 14,
                                        color: p.textMuted,
                                      ),
                                    )
                                  : null,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () {
                                      if (acc.id != null) {
                                        _toggleSelection(acc.id!);
                                      }
                                    }
                                  : () => _showDetail(acc),
                              onLongPress: () {
                                if (acc.id != null) {
                                  _toggleSelection(acc.id!);
                                }
                              },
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
