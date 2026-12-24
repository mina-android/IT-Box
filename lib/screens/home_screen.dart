// lib/screens/home_screen.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../services/theme_service.dart';
import '../services/auto_backup_service.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';
import '../widgets/common_widgets.dart';
import 'dashboard/dashboard_screen.dart';
import 'inventory/inventory_screen.dart';
import 'activity_screen.dart';
import 'emails/emails_screen.dart';
import 'emails/email_form_screen.dart';
import 'more_screen.dart';
import 'barcode_scanner/barcode_scanner_screen.dart';
import 'borrowed/add_borrow_screen.dart';
import 'logs/log_form_screen.dart';
import 'employees/employee_form_screen.dart';
import 'expenses/expense_form_screen.dart';
import 'custody_documents/custody_document_form_screen.dart';
import 'documents_vault/documents_vault_screen.dart';
import 'laptops/laptop_form_screen.dart';
import 'network_devices/network_device_form_screen.dart';
import 'mifis/mifi_form_screen.dart';
import 'access_points/access_point_form_screen.dart';
import 'printers/printer_form_screen.dart';
import 'electronics/electronic_form_screen.dart';
import 'others/other_device_form_screen.dart';

class HomeScreen extends StatefulWidget {
  final ThemeService themeService;
  const HomeScreen({super.key, required this.themeService});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _idx = 0;
  int? _activityFocusItemId;
  int? _emailFocusItemId;
  int _focusRequestToken = 0;
  final Set<int> _visited = {0};

  final TextEditingController _dashboardSearchCtrl = TextEditingController();
  final FocusNode _dashboardSearchFocus = FocusNode();
  bool _dashboardSearchActive = false;
  final ValueNotifier<int> _inventoryCategory = ValueNotifier<int>(0);
  final ValueNotifier<int> _activitySubTab = ValueNotifier<int>(0);
  final ValueNotifier<bool> _embeddedSelectionActive = ValueNotifier<bool>(false);
  VoidCallback? _clearEmbeddedSelection;

  static const _inventoryLabels = [
    'Laptops',
    'Routers',
    'MiFis',
    'APs',
    'Printers',
    'Electronics',
    'Others',
  ];

  static const _activityLabels = [
    'Borrows',
    'Tickets',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dashboardSearchCtrl.dispose();
    _dashboardSearchFocus.dispose();
    _inventoryCategory.dispose();
    _activitySubTab.dispose();
    _embeddedSelectionActive.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AutoBackupService.runCatchUpIfNeeded();
      setState(() {});
    }
  }

  bool get _hasUpperSlot => _idx == 0 || _idx == 1 || _idx == 2;

  void _unfocus() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _openDashboardSearch() {
    setState(() => _dashboardSearchActive = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _dashboardSearchFocus.requestFocus();
      }
    });
  }

  void _closeDashboardSearch() {
    _unfocus();
    _dashboardSearchCtrl.clear();
    setState(() => _dashboardSearchActive = false);
  }

  void _openQuickCreateSheet() {
    _unfocus();
    final p = TechnicalPalette.of(context);
    final items = <({String label, IconData icon, Widget screen})>[
      (label: 'New borrow', icon: Icons.swap_horiz_rounded, screen: const AddBorrowScreen()),
      (label: 'Scan document', icon: Icons.document_scanner_rounded, screen: const DocumentsVaultScreen(autoStartScan: true)),
      (label: 'New custody slip', icon: Icons.assignment_turned_in_outlined, screen: const CustodyDocumentFormScreen()),
      (label: 'New ticket', icon: Icons.confirmation_number_outlined, screen: const LogFormScreen()),
      (label: 'New employee', icon: Icons.person_add_outlined, screen: const EmployeeFormScreen()),
      (label: 'New email account', icon: Icons.alternate_email_rounded, screen: const EmailFormScreen()),
      (label: 'New expense', icon: Icons.payments_outlined, screen: const ExpenseFormScreen()),
    ];

    showTechnicalBottomSheet(
      context: context,
      title: 'Quick create',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 2.75,
          ),
          itemBuilder: (_, i) {
            final item = items[i];
            return Material(
              color: p.raised,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => item.screen));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.hairline, width: 1),
                  ),
                  child: Row(
                    children: [
                      Icon(item.icon, size: 17, color: p.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _handleContextualPlus() {
    _unfocus();
    AppHaptics.tap(context, HapticStrength.light);
    if (_idx == 0 || _idx == 4) {
      _openQuickCreateSheet();
      return;
    }
    Widget screen;
    if (_idx == 1) {
      screen = switch (_inventoryCategory.value) {
        0 => const LaptopFormScreen(),
        1 => const NetworkDeviceFormScreen(),
        2 => const MiFiFormScreen(),
        3 => const AccessPointFormScreen(),
        4 => const PrinterFormScreen(),
        5 => const ElectronicFormScreen(),
        _ => const OtherDeviceFormScreen(),
      };
    } else if (_idx == 2) {
      screen = _activitySubTab.value == 0
          ? const AddBorrowScreen()
          : const LogFormScreen();
    } else {
      screen = const EmailFormScreen();
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget _buildUpperSlot() {
    if (_idx == 0) {
      if (_dashboardSearchActive) {
        return const SizedBox.shrink(key: ValueKey('upper_search_top'));
      }
      return TechnicalThumbSearchBar(
        key: const ValueKey('upper_search'),
        controller: _dashboardSearchCtrl,
        readOnly: true,
        hint: 'Search assets, serials, IPs',
        onTap: _openDashboardSearch,
        onScanTap: () {
          _unfocus();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
          );
        },
      );
    }
    if (_idx == 1) {
      return ValueListenableBuilder<int>(
        key: const ValueKey('upper_inv'),
        valueListenable: _inventoryCategory,
        builder: (_, active, __) => TechnicalBottomSlotBar(
          labels: _inventoryLabels,
          selectedIndex: active,
          scrollable: true,
          onChanged: (i) => _inventoryCategory.value = i,
        ),
      );
    }
    if (_idx == 2) {
      return ValueListenableBuilder<int>(
        key: const ValueKey('upper_act'),
        valueListenable: _activitySubTab,
        builder: (_, active, __) => TechnicalBottomSlotBar(
          labels: _activityLabels,
          selectedIndex: active,
          scrollable: false,
          onChanged: (i) => _activitySubTab.value = i,
        ),
      );
    }
    return const SizedBox.shrink(key: ValueKey('upper_none'));
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: p.isLight ? Brightness.dark : Brightness.light,
      statusBarBrightness: p.isLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: p.isLight ? Brightness.dark : Brightness.light,
    );

    final screens = [
      DashboardScreen(
        searchController: _dashboardSearchCtrl,
        searchFocusNode: _dashboardSearchFocus,
        searchActive: _dashboardSearchActive,
        onCloseSearch: _closeDashboardSearch,
        onSwitchTab: (i, {int subTab = 0, int? focusItemId}) {
          _unfocus();
          setState(() {
            _dashboardSearchActive = false;
            _idx = i;
            _visited.add(i);
            if (focusItemId != null) {
              _focusRequestToken++;
            }
            if (i == 1) {
              _inventoryCategory.value = subTab;
            } else if (i == 2) {
              _activitySubTab.value = subTab;
              _activityFocusItemId = focusItemId;
            } else if (i == 3) {
              _emailFocusItemId = focusItemId;
            }
          });
        },
        onOpenMore: () {
          _unfocus();
          setState(() {
            _dashboardSearchActive = false;
            _idx = 4;
            _visited.add(4);
          });
        },
      ),
      _visited.contains(1)
          ? InventoryScreen(categoryNotifier: _inventoryCategory)
          : const SizedBox.shrink(),
      _visited.contains(2)
          ? ActivityScreen(
              tabNotifier: _activitySubTab,
              focusItemId: _activityFocusItemId,
              focusRequestToken: _focusRequestToken,
            )
          : const SizedBox.shrink(),
      _visited.contains(3)
          ? EmailsScreen(
              initialItemId: _emailFocusItemId,
              focusRequestToken: _focusRequestToken,
            )
          : const SizedBox.shrink(),
      _visited.contains(4)
          ? MoreScreen(themeService: widget.themeService)
          : const SizedBox.shrink(),
    ];

    final navIcons = const [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (Icons.inventory_2_outlined, Icons.inventory_2_rounded, 'Inventory'),
      (Icons.explore_outlined, Icons.explore_rounded, 'Activity'),
      (Icons.alternate_email_rounded, Icons.mark_email_read_rounded, 'Emails'),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, 'More'),
    ];

    final bottomInset =
        (_hasUpperSlot && !(_idx == 0 && _dashboardSearchActive)) ? 148.0 : 92.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: ValueListenableBuilder<bool>(
        valueListenable: _embeddedSelectionActive,
        builder: (context, childSelActive, _) => PopScope(
          canPop: _idx == 0 &&
              !keyboardOpen &&
              !_dashboardSearchActive &&
              _dashboardSearchCtrl.text.isEmpty &&
              !childSelActive,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) {
              return;
            }
            if (keyboardOpen) {
              _unfocus();
              SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
              return;
            }
            if (childSelActive && _clearEmbeddedSelection != null) {
              _clearEmbeddedSelection!.call();
              return;
            }
            if (_idx == 0 &&
                (_dashboardSearchActive || _dashboardSearchCtrl.text.isNotEmpty)) {
              _closeDashboardSearch();
              return;
            }
            _unfocus();
            setState(() => _idx = 0);
          },
          child: Scaffold(
            extendBody: true,
            resizeToAvoidBottomInset: true,
            body: HomeShellScope(
              bottomInset: bottomInset,
              setSelectionState: (active, onClear) {
                if (_embeddedSelectionActive.value != active) {
                  _embeddedSelectionActive.value = active;
                }
                _clearEmbeddedSelection = active ? onClear : null;
              },
              child: FadeIndexedStack(index: _idx, children: screens),
            ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: kTechnicalMedium,
                    switchInCurve: kTechnicalCurve,
                    switchOutCurve: kTechnicalCurve,
                    transitionBuilder: (child, anim) => ClipRect(
                      child: SizeTransition(
                        sizeFactor: anim,
                        alignment: Alignment.bottomCenter,
                        child: child,
                      ),
                    ),
                    child: (keyboardOpen && _idx != 0)
                        ? const SizedBox.shrink(key: ValueKey('upper_kb_hidden'))
                        : Padding(
                            key: ValueKey('upper_wrap_$_idx'),
                            padding: EdgeInsets.only(bottom: _hasUpperSlot ? 8 : 0),
                            child: _buildUpperSlot(),
                          ),
                  ),
                  if (!keyboardOpen)
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 52,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: p.card,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: p.hairlineStrong, width: 1),
                              boxShadow: p.floatingShadow,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                for (int i = 0; i < navIcons.length; i++)
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        _unfocus();
                                        AppHaptics.tap(context, HapticStrength.selection);
                                        setState(() {
                                          if (_idx != i) {
                                            _embeddedSelectionActive.value = false;
                                            _clearEmbeddedSelection = null;
                                          }
                                          if (i != 0) {
                                            _dashboardSearchActive = false;
                                          }
                                          _idx = i;
                                          _visited.add(i);
                                        });
                                      },
                                      child: AnimatedContainer(
                                        duration: kTechnicalFast,
                                        curve: kTechnicalCurve,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: _idx == i ? p.raised : Colors.transparent,
                                          borderRadius: BorderRadius.circular(13),
                                          border: _idx == i
                                              ? Border.all(color: p.hairlineStrong, width: 1)
                                              : null,
                                        ),
                                        alignment: Alignment.center,
                                        child: Icon(
                                          _idx == i ? navIcons[i].$2 : navIcons[i].$1,
                                          size: 21,
                                          color: _idx == i ? p.textPrimary : p.textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: p.primaryFill,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: _handleContextualPlus,
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: p.floatingShadow,
                              ),
                              alignment: Alignment.center,
                              child: Icon(Icons.add_rounded, size: 24, color: p.primaryOnFill),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final Duration duration;

  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 220),
  });

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack> {
  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IndexedStack(index: widget.index, children: widget.children),
    );
  }
}

/// Provides the dynamic height reserved by the floating bottom dock so every
/// scrollable root tab & snackbar clears the 2-layer shell cleanly.
class HomeShellScope extends InheritedWidget {
  final double bottomInset;
  final void Function(bool active, VoidCallback? onClear)? setSelectionState;
  const HomeShellScope({
    super.key,
    required this.bottomInset,
    this.setSelectionState,
    required super.child,
  });

  static double of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<HomeShellScope>();
    return scope?.bottomInset ?? 0.0;
  }

  static HomeShellScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<HomeShellScope>();
  }

  @override
  bool updateShouldNotify(HomeShellScope oldWidget) =>
      bottomInset != oldWidget.bottomInset;
}
