// lib/services/backup_crypto_service.dart
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../database/app_database.dart';

/// Service providing:
/// 1. Expensy-aligned compact binary AES-256-GCM encryption (`ITBOX_ENC_V1`)
///    wrapping `.zip` bytes directly:
///    `[12B magic][16B salt][12B nonce][ciphertext + 16B MAC]`
/// 2. Legacy read/write JSON-envelope support (`itbox_backup_encrypted_v1`)
///    for 100% backward compatibility with older `.itbox.enc` backups.
/// 3. Deterministic SHA-256 integrity hashing.
class BackupCryptoService {
  static final BackupCryptoService _instance = BackupCryptoService._();
  factory BackupCryptoService() => _instance;
  BackupCryptoService._();

  static const String binaryMagicHeader = 'ITBOX_ENC_V1';
  static const String encryptedFormatIdentifier = 'itbox_backup_encrypted_v1';
  static const int pbkdf2Iterations = 100000;

  static final Pbkdf2 _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: pbkdf2Iterations,
    bits: 256,
  );
  static final AesGcm _aesGcm = AesGcm.with256bits();

  /// Returns true when [bytes] start with the compact binary header `ITBOX_ENC_V1`.
  static bool isBinaryEncryptedBytes(List<int> bytes) {
    if (bytes.length < binaryMagicHeader.length) {
      return false;
    }
    final prefix = utf8.decode(
      bytes.sublist(0, binaryMagicHeader.length),
      allowMalformed: true,
    );
    return prefix == binaryMagicHeader;
  }

  /// Encrypts raw binary [data] (typically `.zip` archive bytes) using
  /// PBKDF2-HMAC-SHA256 (100k rounds) + AES-256-GCM.
  static Future<Uint8List> encryptBytes({
    required Uint8List data,
    required String password,
  }) async {
    final rng = Random.secure();
    final salt = Uint8List.fromList(List<int>.generate(16, (_) => rng.nextInt(256)));
    final derivedKey = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    final secretBox = await _aesGcm.encrypt(
      data,
      secretKey: derivedKey,
    );

    final builder = BytesBuilder(copy: false);
    builder.add(utf8.encode(binaryMagicHeader));
    builder.add(salt);
    builder.add(secretBox.nonce);
    builder.add(secretBox.cipherText);
    builder.add(secretBox.mac.bytes);
    return builder.takeBytes();
  }

  /// Decrypts a compact binary `ITBOX_ENC_V1` `.enc` payload back to raw bytes.
  static Future<Uint8List> decryptBytes({
    required List<int> bytes,
    required String password,
  }) async {
    final headerLen = binaryMagicHeader.length;
    if (bytes.length < headerLen + 16 + 12 + 16) {
      throw const FormatException('Encrypted backup file is corrupted or too short.');
    }
    final header = utf8.decode(bytes.sublist(0, headerLen), allowMalformed: true);
    if (header != binaryMagicHeader) {
      throw const FormatException('Unrecognized encrypted backup header.');
    }

    int offset = headerLen;
    final salt = bytes.sublist(offset, offset + 16);
    offset += 16;
    final nonce = bytes.sublist(offset, offset + 12);
    offset += 12;

    const macLength = 16;
    final cipherLen = bytes.length - offset - macLength;
    if (cipherLen <= 0) {
      throw const FormatException('Corrupted encrypted backup payload.');
    }
    final cipherText = bytes.sublist(offset, offset + cipherLen);
    final macBytes = bytes.sublist(bytes.length - macLength);

    final derivedKey = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    final secretBox = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
    try {
      final decrypted = await _aesGcm.decrypt(secretBox, secretKey: derivedKey);
      return Uint8List.fromList(decrypted);
    } catch (_) {
      throw const FormatException('Incorrect password or corrupted encrypted backup.');
    }
  }

  /// Calculates a deterministic SHA-256 hex digest of a UTF-8 string.
  String computeSha256(String content) {
    final bytes = utf8.encode(content);
    return crypto.sha256.convert(bytes).toString();
  }

  /// Checks if the raw JSON string is a legacy AES-encrypted JSON envelope.
  bool isEncryptedBackup(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        return decoded['format'] == encryptedFormatIdentifier;
      }
    } catch (_) {}
    return false;
  }

  /// Legacy JSON-envelope encryption helper (retained for compatibility tests).
  Future<String> encryptBackup(String plaintextJson, String passphrase) async {
    final rng = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final nonce = _aesGcm.newNonce();

    final derivedKey = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: saltBytes,
    );

    final secretBox = await _aesGcm.encrypt(
      utf8.encode(plaintextJson),
      secretKey: derivedKey,
      nonce: nonce,
    );

    String appVer = '2.0.0+9';
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) {
        appVer = '${info.version}+${info.buildNumber}';
      }
    } catch (_) {}

    final envelope = <String, dynamic>{
      'format': encryptedFormatIdentifier,
      'schema_version': AppDatabase.currentVersion,
      'app_version': appVer,
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': pbkdf2Iterations,
      'salt': base64Encode(saltBytes),
      'nonce': base64Encode(secretBox.nonce),
      'ciphertext': base64Encode(secretBox.cipherText),
      'mac': base64Encode(secretBox.mac.bytes),
    };

    return jsonEncode(envelope);
  }

  /// Decrypts a legacy JSON-envelope `.itbox.enc` backup using the passphrase.
  Future<String> decryptBackup(String encryptedJson, String passphrase) async {
    final envelope = jsonDecode(encryptedJson) as Map<String, dynamic>;
    if (envelope['format'] != encryptedFormatIdentifier) {
      throw const FormatException('Unsupported or unencrypted backup format.');
    }

    final saltBytes = base64Decode(envelope['salt'] as String);
    final nonceBytes = base64Decode(envelope['nonce'] as String);
    final cipherTextBytes = base64Decode(envelope['ciphertext'] as String);
    final macBytes = base64Decode(envelope['mac'] as String);
    final iterations = (envelope['iterations'] as num?)?.toInt() ?? pbkdf2Iterations;

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );

    final derivedKey = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: saltBytes,
    );

    final secretBox = SecretBox(
      cipherTextBytes,
      nonce: nonceBytes,
      mac: Mac(macBytes),
    );

    try {
      final decryptedBytes = await _aesGcm.decrypt(
        secretBox,
        secretKey: derivedKey,
      );
      return utf8.decode(decryptedBytes);
    } catch (_) {
      throw const FormatException('Incorrect password or corrupted encrypted backup.');
    }
  }
}
