// test/qr_payload_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:itbox/services/qr_payload_service.dart';

void main() {
  group('QrPayloadService.parse', () {
    test('parses standard WPA Wi-Fi QR payload', () {
      final result = QrPayloadService.parse('WIFI:S:OfficeNet;T:WPA;P:Secret123;;');
      expect(result, isA<WifiQrPayload>());
      final wifi = result as WifiQrPayload;
      expect(wifi.ssid, 'OfficeNet');
      expect(wifi.security, 'WPA');
      expect(wifi.password, 'Secret123');
      expect(wifi.hidden, isFalse);
    });

    test('unescapes special characters in Wi-Fi QR payload', () {
      final result = QrPayloadService.parse(r'WIFI:S:Lab\;Floor\:2;T:WPA;P:p\,a\\ss\;word;H:true;;');
      expect(result, isA<WifiQrPayload>());
      final wifi = result as WifiQrPayload;
      expect(wifi.ssid, 'Lab;Floor:2');
      expect(wifi.password, r'p,a\ss;word');
      expect(wifi.hidden, isTrue);
    });

    test('parses open Wi-Fi QR payload', () {
      final result = QrPayloadService.parse('WIFI:S:GuestWiFi;T:nopass;;');
      expect(result, isA<WifiQrPayload>());
      final wifi = result as WifiQrPayload;
      expect(wifi.ssid, 'GuestWiFi');
      expect(wifi.security, 'nopass');
      expect(wifi.password, '');
    });

    test('parses itbox://custody URI payload', () {
      final result = QrPayloadService.parse('itbox://custody/CUST-20261220-AB12');
      expect(result, isA<CustodyQrPayload>());
      final custody = result as CustodyQrPayload;
      expect(custody.documentNumber, 'CUST-20261220-AB12');
    });

    test('parses standalone CUST document number', () {
      final result = QrPayloadService.parse('CUST-20261220-9F0E');
      expect(result, isA<CustodyQrPayload>());
      final custody = result as CustodyQrPayload;
      expect(custody.documentNumber, 'CUST-20261220-9F0E');
    });

    test('parses standalone sequential CUS document number', () {
      final result = QrPayloadService.parse('CUS-0001');
      expect(result, isA<CustodyQrPayload>());
      final custody = result as CustodyQrPayload;
      expect(custody.documentNumber, 'CUS-0001');
    });

    test('parses itbox://custody sequential URI payload', () {
      final result = QrPayloadService.parse('itbox://custody/CUS-0042');
      expect(result, isA<CustodyQrPayload>());
      final custody = result as CustodyQrPayload;
      expect(custody.documentNumber, 'CUS-0042');
    });

    test('falls back to AssetQrPayload for plain serial or tag', () {
      final result = QrPayloadService.parse('  LPT-0042  ');
      expect(result, isA<AssetQrPayload>());
      final asset = result as AssetQrPayload;
      expect(asset.code, 'LPT-0042');
    });
  });
}
