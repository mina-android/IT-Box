// lib/services/backup_validator.dart
import '../database/app_database.dart';

class RestorePreview {
  final bool isValid;
  final int schemaVersion;
  final bool isSelective;
  final String companyName;
  final String? exportedAt;
  final Map<String, int> tableCounts;
  final Map<String, int> attachmentCounts;
  final List<String> warnings;
  final int orphanCount;
  final String? errorMessage;

  const RestorePreview({
    required this.isValid,
    required this.schemaVersion,
    required this.isSelective,
    this.companyName = '',
    this.exportedAt,
    required this.tableCounts,
    this.attachmentCounts = const {},
    required this.warnings,
    required this.orphanCount,
    this.errorMessage,
  });

  int get totalRows => tableCounts.values.fold<int>(0, (a, b) => a + b);
  int get totalAttachments => attachmentCounts.values.fold<int>(0, (a, b) => a + b);
}

/// Pre-restore safety validator mirroring Expensy's `BackupValidator`.
/// Detects schema version mismatches and foreign-key orphans before mutating SQLite.
class BackupValidator {
  static const int currentSchemaVersion = AppDatabase.currentVersion;

  static const Set<String> knownTables = {
    'employees',
    'laptops',
    'network_devices',
    'access_points',
    'printers',
    'electronics',
    'mifis',
    'borrow_logs',
    'expenses',
    'bills',
    'email_accounts',
    'log_entries',
    'subscriptions',
    'wifi_networks',
    'account_passwords',
    'other_devices',
    'device_maintenance_logs',
    'consumables',
    'consumable_logs',
    'static_ips',
    'switch_patch_ports',
    'vendor_contacts',
    'custody_documents',
    'vault_documents',
    'audit_activities',
  };

  static RestorePreview validate(
    Map<String, dynamic> data, {
    int vaultFileCount = 0,
    int receiptFileCount = 0,
    int custodyFileCount = 0,
  }) {
    final version = (data['version'] as num?)?.toInt() ?? 1;
    if (version > currentSchemaVersion) {
      return RestorePreview(
        isValid: false,
        schemaVersion: version,
        isSelective: false,
        tableCounts: const {},
        warnings: const [],
        orphanCount: 0,
        errorMessage:
            'Backup schema v$version is newer than this app supports (v$currentSchemaVersion).',
      );
    }

    final isSelective = data['selective'] == true;
    final exportedAt = data['exported_at']?.toString();
    final companyName = data['company_name']?.toString() ?? '';
    final tableCounts = <String, int>{};
    final warnings = <String>[];
    int orphanCount = 0;

    for (final table in knownTables) {
      final raw = data[table];
      if (raw is List) {
        tableCounts[table] = raw.length;
      }
    }

    final attachmentCounts = <String, int>{
      if (vaultFileCount > 0) 'vault': vaultFileCount,
      if (receiptFileCount > 0) 'receipts': receiptFileCount,
      if (custodyFileCount > 0) 'custody': custodyFileCount,
    };

    // Orphan check: borrow_logs referencing missing employee IDs
    final employeeIds = _extractIds(data['employees']);
    if (employeeIds != null) {
      final orphanBorrows = _countMissingFk(data['borrow_logs'], 'employee_id', employeeIds);
      if (orphanBorrows > 0) {
        orphanCount += orphanBorrows;
        warnings.add('$orphanBorrows borrow record(s) reference missing employees.');
      }

      final orphanEmails = _countMissingFk(data['email_accounts'], 'employee_id', employeeIds);
      if (orphanEmails > 0) {
        orphanCount += orphanEmails;
        warnings.add('$orphanEmails email account(s) reference missing employees.');
      }

      final orphanLogs = _countMissingFk(data['log_entries'], 'employee_id', employeeIds);
      if (orphanLogs > 0) {
        orphanCount += orphanLogs;
        warnings.add('$orphanLogs ticket(s) reference missing employees.');
      }
    }

    // Orphan check: consumable_logs referencing missing consumables
    final consumableIds = _extractIds(data['consumables']);
    if (consumableIds != null) {
      final orphanConsLogs = _countMissingFk(data['consumable_logs'], 'consumable_id', consumableIds);
      if (orphanConsLogs > 0) {
        orphanCount += orphanConsLogs;
        warnings.add('$orphanConsLogs consumable adjustment(s) reference missing consumables.');
      }
    }

    return RestorePreview(
      isValid: true,
      schemaVersion: version,
      isSelective: isSelective,
      companyName: companyName,
      exportedAt: exportedAt,
      tableCounts: tableCounts,
      attachmentCounts: attachmentCounts,
      warnings: warnings,
      orphanCount: orphanCount,
    );
  }

  static Set<int>? _extractIds(dynamic rawTable) {
    if (rawTable is! List) {
      return null;
    }
    final ids = <int>{};
    for (final row in rawTable) {
      if (row is Map && row['id'] != null) {
        final parsed = int.tryParse(row['id'].toString());
        if (parsed != null) {
          ids.add(parsed);
        }
      }
    }
    return ids;
  }

  static int _countMissingFk(dynamic rawTable, String fkColumn, Set<int> parentIds) {
    if (rawTable is! List) {
      return 0;
    }
    int count = 0;
    for (final row in rawTable) {
      if (row is Map && row[fkColumn] != null) {
        final fk = int.tryParse(row[fkColumn].toString());
        if (fk != null && fk > 0 && !parentIds.contains(fk)) {
          count++;
        }
      }
    }
    return count;
  }
}
