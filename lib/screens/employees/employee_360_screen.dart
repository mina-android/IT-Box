// lib/screens/employees/employee_360_screen.dart
import 'package:material_ui/material_ui.dart';
import '../../models/employee.dart';
import '../../models/laptop.dart';
import '../../models/borrow_log.dart';
import '../../models/email_account.dart';
import '../../models/log_entry.dart';
import '../../models/custody_document.dart';
import '../../models/vault_document.dart';
import '../../database/database_helper.dart';
import '../../services/custody_pdf_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../documents_vault/document_viewer_screen.dart';

class Employee360Screen extends StatefulWidget {
  final Employee employee;
  const Employee360Screen({super.key, required this.employee});

  @override
  State<Employee360Screen> createState() => _Employee360ScreenState();
}

class _Employee360ScreenState extends State<Employee360Screen> {
  final DatabaseHelper _db = DatabaseHelper();
  bool _loading = true;

  List<Laptop> _laptops = [];
  List<BorrowLog> _borrows = [];
  List<EmailAccount> _emails = [];
  List<LogEntry> _tickets = [];
  List<CustodyDocument> _custodyDocs = [];
  List<VaultDocument> _vaultDocs = [];

  @override
  void initState() {
    super.initState();
    _loadDossier();
  }

  Future<void> _loadDossier() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _db.getLaptops(),
      _db.getBorrowLogs(),
      _db.getEmailAccounts(),
      _db.getLogEntries(),
      _db.getCustodyDocuments(),
      _db.getVaultDocuments(),
    ]);

    final allLaptops = results[0] as List<Laptop>;
    final allBorrows = results[1] as List<BorrowLog>;
    final allEmails = results[2] as List<EmailAccount>;
    final allTickets = results[3] as List<LogEntry>;
    final allCustody = results[4] as List<CustodyDocument>;
    final allVault = results[5] as List<VaultDocument>;

    final empName = widget.employee.name.toLowerCase();

    _laptops = allLaptops.where((l) => l.user.toLowerCase() == empName).toList();
    _borrows = allBorrows
        .where((b) =>
            !b.isReturned &&
            (b.employeeId == widget.employee.id ||
                b.employeeName.toLowerCase() == empName))
        .toList();
    _emails = allEmails
        .where((e) =>
            e.employeeId == widget.employee.id ||
            e.employeeName.toLowerCase() == empName)
        .toList();
    _tickets = allTickets
        .where((t) =>
            t.employeeId == widget.employee.id ||
            t.employeeName.toLowerCase() == empName)
        .toList();
    _custodyDocs = allCustody
        .where((c) => c.employeeName.toLowerCase() == empName)
        .toList();
    _vaultDocs = allVault
        .where((v) => v.linkedEmployeeName.toLowerCase() == empName)
        .toList();

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  void _startOffboardingChecklist() {
    final checklist = <String, bool>{};

    for (final l in _laptops) {
      checklist['Recover Laptop (${l.model} #${l.laptopNumber})'] = false;
    }
    for (final b in _borrows) {
      checklist['Return Borrowed Gear (${b.deviceName} #${b.deviceNumber})'] =
          false;
    }
    for (final e in _emails) {
      checklist['Revoke / Reset Email (${e.email})'] = false;
    }
    checklist['Revoke Building Keycards / Physical Badges'] = false;
    checklist['Sign Exit Clearance & Handover Form'] = false;

    showTechnicalBottomSheet(
      context: context,
      title: 'Offboarding',
      subtitle: widget.employee.name,
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          final p = TechnicalPalette.of(ctx);
          final allDone = checklist.values.every((v) => v);
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Complete all recovery tasks to finalize exit clearance.',
                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                ),
                Divider(height: 20, color: p.hairline),
                ...checklist.keys.map((task) {
                  return CheckboxListTile(
                    title: Text(
                      task,
                      style: TextStyle(fontSize: 13.5, color: p.textPrimary),
                    ),
                    value: checklist[task],
                    onChanged: (v) {
                      setSheetState(() => checklist[task] = v ?? false);
                    },
                    contentPadding: EdgeInsets.zero,
                  );
                }),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: allDone
                        ? () async {
                            await _db.logAuditActivity(
                              'OFFBOARD',
                              'Employee',
                              entityId: widget.employee.id,
                              description:
                                  'Completed full offboarding checklist for ${widget.employee.name}',
                            );
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                            }
                            if (mounted) {
                              showSnack(
                                context,
                                'Offboarding clearance verified and archived',
                              );
                            }
                          }
                        : null,
                    child: Text(
                      allDone
                          ? 'Finalize offboarding clearance'
                          : 'Complete all tasks above',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _startOnboardingChecklist() {
    final checklist = <String, bool>{
      'Issue Workstation / Computing Hardware': _laptops.isNotEmpty,
      'Setup Corporate Email Account': _emails.isNotEmpty,
      'Grant Wi-Fi & Internal Network Credentials': false,
      'Issue Physical Building Keycard / Badge': false,
      'Sign IT Equipment & Security Policy': false,
    };

    showTechnicalBottomSheet(
      context: context,
      title: 'Onboarding',
      subtitle: widget.employee.name,
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          final p = TechnicalPalette.of(ctx);
          final allDone = checklist.values.every((v) => v);
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verify onboarding prerequisites to record employee entry in audit trail.',
                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                ),
                Divider(height: 20, color: p.hairline),
                ...checklist.keys.map((task) {
                  return CheckboxListTile(
                    title: Text(
                      task,
                      style: TextStyle(fontSize: 13.5, color: p.textPrimary),
                    ),
                    value: checklist[task],
                    onChanged: (v) {
                      setSheetState(() => checklist[task] = v ?? false);
                    },
                    contentPadding: EdgeInsets.zero,
                  );
                }),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: allDone
                        ? () async {
                            await _db.logAuditActivity(
                              'ONBOARD',
                              'Employee',
                              entityId: widget.employee.id,
                              description:
                                  'Completed full onboarding verification for ${widget.employee.name}',
                            );
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                            }
                            if (mounted) {
                              showSnack(
                                context,
                                'Employee onboarding recorded in audit trail',
                              );
                            }
                          }
                        : null,
                    child: Text(
                      allDone
                          ? 'Log & finalize onboarding'
                          : 'Complete all checklist items',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    return Scaffold(
      appBar: TechnicalAppBar(
        title: widget.employee.name,
        subtitle: '360° dossier',
        actions: [
          TechnicalIconButton(
            icon: Icons.person_add_alt_1_outlined,
            iconColor: p.positive,
            tooltip: 'Onboard employee',
            onPressed: _startOnboardingChecklist,
          ),
          TechnicalIconButton(
            icon: Icons.exit_to_app_rounded,
            iconColor: p.negative,
            tooltip: 'Offboarding exit checklist',
            onPressed: _startOffboardingChecklist,
          ),
        ],
      ),
      body: _loading
          ? const ShimmerListLoader()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TechnicalSectionCard(
                    title: 'Employee dossier',
                    children: [
                      TechnicalSpecRow(
                        label: 'Name',
                        value: widget.employee.name,
                        copyable: true,
                      ),
                      TechnicalSpecRow(
                        label: 'Phone',
                        value: widget.employee.phoneNumber.isNotEmpty
                            ? widget.employee.phoneNumber
                            : 'Not registered',
                        monospace: widget.employee.phoneNumber.isNotEmpty,
                        copyable: widget.employee.phoneNumber.isNotEmpty,
                      ),
                    ],
                  ),
                  TechnicalSectionCard(
                    title: 'Assigned laptops (${_laptops.length})',
                    showDividers: true,
                    children: _laptops.isEmpty
                        ? [
                            Text(
                              'No laptop currently assigned',
                              style: TextStyle(fontSize: 13, color: p.textMuted),
                            ),
                          ]
                        : _laptops
                            .map((l) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: const IconBox(
                                    icon: Icons.laptop_mac_rounded,
                                    size: 34,
                                  ),
                                  title: Text(
                                    '${l.model} (#${l.laptopNumber})',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${l.cpu} · ${l.ram} · ${l.storage}',
                                    style: credentialFont(
                                      fontSize: 11.5,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ))
                            .toList(),
                  ),
                  TechnicalSectionCard(
                    title: 'Active borrows (${_borrows.length})',
                    showDividers: true,
                    children: _borrows.isEmpty
                        ? [
                            Text(
                              'No active gear borrows',
                              style: TextStyle(fontSize: 13, color: p.textMuted),
                            ),
                          ]
                        : _borrows
                            .map((b) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: const IconBox(
                                    icon: Icons.swap_horiz_rounded,
                                    size: 34,
                                  ),
                                  title: Text(
                                    '${b.deviceName} (#${b.deviceNumber})',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Due ${b.dueDate ?? "N/A"} · Out ${b.outDate}',
                                    style: credentialFont(
                                      fontSize: 11.5,
                                      color: b.isOverdue()
                                          ? p.negative
                                          : p.textMuted,
                                    ),
                                  ),
                                ))
                            .toList(),
                  ),
                  TechnicalSectionCard(
                    title: 'Corporate emails (${_emails.length})',
                    showDividers: true,
                    children: _emails.isEmpty
                        ? [
                            Text(
                              'No email accounts assigned',
                              style: TextStyle(fontSize: 13, color: p.textMuted),
                            ),
                          ]
                        : _emails
                            .map((e) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: const IconBox(
                                    icon: Icons.alternate_email_rounded,
                                    size: 34,
                                  ),
                                  title: Text(
                                    e.email,
                                    style: credentialFont(
                                      fontSize: 13,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Password stored in vault',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ))
                            .toList(),
                  ),
                  TechnicalSectionCard(
                    title: 'Custody documents (${_custodyDocs.length})',
                    showDividers: true,
                    children: _custodyDocs.isEmpty
                        ? [
                            Text(
                              'No custody documents recorded',
                              style: TextStyle(fontSize: 13, color: p.textMuted),
                            ),
                          ]
                        : _custodyDocs
                            .map((c) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: const IconBox(
                                    icon: Icons.assignment_turned_in_outlined,
                                    size: 34,
                                  ),
                                  title: Text(
                                    c.documentNumber,
                                    style: credentialFont(
                                      fontSize: 13,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${c.handoverDate} · ${c.items.map((i) => i.deviceName).join(', ')}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.textMuted,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: p.textMuted,
                                  ),
                                  onTap: () async {
                                    final nav = Navigator.of(context);
                                    final file = await CustodyPdfService
                                        .ensureCustodyPdfFile(c);
                                    if (!mounted) {
                                      return;
                                    }
                                    nav.push(
                                      MaterialPageRoute(
                                        builder: (_) => DocumentViewerScreen(
                                          title:
                                              '${c.documentNumber} · ${c.employeeName}',
                                          filePath: file.path,
                                          isPdf: true,
                                        ),
                                      ),
                                    );
                                  },
                                ))
                            .toList(),
                  ),
                  TechnicalSectionCard(
                    title: 'Vault documents (${_vaultDocs.length})',
                    showDividers: true,
                    children: _vaultDocs.isEmpty
                        ? [
                            Text(
                              'No vault documents linked',
                              style: TextStyle(fontSize: 13, color: p.textMuted),
                            ),
                          ]
                        : _vaultDocs
                            .map((v) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: IconBox(
                                    icon: v.isPdf
                                        ? Icons.picture_as_pdf_outlined
                                        : Icons.image_outlined,
                                    size: 34,
                                  ),
                                  title: Text(
                                    v.title,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${v.category} · ${v.formattedSize}',
                                    style: credentialFont(
                                      fontSize: 11.5,
                                      color: p.textMuted,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: p.textMuted,
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => DocumentViewerScreen(
                                          title: v.title,
                                          filePath: v.filePath,
                                          isPdf: v.isPdf,
                                        ),
                                      ),
                                    );
                                  },
                                ))
                            .toList(),
                  ),
                  TechnicalSectionCard(
                    title: 'Support tickets (${_tickets.length})',
                    showDividers: true,
                    children: _tickets.isEmpty
                        ? [
                            Text(
                              'No support logs filed',
                              style: TextStyle(fontSize: 13, color: p.textMuted),
                            ),
                          ]
                        : _tickets
                            .map((t) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: t.state == 'Open'
                                          ? p.caution
                                          : p.positive,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  title: Text(
                                    t.problem,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${t.date} · ${t.priority} · ${t.state}',
                                    style: credentialFont(
                                      fontSize: 11.5,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ))
                            .toList(),
                  ),
                ],
              ),
            ),
    );
  }
}
