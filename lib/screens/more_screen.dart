// lib/screens/more_screen.dart
import 'package:material_ui/material_ui.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';
import 'home_screen.dart' show HomeShellScope;
import 'custody_documents/custody_documents_screen.dart';
import 'documents_vault/documents_vault_screen.dart';
import 'employees/employees_screen.dart';
import 'bills/bills_screen.dart';
import 'subscriptions/subscriptions_screen.dart';
import 'expenses/expenses_screen.dart';
import 'settings/settings_screen.dart';
import 'settings/label_export_screen.dart';
import 'settings/data_hub_screen.dart';
import 'network_tools/network_scanner_screen.dart';
import 'network_tools/cidr_calculator_screen.dart';
import 'network_tools/static_ip_list_screen.dart';
import 'network_tools/switch_patch_matrix_screen.dart';
import 'barcode_scanner/barcode_scanner_screen.dart';
import 'audit_trail/activity_feed_screen.dart';
import 'wifi_networks/wifi_networks_screen.dart';
import 'accounts_passwords/accounts_passwords_screen.dart';
import 'vendor_contacts/vendor_contacts_screen.dart';
import 'network_tools/unit_converter_screen.dart';
import 'network_tools/diagnostics/network_diagnostics_screen.dart';
import 'maintenance/maintenance_calendar_screen.dart';
import '../widgets/common_widgets.dart';

class _MoreItem {
  final IconData icon;
  final String label;
  final String sub;
  final Widget screen;

  const _MoreItem({
    required this.icon,
    required this.label,
    required this.sub,
    required this.screen,
  });
}

class _MoreSection {
  final String title;
  final List<_MoreItem> items;

  const _MoreSection({
    required this.title,
    required this.items,
  });
}

class MoreScreen extends StatelessWidget {
  final ThemeService themeService;
  const MoreScreen({super.key, required this.themeService});

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final bottomInset = HomeShellScope.of(context);

    final sections = [
      const _MoreSection(
        title: 'Management & directory',
        items: [
          _MoreItem(
            icon: Icons.people_outline_rounded,
            label: 'Employees',
            sub: 'Profiles & 360°',
            screen: EmployeesScreen(),
          ),
          _MoreItem(
            icon: Icons.payments_outlined,
            label: 'Expenses',
            sub: 'Ledger & receipts',
            screen: ExpensesScreen(),
          ),
          _MoreItem(
            icon: Icons.subscriptions_outlined,
            label: 'Subscriptions',
            sub: 'Licenses & renewals',
            screen: SubscriptionsScreen(),
          ),
          _MoreItem(
            icon: Icons.receipt_long_outlined,
            label: 'Recurring bills',
            sub: 'Internet & power',
            screen: BillsScreen(),
          ),
          _MoreItem(
            icon: Icons.vpn_key_outlined,
            label: 'Passwords vault',
            sub: 'Platform logins',
            screen: AccountsPasswordsScreen(),
          ),
          _MoreItem(
            icon: Icons.assignment_turned_in_outlined,
            label: 'Custody slips',
            sub: 'Signed handovers',
            screen: CustodyDocumentsScreen(),
          ),
          _MoreItem(
            icon: Icons.document_scanner_outlined,
            label: 'Documents vault',
            sub: 'Scanned PDFs',
            screen: DocumentsVaultScreen(),
          ),
          _MoreItem(
            icon: Icons.support_agent_outlined,
            label: 'Vendors',
            sub: 'Support & SLAs',
            screen: VendorContactsScreen(),
          ),
          _MoreItem(
            icon: Icons.calendar_month_outlined,
            label: 'Maintenance',
            sub: 'Service calendar',
            screen: MaintenanceCalendarScreen(),
          ),
        ],
      ),
      const _MoreSection(
        title: 'Network & sysadmin',
        items: [
          _MoreItem(
            icon: Icons.radar_rounded,
            label: 'LAN scanner',
            sub: 'Subnet discovery',
            screen: NetworkScannerScreen(),
          ),
          _MoreItem(
            icon: Icons.troubleshoot_rounded,
            label: 'Diagnostics',
            sub: 'DNS, ports, speed',
            screen: NetworkDiagnosticsScreen(),
          ),
          _MoreItem(
            icon: Icons.grid_on_rounded,
            label: 'Patch matrix',
            sub: 'Switch ports',
            screen: SwitchPatchMatrixScreen(),
          ),
          _MoreItem(
            icon: Icons.lan_outlined,
            label: 'Static IPs',
            sub: 'IPAM registry',
            screen: StaticIpListScreen(),
          ),
          _MoreItem(
            icon: Icons.wifi_rounded,
            label: 'Wi-Fi vault',
            sub: 'SSIDs & keys',
            screen: WifiNetworksScreen(),
          ),
          _MoreItem(
            icon: Icons.calculate_outlined,
            label: 'CIDR calc',
            sub: 'Subnet sizing',
            screen: CidrCalculatorScreen(),
          ),
          _MoreItem(
            icon: Icons.swap_vert_rounded,
            label: 'Unit converter',
            sub: 'Speed, storage, RF',
            screen: UnitConverterScreen(),
          ),
          _MoreItem(
            icon: Icons.qr_code_scanner_rounded,
            label: 'Scan QR / tag',
            sub: 'Assets & custody',
            screen: BarcodeScannerScreen(),
          ),
        ],
      ),
      const _MoreSection(
        title: 'Tools & exports',
        items: [
          _MoreItem(
            icon: Icons.qr_code_2_rounded,
            label: 'Labels & QR',
            sub: 'Printable stickers',
            screen: LabelExportScreen(),
          ),
          _MoreItem(
            icon: Icons.cloud_sync_outlined,
            label: 'Data hub',
            sub: 'Backup & Excel',
            screen: DataHubScreen(),
          ),
          _MoreItem(
            icon: Icons.history_rounded,
            label: 'Audit trail',
            sub: 'Activity history',
            screen: ActivityFeedScreen(),
          ),
        ],
      ),
    ];

    return Scaffold(
      appBar: TechnicalAppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: 'Tools & directory',
        subtitle: 'IT operations suite',
        actions: [
          TechnicalIconButton(
            icon: Icons.settings_outlined,
            tooltip: 'Settings',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(themeService: themeService),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset),
        itemCount: sections.length,
        itemBuilder: (ctx, sIdx) {
          final section = sections[sIdx];
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: section.items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 2.35,
                  ),
                  itemBuilder: (_, i) {
                    final item = section.items[i];
                    return Material(
                      color: p.card,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          AppHaptics.tap(context, HapticStrength.selection);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => item.screen),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.hairline, width: 1),
                          ),
                          child: Row(
                            children: [
                              Icon(item.icon, size: 18, color: p.textSecondary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      item.sub,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
