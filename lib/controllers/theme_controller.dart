import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light/Dark/Auto theme mode. The stored value is the mode
/// ('light' / 'dark' / 'auto'), never the resolved theme, and
/// Auto (the default) follows the system live through
/// [ThemeMode.system].
class ThemeController extends ChangeNotifier {
  ThemeController({this._preferences});

  static const String storageKey = 'barcode_wizard/theme_mode';

  SharedPreferences? _preferences;
  ThemeMode mode = ThemeMode.system;

  static String modeName(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'auto',
    };
  }

  static ThemeMode modeFromName(String? name) {
    return switch (name) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> load() async {
    _preferences ??= await SharedPreferences.getInstance();
    mode = modeFromName(_preferences!.getString(storageKey));
    notifyListeners();
  }

  Future<void> setMode(ThemeMode value) async {
    mode = value;
    notifyListeners();
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString(storageKey, modeName(value));
  }
}
