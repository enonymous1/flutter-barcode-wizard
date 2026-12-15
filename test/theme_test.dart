import 'package:barcode_wizard/controllers/theme_controller.dart';
import 'package:barcode_wizard/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Wizard blue palette', () {
    for (final brightness in Brightness.values) {
      test('text contrast is WCAG AA in $brightness mode', () {
        final scheme = wizardTheme(brightness).colorScheme;
        final pairs = <String, (Color, Color)>{
          'onSurface/surface': (scheme.onSurface, scheme.surface),
          'onSurfaceVariant/surface': (scheme.onSurfaceVariant, scheme.surface),
          'primary/surface': (scheme.primary, scheme.surface),
          'onPrimary/primary': (scheme.onPrimary, scheme.primary),
          'onPrimaryContainer/primaryContainer': (
            scheme.onPrimaryContainer,
            scheme.primaryContainer,
          ),
          'onSecondaryContainer/secondaryContainer': (
            scheme.onSecondaryContainer,
            scheme.secondaryContainer,
          ),
          'error/surface': (scheme.error, scheme.surface),
        };
        for (final entry in pairs.entries) {
          final ratio = contrastRatio(entry.value.$1, entry.value.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                '${entry.key} in $brightness mode is '
                '${ratio.toStringAsFixed(2)}:1, below AA 4.5:1',
          );
        }
      });
    }
  });

  group('Theme mode storage', () {
    test('the stored value is the mode, defaulting to auto', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final controller = ThemeController();
      await controller.load();
      expect(controller.mode, ThemeMode.system);

      await controller.setMode(ThemeMode.dark);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ThemeController.storageKey), 'dark');

      final reloaded = ThemeController();
      await reloaded.load();
      expect(reloaded.mode, ThemeMode.dark);
    });

    test('mode names round-trip', () {
      for (final mode in ThemeMode.values) {
        expect(
          ThemeController.modeFromName(ThemeController.modeName(mode)),
          mode,
        );
      }
      expect(ThemeController.modeFromName(null), ThemeMode.system);
      expect(ThemeController.modeFromName('bogus'), ThemeMode.system);
    });
  });
}
