import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:itbox/services/auto_backup_service.dart';
import 'package:itbox/services/backup_builder.dart';
import 'package:itbox/services/backup_crypto_service.dart';
import 'package:itbox/services/backup_validator.dart';

void main() {
  group('BackupBuilder & BackupCryptoService (Expensy-aligned)', () {
    test('builds and unpacks .zip with vault, receipts, custody, and branding', () {
      final data = <String, dynamic>{
        'version': 17,
        'company_name': 'Acme IT',
        'employees': [
          {'id': 1, 'name': 'Sara'},
        ],
      };

      final vaultBytes = Uint8List.fromList([1, 2, 3, 4]);
      final receiptBytes = Uint8List.fromList([5, 6, 7, 8]);
      final custodyBytes = Uint8List.fromList([9, 10, 11, 12]);
      final logoBytes = Uint8List.fromList([13, 14, 15]);

      final zipBytes = BackupBuilder.buildZipFromData(
        data,
        vaultFiles: {'doc.pdf': vaultBytes},
        receiptFiles: {'r1.jpg': receiptBytes},
        custodyFiles: {'slip.pdf': custodyBytes},
        logoBytes: logoBytes,
        logoExt: 'png',
      );

      expect(BackupBuilder.isZipBytes(zipBytes), isTrue);

      final unpacked = BackupBuilder.unpackZipBytes(zipBytes);
      final decoded = jsonDecode(unpacked.jsonStr) as Map<String, dynamic>;
      expect(decoded['company_name'], 'Acme IT');
      expect(unpacked.vaultFiles['doc.pdf'], vaultBytes);
      expect(unpacked.receiptFiles['r1.jpg'], receiptBytes);
      expect(unpacked.custodyFiles['slip.pdf'], custodyBytes);
      expect(unpacked.logoBytes, logoBytes);
      expect(unpacked.logoExt, 'png');
    });

    test('compact binary ITBOX_ENC_V1 encrypts/decrypts roundtrip and rejects wrong password', () async {
      final payload = Uint8List.fromList(utf8.encode('{"test":"ok"}'));
      final encrypted = await BackupCryptoService.encryptBytes(
        data: payload,
        password: 'correct-horse-battery',
      );

      expect(BackupCryptoService.isBinaryEncryptedBytes(encrypted), isTrue);

      final decrypted = await BackupCryptoService.decryptBytes(
        bytes: encrypted,
        password: 'correct-horse-battery',
      );
      expect(decrypted, payload);

      expect(
        () => BackupCryptoService.decryptBytes(
          bytes: encrypted,
          password: 'wrong-password',
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('BackupValidator', () {
    test('detects foreign-key orphans across borrow_logs, emails, and tickets', () {
      final preview = BackupValidator.validate(
        {
          'version': 17,
          'employees': [
            {'id': 1, 'name': 'Alice'},
          ],
          'borrow_logs': [
            {'id': 10, 'employee_id': 1},
            {'id': 11, 'employee_id': 999},
          ],
          'email_accounts': [
            {'id': 20, 'employee_id': 888},
          ],
          'log_entries': [
            {'id': 30, 'employee_id': 777},
          ],
        },
        vaultFileCount: 2,
        receiptFileCount: 1,
        custodyFileCount: 3,
      );

      expect(preview.isValid, isTrue);
      expect(preview.orphanCount, 3);
      expect(preview.warnings.length, 3);
      expect(preview.totalAttachments, 6);
    });

    test('rejects future schema versions', () {
      final preview = BackupValidator.validate({'version': 999});
      expect(preview.isValid, isFalse);
      expect(preview.errorMessage, isNotNull);
    });
  });

  group('AutoBackupService guards', () {
    test('isLockActive handles backward clock jumps and stale same-pid locks', () {
      const nowMs = 1000000;
      expect(
        AutoBackupService.isLockActive(
          runningSinceMs: nowMs + 5000,
          storedPid: 42,
          currentPid: 99,
          nowMs: nowMs,
          hasInFlightRun: false,
        ),
        isFalse,
      );
      expect(
        AutoBackupService.isLockActive(
          runningSinceMs: nowMs - 1000,
          storedPid: 42,
          currentPid: 42,
          nowMs: nowMs,
          hasInFlightRun: false,
        ),
        isFalse,
      );
      expect(
        AutoBackupService.isLockActive(
          runningSinceMs: nowMs - 5000,
          storedPid: 42,
          currentPid: 99,
          nowMs: nowMs,
          hasInFlightRun: false,
        ),
        isTrue,
      );
    });

    test('alreadySucceededForCycle respects 2:00 AM cycle window and future skew', () {
      final now = DateTime(2026, 12, 23, 10, 0);
      final beforeCycle = DateTime(2026, 12, 23, 1, 59).millisecondsSinceEpoch;
      final afterCycle = DateTime(2026, 12, 23, 2, 5).millisecondsSinceEpoch;
      final future = DateTime(2026, 12, 24, 1, 0).millisecondsSinceEpoch;

      expect(AutoBackupService.alreadySucceededForCycle(lastSuccessMs: beforeCycle, now: now), isFalse);
      expect(AutoBackupService.alreadySucceededForCycle(lastSuccessMs: afterCycle, now: now), isTrue);
      expect(AutoBackupService.alreadySucceededForCycle(lastSuccessMs: future, now: now), isFalse);
    });

    test('needsReschedule triggers on timezone change or horizon overflow', () {
      final now = DateTime(2026, 12, 23, 10, 0);
      final validNext = now.add(const Duration(hours: 16)).millisecondsSinceEpoch;
      final farNext = now.add(const Duration(hours: 30)).millisecondsSinceEpoch;

      expect(
        AutoBackupService.needsReschedule(
          storedNextMs: validNext,
          storedTzOffsetMin: now.timeZoneOffset.inMinutes,
          now: now,
        ),
        isFalse,
      );
      expect(
        AutoBackupService.needsReschedule(
          storedNextMs: validNext,
          storedTzOffsetMin: now.timeZoneOffset.inMinutes + 60,
          now: now,
        ),
        isTrue,
      );
      expect(
        AutoBackupService.needsReschedule(
          storedNextMs: farNext,
          storedTzOffsetMin: now.timeZoneOffset.inMinutes,
          now: now,
        ),
        isTrue,
      );
    });
  });
}
