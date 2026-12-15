import 'package:material_ui/material_ui.dart';

/// The one palette for this project: wizard blue, derived from
/// the Swift v2 accent color (sRGB 0.145 / 0.388 / 0.922).
abstract final class WizardPalette {
  static const Color seed = Color(0xFF2563EB);

  /// Amber sun for the Light theme icon.
  static const Color lightIcon = Color(0xFFD97706);

  /// Blue moon for the Dark theme icon.
  static const Color darkIcon = Color(0xFF60A5FA);
}

ThemeData wizardTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: WizardPalette.seed,
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scrollbarTheme: ScrollbarThemeData(
      thumbVisibility: const WidgetStatePropertyAll<bool>(true),
      thickness: const WidgetStatePropertyAll<double>(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStatePropertyAll<Color>(
        scheme.primary.withValues(alpha: 0.55),
      ),
      trackColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: scheme.primaryContainer,
    ),
  );
}

/// WCAG contrast ratio between two colors, used by the theme
/// tests to prove AA text contrast in both modes.
double contrastRatio(Color foreground, Color background) {
  final fg = foreground.computeLuminance();
  final bg = background.computeLuminance();
  final lighter = fg > bg ? fg : bg;
  final darker = fg > bg ? bg : fg;
  return (lighter + 0.05) / (darker + 0.05);
}
