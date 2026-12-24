// lib/services/backup_builder.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:intl/intl.dart';
import 'backup_crypto_service.dart';

class BackupArtifact {
  final Uint8List bytes;
  final String fileName;
  final String mimeType;

  const BackupArtifact({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });
}

class UnpackedZipBackup {
  final String jsonStr;
  final Map<String, Uint8List> vaultFiles;
  final Map<String, Uint8List> receiptFiles;
  final Map<String, Uint8List> custodyFiles;
  final Uint8List? logoBytes;
  final String? logoExt;

  const UnpackedZipBackup({
    required this.jsonStr,
    this.vaultFiles = const {},
    this.receiptFiles = const {},
    this.custodyFiles = const {},
    this.logoBytes,
    this.logoExt,
  });
}

/// Expensy-aligned portable per-organization `.zip` backup builder & unpacker.
///
/// Archive structure:
/// - `backup.json` (clean metadata, prefs, and table rows without Base64 bloat)
/// - `vault/<filename>`
/// - `receipts/<filename>`
/// - `custody/<filename>`
/// - `branding/logo.<ext>`
class BackupBuilder {
  static const String backupJsonEntry = 'backup.json';
  static const String vaultPrefix = 'vault/';
  static const String receiptsPrefix = 'receipts/';
  static const String custodyPrefix = 'custody/';
  static const String brandingPrefix = 'branding/';

  /// Returns true when [bytes] begin with the ZIP local file header (`PK\x03\x04`).
  static bool isZipBytes(List<int> bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04;
  }

  static bool _isAlreadyCompressed(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');
  }

  static void _addFolder(
    Archive archive,
    String prefix,
    Map<String, Uint8List> files,
  ) {
    for (final entry in files.entries) {
      final normRel = entry.key.replaceAll('\\', '/');
      if (normRel.isEmpty || normRel.contains('..') || normRel.startsWith('/')) {
        continue;
      }
      final zipPath = '$prefix$normRel';
      final bytes = entry.value;
      if (_isAlreadyCompressed(normRel)) {
        archive.addFile(ArchiveFile.noCompress(zipPath, bytes.length, bytes));
      } else {
        archive.addFile(ArchiveFile(zipPath, bytes.length, bytes));
      }
    }
  }

  /// Packages [data] as `backup.json` plus raw attachment folders into a `.zip` archive.
  static Uint8List buildZipFromData(
    Map<String, dynamic> data, {
    Map<String, Uint8List> vaultFiles = const {},
    Map<String, Uint8List> receiptFiles = const {},
    Map<String, Uint8List> custodyFiles = const {},
    Uint8List? logoBytes,
    String logoExt = 'png',
  }) {
    final cleanData = Map<String, dynamic>.from(data)
      ..remove('vault_files')
      ..remove('receipt_files')
      ..remove('custody_files');

    final jsonBytes = Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(cleanData)),
    );

    final archive = Archive();
    archive.addFile(ArchiveFile(backupJsonEntry, jsonBytes.length, jsonBytes));

    _addFolder(archive, vaultPrefix, vaultFiles);
    _addFolder(archive, receiptsPrefix, receiptFiles);
    _addFolder(archive, custodyPrefix, custodyFiles);

    if (logoBytes != null && logoBytes.isNotEmpty) {
      final ext = logoExt.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
      final finalExt = ext.isEmpty ? 'png' : ext;
      final zipPath = '${brandingPrefix}logo.$finalExt';
      archive.addFile(ArchiveFile.noCompress(zipPath, logoBytes.length, logoBytes));
    }

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null) {
      throw StateError('Failed to encode backup ZIP archive.');
    }
    return Uint8List.fromList(encoded);
  }

  /// Unpacks a `.zip` backup archive into JSON metadata and raw binary file maps.
  static UnpackedZipBackup unpackZipBytes(List<int> zipBytes) {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    ArchiveFile? jsonFile;
    final vaultFiles = <String, Uint8List>{};
    final receiptFiles = <String, Uint8List>{};
    final custodyFiles = <String, Uint8List>{};
    Uint8List? logoBytes;
    String? logoExt;

    for (final file in archive.files) {
      if (!file.isFile) {
        continue;
      }
      final name = file.name.replaceAll('\\', '/');
      if (name.contains('..') || name.startsWith('/')) {
        continue;
      }
      final content = file.content;
      if (content is! List<int>) {
        continue;
      }

      if (name == backupJsonEntry) {
        jsonFile = file;
      } else if (jsonFile == null && name.toLowerCase().endsWith('.json')) {
        jsonFile = file;
      } else if (name.startsWith(vaultPrefix)) {
        final rel = name.substring(vaultPrefix.length);
        if (rel.isNotEmpty && !rel.contains('..') && !rel.startsWith('/')) {
          vaultFiles[rel] = Uint8List.fromList(content);
        }
      } else if (name.startsWith(receiptsPrefix)) {
        final rel = name.substring(receiptsPrefix.length);
        if (rel.isNotEmpty && !rel.contains('..') && !rel.startsWith('/')) {
          receiptFiles[rel] = Uint8List.fromList(content);
        }
      } else if (name.startsWith(custodyPrefix)) {
        final rel = name.substring(custodyPrefix.length);
        if (rel.isNotEmpty && !rel.contains('..') && !rel.startsWith('/')) {
          custodyFiles[rel] = Uint8List.fromList(content);
        }
      } else if (name.startsWith(brandingPrefix)) {
        final rel = name.substring(brandingPrefix.length);
        if (rel.startsWith('logo.')) {
          logoBytes = Uint8List.fromList(content);
          logoExt = rel.substring('logo.'.length);
        }
      }
    }

    if (jsonFile == null) {
      throw const FormatException(
        'Invalid backup archive: backup.json not found inside ZIP.',
      );
    }

    return UnpackedZipBackup(
      jsonStr: utf8.decode(jsonFile.content as List<int>),
      vaultFiles: vaultFiles,
      receiptFiles: receiptFiles,
      custodyFiles: custodyFiles,
      logoBytes: logoBytes,
      logoExt: logoExt,
    );
  }

  /// Wraps a built `.zip` archive in compact binary `ITBOX_ENC_V1` `.enc` when
  /// [password] is provided, otherwise returns the `.zip` artifact directly.
  static Future<BackupArtifact> buildArtifact({
    required Map<String, dynamic> data,
    Map<String, Uint8List> vaultFiles = const {},
    Map<String, Uint8List> receiptFiles = const {},
    Map<String, Uint8List> custodyFiles = const {},
    Uint8List? logoBytes,
    String logoExt = 'png',
    String? password,
    String namePrefix = 'itbox_backup',
    DateTime? now,
  }) async {
    final dt = now ?? DateTime.now();
    final timestamp = DateFormat('yyyyMMdd_HHmmss', 'en_US').format(dt);
    final payload = Map<String, dynamic>.from(data);
    payload['exported_at'] = dt.toIso8601String();

    final zipBytes = buildZipFromData(
      payload,
      vaultFiles: vaultFiles,
      receiptFiles: receiptFiles,
      custodyFiles: custodyFiles,
      logoBytes: logoBytes,
      logoExt: logoExt,
    );

    if (password != null && password.trim().isNotEmpty) {
      final encryptedBytes = await BackupCryptoService.encryptBytes(
        data: zipBytes,
        password: password.trim(),
      );
      return BackupArtifact(
        bytes: encryptedBytes,
        fileName: '${namePrefix}_$timestamp.enc',
        mimeType: 'application/octet-stream',
      );
    }

    return BackupArtifact(
      bytes: zipBytes,
      fileName: '${namePrefix}_$timestamp.zip',
      mimeType: 'application/zip',
    );
  }
}
