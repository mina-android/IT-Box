# Project Structure & Architecture — IT Box

Comprehensive structural, architectural, and data-flow reference manual for the IT Box project.

---

## 1. System Architecture Overview

IT Box is an offline-first IT department inventory, operations, and asset management application built with Flutter, targeting Android devices (phones, tablets, and emulators).

```mermaid
flowchart TD
    subgraph UI_Layer ["Presentation Layer (Flutter 3.50 / material_ui / Monochrome Technical UI)"]
        A[main.dart: ITBoxApp] --> B[DynamicColorBuilder]
        B --> C{CompanyService.onboarded?}
        C -- false --> D[OnboardingScreen]
        C -- true --> E[HomeScreen]
        
        E --> F1[Tab 0: DashboardScreen]
        E --> F2[Tab 1: InventoryScreen]
        E --> F3[Tab 2: ActivityScreen]
        E --> F4[Tab 3: EmailsScreen]
        E --> F5[Tab 4: MoreScreen]
        
        F2 --> G1[LaptopsScreen]
        F2 --> G2[NetworkDevicesScreen]
        F2 --> G3[MiFisScreen]
        F2 --> G4[AccessPointsScreen]
        F2 --> G5[PrintersScreen]
        F2 --> G6[ElectronicsScreen]
        F2 --> G7[OtherDevicesScreen: Others Category]
        
        F3 --> H1[BorrowedScreen]
        F3 --> H2[LogsScreen]
        
        F5 --> I1[EmployeesScreen]
        F5 --> I2[BillsScreen]
        F5 --> I3[SubscriptionsScreen]
        F5 --> I4[ExpensesScreen]
        F5 --> I5[AccountsPasswordsScreen: Credential Vault]
        F5 --> I6[NetworkScannerScreen]
        F5 --> I7[WifiNetworksScreen: Centralized Wi-Fi Hub]
        F5 --> I8[SwitchPatchMatrixScreen]
        F5 --> I9[CidrCalculatorScreen: Subnet Calculator]
        F5 --> I10[StaticIpListScreen]
        F5 --> I11[LabelExportScreen]
        F5 --> I12[DataHubScreen]
        F5 --> I13[ActivityFeedScreen: Audit Trail]
        F5 --> I14[VendorContactsScreen: Vendor Directory]
        F5 --> I15[UnitConverterScreen: IT Unit Converter]
        F5 --> I17[NetworkDiagnosticsScreen: DNS, Ping, Port Probe]
        F5 --> I18[MaintenanceCalendarScreen: Service Calendar]
        F5 --> I19[CustodyDocumentsScreen: Custody Documents Hub]
        F5 --> I20[DocumentsVaultScreen: ML Kit Scanner & Vault]
    end

    subgraph Service_Layer ["Core Services (Singletons & Isolates)"]
        S1[ThemeService: Graphite / Ink / Warm Neutral Ramps]
        S2[CompanyService: Multi-Organization DB & Branding]
        S3[NotificationService: Overdue Borrow & Weekly Ticket Reminders]
        S3b[TicketReminderService: Multi-day & Multi-time Schedules]
        S4[PdfReportService: pdf + share_plus]
        S5[LabelService: pdf + share_plus]
        S6[ExcelService: compute isolate + excel]
        S7[ExcelImportService: compute isolate + file_picker]
        S8[NetworkScannerService: Hybrid Win32 SendARP FFI + Android ICMP/ARP + NetBIOS + mDNS + SSDP + WoL]
        S9[CustodyPdfService: pdf + signature + bulk multi-page export]
        S10[WifiPdfService: pdf + qr - Standard 3/page & Portable 7x4cm]
        S11[ExecutiveHealthPdfService: pdf infographic]
        S12[AutoBackupService & WorkmanagerService: SAF + 02:00 AM + PID Lock + Coalescing]
        S12b[BackupBuilder & BackupValidator: Expensy-Aligned .zip + Orphan Checks]
        S13[BackupCryptoService: Binary ITBOX_ENC_V1 .enc + Legacy .itbox.enc Compat]
        S14[GlobalSearchService: cross-table async search on Home]
        S15[NetworkDiagnosticsService: DNS, TCP port prober, HTTP speed]
        S16[DocumentStorageService: Org-scoped custody, vault & receipt files]
        S18[CurrencyService: 62 currencies & picker]
        S19[ExchangeRateService: open.er-api & offline fallback]
        S20[AuditExportService: CSV & PDF audit trail exporter]
        S21[QrPayloadService: custody, Wi-Fi & asset QR parser]
        S22[AppLockService: KeyStore PIN + BiometricPrompt + FLAG_SECURE]
        S23[DatabaseHelper Cache: WAL + warmCache + sequential CUS-0001]
    end

    subgraph Persistence_Layer ["Data & Storage Layer"]
        DB[(itbox.db: SQLite via Drift in Background Isolate)]
        SP[(SharedPreferences)]
        FS[(Local File System: Cache & Documents)]
    end

    UI_Layer --> Service_Layer
    Service_Layer --> Persistence_Layer
    UI_Layer --> DatabaseHelper
    DatabaseHelper --> AppDatabase
    AppDatabase --> DB
    S1 --> SP
    S2 --> SP
    S6 --> FS
    S7 --> FS
    S4 --> FS
    S5 --> FS
    S8 --> FS
    S9 --> FS
    S10 --> FS
    S11 --> FS
```

---

## 2. Database Schema & Entity Relationship Diagram (ERD)

The database engine is SQLite managed via **Drift** (`AppDatabase.instance`) over Dart FFI in a dedicated background isolate, with `DatabaseHelper` acting as a singleton facade using compile-time typed query builders and reactive streams (`.watch()`). Foreign keys are enforced via `PRAGMA foreign_keys = ON`. Current schema version is **17** (23 tables).

```mermaid
erDiagram
    EMPLOYEES ||--o{ BORROW_LOGS : "borrows"
    EMPLOYEES ||--o{ EMAIL_ACCOUNTS : "owns"
    EMPLOYEES ||--o{ LOG_ENTRIES : "reports"
    ELECTRONICS ||--o{ BORROW_LOGS : "checked out as electronic"
    MIFIS ||--o{ BORROW_LOGS : "checked out as mifi"

    EMPLOYEES {
        int id PK "AUTOINCREMENT"
        string name "NOT NULL"
        string phone_number "DEFAULT ''"
    }

    LAPTOPS {
        int id PK "AUTOINCREMENT"
        string laptop_number "NOT NULL"
        string model "NOT NULL"
        string cpu "DEFAULT ''"
        string gpu "DEFAULT ''"
        string ram "DEFAULT ''"
        string storage "DEFAULT ''"
        string condition "DEFAULT 'Good'"
        string user "Employee name denormalized"
        string password "DEFAULT ''"
        string created_at "ISO-8601 string"
    }

    NETWORK_DEVICES {
        int id PK "AUTOINCREMENT"
        string device_number "NOT NULL"
        string model "NOT NULL"
        string phone_number "DEFAULT ''"
        string device_location "DEFAULT ''"
        string service_provider "DEFAULT ''"
        string wifi_name "DEFAULT ''"
        string wifi_password "DEFAULT ''"
        string gateway "DEFAULT ''"
        string admin_password "DEFAULT ''"
        string status "DEFAULT 'Available'"
    }

    ACCESS_POINTS {
        int id PK "AUTOINCREMENT"
        string device_number "NOT NULL"
        string model "NOT NULL"
        string port_number "DEFAULT ''"
        string location "DEFAULT ''"
    }

    PRINTERS {
        int id PK "AUTOINCREMENT"
        string printer_number "NOT NULL"
        string model "NOT NULL"
        string condition "DEFAULT 'Good'"
        string location "DEFAULT ''"
    }

    ELECTRONICS {
        int id PK "AUTOINCREMENT"
        string device_number "NOT NULL"
        string device_name "NOT NULL"
        string details "DEFAULT ''"
        string status "DEFAULT 'Available'"
        int exclude_borrowing "DEFAULT 0"
    }

    MIFIS {
        int id PK "AUTOINCREMENT"
        string device_number "NOT NULL"
        string model "NOT NULL"
        string phone_number "DEFAULT ''"
        string wifi_name "DEFAULT ''"
        string wifi_password "DEFAULT ''"
        string quota "DEFAULT ''"
        string service_provider "DEFAULT ''"
        string gateway "DEFAULT ''"
        string admin_password "DEFAULT ''"
        string status "DEFAULT 'Available'"
        int exclude_borrowing "DEFAULT 0"
        string tag "DEFAULT ''"
    }

    BORROW_LOGS {
        int id PK "AUTOINCREMENT"
        string device_type "'electronic' | 'mifi'"
        int device_id "FK to electronics.id or mifis.id"
        string device_name "Snapshot copy"
        string device_number "Snapshot copy"
        int employee_id "FK to employees.id"
        string employee_name "Snapshot copy"
        string reason "DEFAULT ''"
        string notes "DEFAULT ''"
        string out_date "NOT NULL (YYYY-MM-DD)"
        string back_date "Nullable (YYYY-MM-DD)"
        string due_date "Nullable (YYYY-MM-DD)"
        string reminder_time "Nullable (HH:mm)"
        int is_returned "0 (active) | 1 (returned)"
    }

    EXPENSES {
        int id PK "AUTOINCREMENT"
        string date "NOT NULL (YYYY-MM-DD)"
        string item "NOT NULL"
        real price "DEFAULT 0.0 (EGP)"
        string details "DEFAULT ''"
    }

    BILLS {
        int id PK "AUTOINCREMENT"
        string person "DEFAULT ''"
        string number "NOT NULL"
        string category "NOT NULL"
        real price "DEFAULT 0.0 (EGP)"
        string notes "DEFAULT ''"
    }

    EMAIL_ACCOUNTS {
        int id PK "AUTOINCREMENT"
        int employee_id "FK to employees.id"
        string employee_name "Snapshot copy"
        string email "NOT NULL"
        string password "NOT NULL"
    }

    LOG_ENTRIES {
        int id PK "AUTOINCREMENT"
        string date "NOT NULL (YYYY-MM-DD)"
        int employee_id "FK to employees.id"
        string employee_name "Snapshot copy"
        string problem "NOT NULL"
        string solution "DEFAULT ''"
        string state "DEFAULT 'Open' ('Open' | 'Closed')"
        string priority "DEFAULT 'Low' ('Low' | 'Medium' | 'High')"
    }

    SUBSCRIPTIONS {
        int id PK "AUTOINCREMENT"
        string service "NOT NULL"
        string type "Billing cycle: 'Monthly' | 'Yearly' | 'Weekly'"
        real price "DEFAULT 0.0 (EGP)"
        string renewal_date "DEFAULT '' (YYYY-MM-DD)"
        string notes "DEFAULT ''"
    }

    WIFI_NETWORKS {
        int id PK "AUTOINCREMENT"
        string network_name "NOT NULL (SSID)"
        string password "DEFAULT ''"
        string phone_number "DEFAULT ''"
        string location_device "DEFAULT ''"
        string admin_username "DEFAULT ''"
        string admin_password "DEFAULT ''"
        string notes "DEFAULT ''"
    }

    ACCOUNT_PASSWORDS {
        int id PK "AUTOINCREMENT"
        string platform "NOT NULL"
        string email_username "NOT NULL"
        string password "NOT NULL"
    }

    OTHER_DEVICES {
        int id PK "AUTOINCREMENT"
        string device_type "NOT NULL"
        string device_name "NOT NULL"
        string model "DEFAULT ''"
        string notes "DEFAULT ''"
    }

    AUDIT_ACTIVITIES {
        int id PK "AUTOINCREMENT"
        string title "NOT NULL"
        string description "NOT NULL"
        string type "NOT NULL"
        string timestamp "NOT NULL (ISO-8601)"
    }

    VENDOR_CONTACTS {
        int id PK "AUTOINCREMENT"
        string company_name "NOT NULL"
        string service_type "NOT NULL"
        string contact_person "DEFAULT ''"
        string phone "DEFAULT ''"
        string email "DEFAULT ''"
        string website "DEFAULT ''"
        string account_number "DEFAULT ''"
        string notes "DEFAULT ''"
        string sla_tier "DEFAULT 'Standard'"
    }
```

---

## 3. Application Lifecycle & Startup Sequence

```mermaid
sequenceDiagram
    autonumber
    actor User
    participant OS as Android OS
    participant Main as main()
    participant Company as CompanyService
    participant Notif as NotificationService
    participant DB as DatabaseHelper
    participant App as ITBoxApp
    participant Theme as ThemeService

    User->>OS: Launch IT Box
    OS->>Main: Execution start
    Main->>Main: WidgetsFlutterBinding.ensureInitialized()
    Main->>Main: Lock orientation (Portrait Up/Down)
    Main->>Main: Set transparent statusBar
    Main->>Company: CompanyService().load()
    Company-->>Main: SharedPreferences loaded (name, onboarded)
    Main->>Notif: NotificationService().init()
    Notif-->>Main: Timezones initialized & Android channel created
    Main->>App: runApp(ITBoxApp())
    App->>Theme: addListener(_rebuild)
    App->>DB: Open database (lazy on first query / sync)
    DB->>DB: _syncDeviceStatusesWithDb()
    alt Not Onboarded
        App->>User: Render OnboardingScreen (Enter Company Name or Restore Backup)
    else Already Onboarded
        App->>User: Render HomeScreen with Persistent Floating Capsule Navbar
    end
```

---

## 4. Borrowing & Self-Healing Lifecycle Flow

Device borrowing changes the target device's status in `electronics` or `mifis` to `'Borrowed'`, schedules optional background notifications, and auto-restores to `'Available'` when returned. On app startup, `_syncDeviceStatusesWithDb()` automatically recalculates device statuses from active records in `borrow_logs`.

```mermaid
sequenceDiagram
    autonumber
    actor Admin
    participant Screen as BorrowedScreen / AddBorrowScreen
    participant DB as DatabaseHelper
    participant SQLite as itbox.db
    participant Notif as NotificationService

    Admin->>Screen: Tap '+ Borrow Device'
    Screen->>DB: Fetch available devices (status='Available' AND exclude_borrowing=0)
    DB-->>Screen: List of eligible Electronics & MiFis
    Admin->>Screen: Select device, employee, out date, due date, reminder time
    Admin->>Screen: Tap 'Confirm Checkout'
    Screen->>DB: insertBorrowLog(BorrowLog)
    DB->>SQLite: INSERT INTO borrow_logs (...)
    DB->>SQLite: UPDATE electronics/mifis SET status='Borrowed' WHERE id=?
    opt Due Date & Reminder Provided
        Screen->>Notif: scheduleOverdueReminder(borrowId, deviceName, employeeName, dueDate, time)
        Notif->>Notif: zonedSchedule inexactAllowWhileIdle
    end
    DB-->>Screen: Success ID
    Screen-->>Admin: Pop with true -> Refresh BorrowedScreen list

    note over Admin,SQLite: Device is Returned
    Admin->>Screen: Tap 'Return Device' on card
    Screen->>DB: markReturned(logId, deviceId, deviceType, backDate)
    DB->>SQLite: UPDATE borrow_logs SET back_date=?, is_returned=1 WHERE id=?
    DB->>SQLite: UPDATE electronics/mifis SET status='Available' WHERE id=?
    Screen->>Notif: cancelReminder(logId)
    Screen-->>Admin: UI updates immediately
```

---

## 5. Screen Hierarchy & Navigation Graph

The application organizes all functional modules into an `IndexedStack` on the `HomeScreen` with 5 main bottom navigation items, plus sub-screens pushed via `NavigationUtils.sharedAxisRoute()`:

```
HomeScreen (2-Layer Animated Floating Bottom Shell — Split Floating Dock + Contextual +)
│
├── [0] DashboardScreen
│   ├── Minimal Org Header + Settings Shortcut (TechnicalIconButton)
│   ├── Hero Fleet Availability 18-Segment Capacity Bar (TechnicalCapacityBar)
│   ├── Asymmetric 60/40 Monthly Burn & Scan QR / LAN Sweep Workbench
│   ├── Chronological Operations Timeline (TechnicalTimelineItem)
│   └── Bottom Thumb Search + QR Slot (TechnicalThumbSearchBar)
│
├── [1] InventoryScreen (Bottom Thumb-Zone 7-Category Slot Bar — TechnicalBottomSlotBar)
│   ├── LaptopsScreen (2-col TechnicalGridCard, TechnicalSearchSelectionBar, showTechnicalInspectorSheet, Custody Slip, Maintenance)
│   ├── NetworkDevicesScreen (2-col TechnicalGridCard, TechnicalSearchSelectionBar, showTechnicalInspectorSheet, Maintenance)
│   ├── MiFisScreen (2-col TechnicalGridCard, TechnicalSearchSelectionBar, showTechnicalInspectorSheet, TechnicalSecretRow)
│   ├── AccessPointsScreen (2-col TechnicalGridCard, TechnicalSearchSelectionBar, showTechnicalInspectorSheet)
│   ├── PrintersScreen (2-col TechnicalGridCard, TechnicalSearchSelectionBar, showTechnicalInspectorSheet, Maintenance)
│   ├── ElectronicsScreen (2-col TechnicalGridCard, TechnicalSearchSelectionBar, showTechnicalInspectorSheet)
│   └── OtherDevicesScreen (2-col TechnicalGridCard, TechnicalSearchSelectionBar, showTechnicalInspectorSheet)
│
├── [2] ActivityScreen (Bottom Thumb-Zone Borrows / Tickets Slot Bar — TechnicalBottomSlotBar)
│   ├── Tab 0: BorrowedScreen
│   │   ├── Inline TechnicalSegmentedControl (Active | History)
│   │   ├── 2-col TechnicalGridCard + showTechnicalInspectorSheet (Mark Returned, Custody Slip, Edit, Delete)
│   │   └── AddBorrowScreen (showTechnicalEmployeePicker & 2-col TechnicalGridCard device picker)
│   └── Tab 1: LogsScreen
│       ├── TechnicalSearchSelectionBar + Resolution Rate TechnicalCapacityBar + month-grouped 2-col TechnicalGridCard
│       └── LogFormScreen (showTechnicalEmployeePicker, TechnicalDropdown status/priority)
│
├── [3] EmailsScreen (Corporate Emails Root Tab)
│   └── 2-col TechnicalGridCard, TechnicalSearchSelectionBar, showTechnicalInspectorSheet + TechnicalSecretRow
│
└── [4] MoreScreen (Monochrome 2-Column Hub)
    ├── Management & Directory:
    │   ├── Employee Directory -> EmployeesScreen (2-col TechnicalGridCard), EmployeeFormScreen, Employee360Screen
    │   ├── Vendor Runbook -> VendorContactsScreen (2-col TechnicalGridCard) & VendorContactFormScreen
    │   ├── Maintenance Calendar -> MaintenanceCalendarScreen & DeviceMaintenanceScreen
    │   ├── Accounts & Passwords -> AccountsPasswordsScreen (2-col TechnicalGridCard + TechnicalSecretRow) & AccountPasswordFormScreen
    │   ├── Recurring Bills -> BillsScreen (2-col TechnicalGridCard) & BillFormScreen (TechnicalDropdown)
    │   ├── Subscriptions & SaaS -> SubscriptionsScreen (2-col TechnicalGridCard) & SubscriptionFormScreen (TechnicalDropdown)
    │   └── Expenses Ledger -> ExpensesScreen (month-grouped 2-col TechnicalGridCard + monochrome BarChart) & ExpenseFormScreen
    ├── Network & Sysadmin Suite:
    │   ├── Network Scanner -> NetworkScannerScreen (Advanced IP Scanner architecture: Dual-pass sweep, Win32 SendARP FFI, Linux/Android ARP & TCP RST discovery, NetBIOS, mDNS, SSDP, 100+ OUI vendors, 1-tap itBox Inventory import; ValueNotifier progress bar decoupling & 140ms flush batching)
    │   ├── Network Diagnostics -> NetworkDiagnosticsScreen (DNS record resolver, TCP port prober with banner grabbing, and HTTP link speed estimator)
    │   ├── Unit Converter -> UnitConverterScreen (Bidirectional conversion for Network Speeds, Storage Units, and RF Power)
    │   ├── Network Topology PDF -> TopologyPdfService (Automated multi-page landscape vector topology schematics export)
    │   ├── Cisco Config Parser -> ConfigParserService (Parse Cisco IOS running-config into interfaces, IPs, subnets, and VLANs)
    │   ├── Wi-Fi Networks -> WifiNetworksScreen & WifiNetworkFormScreen (Aggregated Routers, MiFis, & standalone wireless credentials registry with SearchBar2; AutomaticKeepAliveClientMixin smooth scrolling)
    │   ├── Switch & Patch Matrix -> SwitchPatchMatrixScreen & SwitchPatchChassisFormScreen (Custom chassis 8-48 ports with edge-to-edge bay expansion, port mapping to DB)
    │   ├── CIDR Calculator -> CidrCalculatorScreen: Subnet Calculator
    │   ├── Static IP Registry -> StaticIpListScreen & StaticIpFormScreen (SearchBar2, subnet filter)
    │   └── Scan Barcode / QR -> BarcodeScannerScreen (Asset Edit/Register, Wi-Fi Importer w/ 30s auto-obscure & duplicate check, Custody PDF Verification)
    ├── Tools & Data:
    │   ├── Export Device Labels & QR Code Stickers -> LabelExportScreen (4-Col Labels with single-line Switches/Patch Panels, Printable A4 QR Stickers, and Wi-Fi Cards tab supporting Standard 3/page & Portable 7x4cm 20/page formats)
    │   ├── Data Hub -> DataHubScreen (Excel templates, JSON backups, Excel exports, bulk laptop custody with SharePlus, infographic, AES-256-GCM encrypted snapshots)
    │   └── Audit Trail -> ActivityFeedScreen (System activity history, employee onboarding/offboarding log, one-tap clear audit trail, CSV & PDF export)
    └── System Settings -> SettingsScreen (top AppBar gear)
        ├── Multi-Organization Isolation -> CompanyService & OrganizationFormScreen (Create & hot-switch isolated SQLite DBs + organization name/logo without restart)
        ├── Currency & Exchange Rates -> CurrencyService & ExchangeRateService (62 currencies, live/offline rates, optional ledger conversion)
        ├── Appearance: 29 Seed colors, 10 Google fonts, Dynamic Color toggle, AMOLED mode with high contrast
        └── About IT Box
```

---

## 6. Data Import & Export Pipelines

```mermaid
flowchart LR
    subgraph Storage ["SQLite (itbox.db)"]
        T[All 15 Tables]
    end

    subgraph Export_Pipeline ["Export Engine"]
        T -->|Query Rows| DBH[DatabaseHelper]
        DBH -->|JSON Serialization| JSON_EXP[itbox_backup_TIMESTAMP.json]
        DBH -->|Isolate Encode| EXCEL_EXP[ExcelService (.xlsx)]
        DBH -->|PDF Layout Engine| PDF_EXP[PdfReportService / LabelService (.pdf)]
        JSON_EXP --> FP_SAVE[FilePickerPlatform.instance.saveFile]
        EXCEL_EXP --> SHARE1[SharePlus.instance.share]
        PDF_EXP --> SHARE2[SharePlus.instance.share]
    end

    subgraph Import_Pipeline ["Import Engine"]
        FP_PICK[FilePickerPlatform.instance.pickFiles] -->|Read Bytes| READ[In-Memory Stream]
        READ -->|JSON Decode & Replace DB| DBH
        READ -->|compute isolate _decodeExcel| EXCEL_IMP[ExcelImportService]
        EXCEL_IMP -->|Validate & Batch Insert| DBH
    end
```

---

## 7. Performance & Resource Characteristics

1. **Strict Offline Execution**: Zero background network requests, zero wake locks, zero telemetry SDKs. The app stays idle unless the user interacts with it or a local alarm fires.
2. **Battery & Background Usage**:
   - `flutter_local_notifications` uses Android AlarmManager `inexactAllowWhileIdle` without holding foreground wake locks.
   - Excel export and import operations run on dedicated Dart background isolates via `compute()` to prevent UI thread frame drops.
3. **State Management**: Built on deterministic, lightweight `setState()` + async database transactions without bulky reactive framework overhead.
4. **Scroll Physics & Entry Animation Keep-Alive**: `SlideInAndFade` utilizes `AutomaticKeepAliveClientMixin` to prevent list items recycled by the viewport from re-running initial entry animations or dropping frames when scrolling back up.
5. **High-Frequency Progress Decoupling**: Background tasks with high progress frequency (such as 254-IP network sweeps in `NetworkScannerScreen`) decouple progress bars via `ValueNotifier` and batch list insertions with a 140ms flush window to maintain 60/120fps scrolling.
