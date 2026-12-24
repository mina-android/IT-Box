import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

class ThemeService extends ChangeNotifier {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();

  String _themeMode = 'dark'; // system | light | dark
  String _neutralRamp = 'graphite'; // graphite | ink | warm
  String _appFont = 'space_grotesk';
  bool _amoledSurfaces = false;

  String get themeMode => _themeMode;
  String get neutralRamp => _neutralRamp;
  String get appFont => _appFont;
  bool get amoledSurfaces => _amoledSurfaces;

  // Backward-compatible aliases so legacy backup/restore code stays unbroken.
  String get themeSeed => _neutralRamp;
  bool get dynamicColorEnabled => false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    if (!prefs.containsKey('themeMode') && prefs.containsKey('dark_mode')) {
      _themeMode = (prefs.getBool('dark_mode') ?? true) ? 'dark' : 'light';
    } else {
      _themeMode = prefs.getString('themeMode') ?? 'dark';
    }

    final storedRamp = prefs.getString('neutralRamp') ?? prefs.getString('themeSeed') ?? 'graphite';
    _neutralRamp = kValidNeutralRamps.contains(storedRamp) ? storedRamp : 'graphite';

    final storedFont = prefs.getString('appFont');
    if (storedFont == null || storedFont.isEmpty) {
      _appFont = 'space_grotesk';
    } else {
      _appFont = storedFont;
    }

    _amoledSurfaces = prefs.getBool('amoledSurfaces') ?? false;
    notifyListeners();
  }

  Future<void> updateSetting(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    switch (key) {
      case 'themeMode':
        _themeMode = value as String;
        await prefs.setString('themeMode', _themeMode);
        break;
      case 'neutralRamp':
      case 'themeSeed':
        final candidate = (value as String?) ?? 'graphite';
        _neutralRamp = kValidNeutralRamps.contains(candidate) ? candidate : 'graphite';
        await prefs.setString('neutralRamp', _neutralRamp);
        await prefs.setString('themeSeed', _neutralRamp);
        break;
      case 'appFont':
        _appFont = value as String;
        await prefs.setString('appFont', _appFont);
        break;
      case 'amoledSurfaces':
        _amoledSurfaces = value as bool;
        await prefs.setBool('amoledSurfaces', _amoledSurfaces);
        break;
      case 'dynamicColorEnabled':
        // Dynamic system color is intentionally retired in favor of curated monochrome ramps.
        await prefs.setBool('dynamicColorEnabled', false);
        break;
    }
    notifyListeners();
  }
}
