import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../database/database_helper.dart';
import '../../models/email_account.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../home_screen.dart' show HomeShellScope;
import 'email_form_screen.dart';

class EmailsScreen extends StatefulWidget {
  final int? initialItemId;
  final int? focusRequestToken;
  const EmailsScreen({
    super.key,
    this.initialItemId,
    this.focusRequestToken,
  });

  @override
  State<EmailsScreen> createState() => _EmailsScreenState();
}

class _EmailsScreenState extends State<EmailsScreen> {
  Timer? _debounce;
  final _db = DatabaseHelper();
  final _search = TextEditingController();
  List<EmailAccount> _all = [];
  List<EmailAccount> _filtered = [];
  bool _loading = true;
  bool _handledInitial = false;
  int? _lastHandledToken;
  final Set<int> _selectedIds = {};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final cached = _db.cachedEmailAccounts;
    if (cached != null) {
      _all = cached;
      _filtered = List.from(cached);
      _loading = false;
    }
    _db.addListener(_onDbChanged);
    _load(showLoader: _loading);
    _search.addListener(() {
      if (_debounce?.isActive ?? false) {
        _debounce!.cancel();
      }
      _debounce = Timer(const Duration(milliseconds: 250), _filter);
    });
  }

  @override
  void dispose() {
    _db.removeListener(_onDbChanged);
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onDbChanged() {
    if (mounted) {
      _load(showLoader: false);
    }
  }

  Future<void> _load({bool showLoader = true}) async {
    if (showLoader && _all.isEmpty) {
      setState(() => _loading = true);
    }
    _all = await _db.getEmailAccounts();
    _filter();
    if (mounted) {
      setState(() => _loading = false);
      _tryOpenInitialItem();
    }
  }

  @override
  void didUpdateWidget(EmailsScreen oldWidget) {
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
    final match = _all.where((e) => e.id == targetId).firstOrNull;
    if (match != null) {
      _handledInitial = true;
      _lastHandledToken = widget.focusRequestToken;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showDetail(match);
        }
      });
    }
  }

  void _filter() {
    final q = _search.text.toLowerCase().trim();
    setState(() {
      _filtered = q.isEmpty
          ? List.from(_all)
          : _all
              .where((e) =>
                  e.email.toLowerCase().contains(q) ||
                  e.employeeName.toLowerCase().contains(q))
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
      title: 'Delete Emails',
      message: 'Delete ${_selectedIds.length} email account(s)?',
    );
    if (!ok || !mounted) {
      return;
    }
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await _db.deleteEmailAccount(id);
    }
    if (!mounted) {
      return;
    }
    showSnack(context, '$count email account(s) deleted');
    setState(() => _selectedIds.clear());
    _load();
  }

  Future<void> _openForm([EmailAccount? acc]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EmailFormScreen(account: acc)),
    );
    if (ok == true && mounted) {
      _load();
    }
  }

  Future<void> _delete(EmailAccount acc) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Email Account',
      message: 'Delete credentials for "${acc.email}"?',
    );
    if (!ok || !mounted) {
      return;
    }
    await _db.deleteEmailAccount(acc.id!);
    if (!mounted) {
      return;
    }
    showSnack(context, 'Email account deleted');
    _load();
  }

  String _domainTag(String email) {
    final parts = email.split('@');
    return parts.length > 1 ? '@${parts.last}' : 'MAIL';
  }

  void _showDetail(EmailAccount acc) {
    showTechnicalInspectorSheet(
      context: context,
      tag: _domainTag(acc.email),
      title: acc.email,
      subtitle:
          acc.employeeName.isNotEmpty ? acc.employeeName : 'Unassigned',
      rows: [
        TechnicalSpecRow(
          label: 'Email',
          value: acc.email,
          monospace: true,
          copyable: false,
        ),
        TechnicalSpecRow(
          label: 'Assigned User',
          value: acc.employeeName.isNotEmpty ? acc.employeeName : 'Unassigned',
          copyable: false,
        ),
        if (acc.password.isNotEmpty)
          TechnicalSecretRow(
            label: 'Password',
            secret: acc.password,
            initiallyRevealed: true,
            showActions: false,
          ),
      ],
      actions: [
        TechnicalInspectorAction(
          label: 'Copy Email',
          icon: Icons.copy_rounded,
          onPressed: () {
            Clipboard.setData(ClipboardData(text: acc.email));
            Navigator.pop(context);
            showSnack(context, 'Email copied');
          },
        ),
        if (acc.password.isNotEmpty)
          TechnicalInspectorAction(
            label: 'Copy Password',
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
            _delete(acc);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final shellInset = HomeShellScope.of(context);
    final isEmbedded = shellInset > 0;

    return Scaffold(
      appBar: TechnicalAppBar(
        automaticallyImplyLeading: !isEmbedded,
        titleSpacing: isEmbedded ? 16 : null,
        title: 'Corporate emails',
        subtitle: '${_all.length} registered accounts',
      ),
      body: Column(
        children: [
          TechnicalSearchSelectionBar(
            controller: _search,
            hint: 'Search email address or employee...',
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
                        icon: Icons.mail_outline_rounded,
                        title: _search.text.isEmpty
                            ? 'No email accounts'
                            : 'No results',
                        subtitle: _search.text.isEmpty
                            ? 'Store corporate email accounts safely offline'
                            : 'Try searching with different terms',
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
                          childAspectRatio: 1.06,
                        ),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final acc = _filtered[i];
                          final isSelected = _selectedIds.contains(acc.id);
                          final localPart = acc.email.split('@').first;
                          return SlideInAndFade(
                            index: i,
                            child: TechnicalGridCard(
                              tag: _domainTag(acc.email),
                              title: localPart,
                              spec: acc.email,
                              footer: acc.employeeName.isNotEmpty
                                  ? acc.employeeName
                                  : 'Unassigned',
                              footerTrailing: (!_isSelectionMode &&
                                      acc.password.isNotEmpty)
                                  ? GestureDetector(
                                      onTap: () => copySensitiveToClipboard(
                                        context,
                                        acc.password,
                                        'Password',
                                      ),
                                      child: Icon(
                                        Icons.key_rounded,
                                        size: 14,
                                        color: p.textMuted,
                                      ),
                                    )
                                  : null,
                              selected: isSelected,
                              selectionMode: _isSelectionMode,
                              onTap: _isSelectionMode
                                  ? () => _toggleSelection(acc.id!)
                                  : () => _showDetail(acc),
                              onLongPress: () => _toggleSelection(acc.id!),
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
                tooltip: 'Add email account',
              ),
            )
          : null,
    );
  }
}
