import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quick_actions/quick_actions.dart';
import 'services/theme_service.dart';
import 'services/company_service.dart';
import 'services/currency_service.dart';
import 'services/notification_service.dart';
import 'services/ticket_reminder_service.dart';
import 'services/auto_backup_service.dart';
import 'services/workmanager_service.dart';
import 'services/app_lock_service.dart';
import 'services/custody_pdf_service.dart';
import 'utils/haptics.dart';
import 'database/database_helper.dart';
import 'theme/app_theme.dart';
import 'screens/app_lock_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/network_tools/network_scanner_screen.dart';
import 'screens/barcode_scanner/barcode_scanner_screen.dart';
import 'screens/borrowed/add_borrow_screen.dart';
import 'screens/documents_vault/documents_vault_screen.dart';
import 'screens/logs/log_form_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
String? pendingQuickAction;
String? pendingNotificationPayload;

/// Globally detaches text focus whenever routes/sheets/dialogs open or close so
/// dismissing a modal never restores focus to a search bar and pops the keyboard open.
class UnfocusNavigatorObserver extends NavigatorObserver {
  void _unfocus() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _unfocus();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unfocus());
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _unfocus();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _unfocus();
  }
}

void handleNotificationPayload(String? payload) {
  if (payload == null || payload.isEmpty) {
    return;
  }
  final nav = navigatorKey.currentState;
  if (nav == null) {
    pendingNotificationPayload = payload;
    return;
  }
  if (payload == NotificationService.ticketReminderPayload) {
    nav.push(MaterialPageRoute(builder: (_) => const LogFormScreen()));
  }
}

void handleQuickAction(String type) {
  final nav = navigatorKey.currentState;
  if (nav == null) {
    pendingQuickAction = type;
    return;
  }
  switch (type) {
    case 'action_scanner':
      nav.push(MaterialPageRoute(builder: (_) => const NetworkScannerScreen()));
      break;
    case 'action_scan_tag':
      nav.push(MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()));
      break;
    case 'action_new_borrow':
      nav.push(MaterialPageRoute(builder: (_) => const AddBorrowScreen()));
      break;
    case 'action_scan_doc':
      nav.push(MaterialPageRoute(builder: (_) => const DocumentsVaultScreen(autoStartScan: true)));
      break;
  }
}

Future<void> _cleanupOldTempFiles() async {
  try {
    final tempDir = await getTemporaryDirectory();
    final now = DateTime.now();
    final files = tempDir.listSync();
    for (final entity in files) {
      if (entity is File) {
        final ext = entity.path.toLowerCase();
        if (ext.endsWith('.pdf') || ext.endsWith('.xlsx') || ext.endsWith('.png') || ext.endsWith('.csv')) {
          final stat = await entity.stat();
          if (now.difference(stat.modified).inHours >= 24) {
            await entity.delete();
          }
        }
      }
    }
  } catch (_) {}
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));

  // Pre-load services concurrently (CompanyService sets active org DB file before DatabaseHelper.init)
  await Future.wait([
    ThemeService().load(),
    CompanyService().load(),
    CurrencyService().load(),
    TicketReminderService().load(),
    AppLockService().load(),
    AppHaptics.load(),
    CustodyPdfService.loadDefaultAgreementText(),
    NotificationService().init(onNotificationTap: handleNotificationPayload),
    WorkmanagerService.initialize(),
  ]);
  await DatabaseHelper().init();
  // Match Expensy startup pattern: preload all 23 table snapshots before runApp()
  // so every screen, tab, and tool opens synchronously on frame 1 with 0ms wait.
  await DatabaseHelper().warmCache();

  _cleanupOldTempFiles();
  AutoBackupService.runCatchUpIfNeeded();
  TicketReminderService().syncNotifications();
  pendingNotificationPayload ??= await NotificationService().getLaunchNotificationPayload();

  const QuickActions quickActions = QuickActions();
  quickActions.initialize((shortcutType) {
    handleQuickAction(shortcutType);
  });

  quickActions.setShortcutItems(<ShortcutItem>[
    const ShortcutItem(
      type: 'action_scanner',
      localizedTitle: 'Network Scanner',
    ),
    const ShortcutItem(
      type: 'action_scan_tag',
      localizedTitle: 'Scan Asset Tag',
    ),
    const ShortcutItem(
      type: 'action_new_borrow',
      localizedTitle: 'New Checkout',
    ),
    const ShortcutItem(
      type: 'action_scan_doc',
      localizedTitle: 'Scan to Vault',
    ),
  ]);

  runApp(const ITBoxApp());
}

class ITBoxApp extends StatefulWidget {
  const ITBoxApp({super.key});
  @override
  State<ITBoxApp> createState() => _ITBoxAppState();
}

/// Global back-button / swipe-back interceptor registered before [MaterialApp]
/// mounts so the first back gesture while the soft keyboard is open ALWAYS
/// dismisses the keyboard instead of popping the current page, modal, or tab.
class _KeyboardDismissBackObserver with WidgetsBindingObserver {
  @override
  Future<bool> didPopRoute() async {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final keyboardOpen = views.any((v) => v.viewInsets.bottom > 0);
    if (keyboardOpen) {
      FocusManager.instance.primaryFocus?.unfocus();
      await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
      return true;
    }
    return false;
  }
}

class _ITBoxAppState extends State<ITBoxApp> {
  final ThemeService _theme = ThemeService();
  final _KeyboardDismissBackObserver _keyboardBackObserver =
      _KeyboardDismissBackObserver();
  bool _onboarded = CompanyService().onboarded;

  @override
  void initState() {
    super.initState();
    // Register before MaterialApp creates WidgetsApp so we intercept back first.
    WidgetsBinding.instance.addObserver(_keyboardBackObserver);
    _theme.addListener(_rebuild);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (pendingQuickAction != null) {
        final act = pendingQuickAction!;
        pendingQuickAction = null;
        handleQuickAction(act);
      }
      if (pendingNotificationPayload != null) {
        final payload = pendingNotificationPayload!;
        pendingNotificationPayload = null;
        handleNotificationPayload(payload);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_keyboardBackObserver);
    _theme.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _finishOnboarding() => setState(() => _onboarded = true);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      navigatorObservers: [UnfocusNavigatorObserver()],
      title: 'IT Box',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(
        neutralRamp: _theme.neutralRamp,
        dark: false,
        amoled: false,
        appFont: _theme.appFont,
      ),
      darkTheme: buildTheme(
        neutralRamp: _theme.neutralRamp,
        dark: true,
        amoled: _theme.amoledSurfaces,
        appFont: _theme.appFont,
      ),
      themeMode: resolveThemeMode(_theme.themeMode),
      color: _theme.themeMode == 'light'
          ? const Color(0xFFFAFAFA)
          : const Color(0xFF141415),
      builder: (context, child) => Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: AppLockGate(child: child!),
      ),
      home: _onboarded
          ? HomeScreen(themeService: _theme)
          : OnboardingScreen(onDone: _finishOnboarding),
    );
  }
}
