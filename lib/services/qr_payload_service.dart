// lib/services/qr_payload_service.dart

enum QrPayloadType {
  custody,
  wifi,
  asset,
}

sealed class QrPayload {
  final String raw;
  const QrPayload(this.raw);

  QrPayloadType get type;
}

class CustodyQrPayload extends QrPayload {
  final String documentNumber;

  const CustodyQrPayload({
    required String raw,
    required this.documentNumber,
  }) : super(raw);

  @override
  QrPayloadType get type => QrPayloadType.custody;
}

class WifiQrPayload extends QrPayload {
  final String ssid;
  final String password;
  final String security;
  final bool hidden;

  const WifiQrPayload({
    required String raw,
    required this.ssid,
    required this.password,
    required this.security,
    this.hidden = false,
  }) : super(raw);

  @override
  QrPayloadType get type => QrPayloadType.wifi;
}

class AssetQrPayload extends QrPayload {
  final String code;

  const AssetQrPayload({
    required String raw,
    required this.code,
  }) : super(raw);

  @override
  QrPayloadType get type => QrPayloadType.asset;
}

class QrPayloadService {
  static final RegExp _custodyUriRegex = RegExp(
    r'^itbox://custody/(.+)$',
    caseSensitive: false,
  );

  static final RegExp _custodyDocNumRegex = RegExp(
    r'^CUST?-(?:\d{4,}|\d{8}-[A-Z0-9]+)$',
    caseSensitive: false,
  );

  /// Classifies a raw QR/barcode string into a typed [QrPayload].
  static QrPayload parse(String rawValue) {
    final trimmed = rawValue.trim();

    // 1. Custody document URI or standalone document number
    final uriMatch = _custodyUriRegex.firstMatch(trimmed);
    if (uriMatch != null) {
      final docNum = Uri.decodeComponent(uriMatch.group(1)!.trim());
      if (docNum.isNotEmpty) {
        return CustodyQrPayload(raw: trimmed, documentNumber: docNum);
      }
    }
    if (_custodyDocNumRegex.hasMatch(trimmed)) {
      return CustodyQrPayload(raw: trimmed, documentNumber: trimmed.toUpperCase());
    }

    // 2. Standard Wi-Fi QR payload: WIFI:S:...;T:...;P:...;H:...;;
    if (trimmed.toUpperCase().startsWith('WIFI:')) {
      final wifi = _parseWifiPayload(trimmed);
      if (wifi != null) {
        return wifi;
      }
    }

    // 3. Fallback: hardware serial / asset tag
    return AssetQrPayload(raw: trimmed, code: trimmed);
  }

  static WifiQrPayload? _parseWifiPayload(String raw) {
    final body = raw.substring(5); // strip 'WIFI:'
    final fields = _splitEscaped(body, ';');

    String ssid = '';
    String password = '';
    String security = 'WPA';
    bool hidden = false;

    for (final field in fields) {
      if (field.isEmpty) {
        continue;
      }
      final sepIdx = field.indexOf(':');
      if (sepIdx <= 0) {
        continue;
      }
      final key = field.substring(0, sepIdx).trim().toUpperCase();
      final val = _unescapeWifiValue(field.substring(sepIdx + 1));

      switch (key) {
        case 'S':
          ssid = val;
          break;
        case 'P':
          password = val;
          break;
        case 'T':
          security = val.isEmpty ? 'nopass' : val;
          break;
        case 'H':
          hidden = val.toLowerCase() == 'true';
          break;
      }
    }

    if (ssid.isEmpty) {
      return null;
    }

    if (password.isEmpty && security.toUpperCase() == 'WPA') {
      // Keep explicit security unless clearly open
    }

    return WifiQrPayload(
      raw: raw,
      ssid: ssid,
      password: password,
      security: security,
      hidden: hidden,
    );
  }

  /// Splits [input] by [delimiter] while respecting backslash escapes.
  static List<String> _splitEscaped(String input, String delimiter) {
    final parts = <String>[];
    final buf = StringBuffer();
    var escaped = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (escaped) {
        buf.write('\\');
        buf.write(ch);
        escaped = false;
      } else if (ch == '\\') {
        escaped = true;
      } else if (ch == delimiter) {
        parts.add(buf.toString());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }

    if (escaped) {
      buf.write('\\');
    }
    if (buf.isNotEmpty) {
      parts.add(buf.toString());
    }
    return parts;
  }

  /// Inverse of WifiNetworkInfo._escapeWifiValue.
  static String _unescapeWifiValue(String val) {
    final buf = StringBuffer();
    var escaped = false;

    for (var i = 0; i < val.length; i++) {
      final ch = val[i];
      if (escaped) {
        if (ch == '\\' || ch == ';' || ch == ',' || ch == ':') {
          buf.write(ch);
        } else {
          buf.write('\\');
          buf.write(ch);
        }
        escaped = false;
      } else if (ch == '\\') {
        escaped = true;
      } else {
        buf.write(ch);
      }
    }

    if (escaped) {
      buf.write('\\');
    }
    return buf.toString();
  }
}
