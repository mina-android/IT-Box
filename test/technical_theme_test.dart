import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:itbox/services/theme_service.dart';
import 'package:itbox/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeService & TechnicalPalette', () {
    test('legacy seed falls back to graphite and default font is space_grotesk', () async {
      SharedPreferences.setMockInitialValues({
        'themeSeed': 'violet',
        'dynamicColorEnabled': true,
      });

      final service = ThemeService();
      await service.load();

      expect(service.neutralRamp, 'graphite');
      expect(service.dynamicColorEnabled, isFalse);
      expect(service.appFont, 'space_grotesk');
    });

    test('switches cleanly across graphite, ink, and warm ramps', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ThemeService();
      await service.load();

      await service.updateSetting('neutralRamp', 'ink');
      expect(service.neutralRamp, 'ink');
      expect(
        TechnicalPalette.resolve(ramp: 'ink', dark: true).background,
        TechnicalPalette.inkDark.background,
      );

      await service.updateSetting('neutralRamp', 'warm');
      expect(service.neutralRamp, 'warm');
      expect(
        TechnicalPalette.resolve(ramp: 'warm', dark: false).background,
        TechnicalPalette.warmLight.background,
      );
      expect(
        TechnicalPalette.resolve(ramp: 'graphite', dark: true, amoled: true).background,
        TechnicalPalette.graphiteAmoled.background,
      );
    });
  });
}
