import 'package:material_ui/material_ui.dart';

import '../controllers/theme_controller.dart';
import '../theme.dart';

/// Bare top-bar theme icon (amber sun / blue moon / half-and-half
/// Auto, no text or chrome) opening a dropdown with icon + label
/// and a checkmark on the active mode.
class ThemePicker extends StatelessWidget {
  const ThemePicker({required this.controller, super.key});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ThemeMode>(
      tooltip: 'Theme',
      icon: ThemeModeIcon(mode: controller.mode),
      onSelected: controller.setMode,
      itemBuilder: (context) {
        return <PopupMenuEntry<ThemeMode>>[
          _item(ThemeMode.light, 'Light'),
          _item(ThemeMode.dark, 'Dark'),
          _item(ThemeMode.system, 'Auto'),
        ];
      },
    );
  }

  PopupMenuItem<ThemeMode> _item(ThemeMode mode, String label) {
    final active = controller.mode == mode;
    return PopupMenuItem<ThemeMode>(
      value: mode,
      child: Row(
        children: <Widget>[
          ThemeModeIcon(mode: mode),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          if (active) const Icon(Icons.check, size: 18),
        ],
      ),
    );
  }
}

/// The mode glyph: amber sun for Light, blue moon for Dark, and a
/// half-amber / half-blue circle for Auto.
class ThemeModeIcon extends StatelessWidget {
  const ThemeModeIcon({required this.mode, super.key});

  final ThemeMode mode;

  @override
  Widget build(BuildContext context) {
    return switch (mode) {
      ThemeMode.light => const Icon(
        Icons.light_mode,
        color: WizardPalette.lightIcon,
      ),
      ThemeMode.dark => const Icon(
        Icons.dark_mode,
        color: WizardPalette.darkIcon,
      ),
      ThemeMode.system => const SizedBox(
        width: 24,
        height: 24,
        child: CustomPaint(painter: _HalfAndHalfPainter()),
      ),
    };
  }
}

class _HalfAndHalfPainter extends CustomPainter {
  const _HalfAndHalfPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.shortestSide / 2 - 1;
    final circle = Rect.fromCircle(center: center, radius: radius);
    // Left half amber, right half blue.
    canvas.drawArc(
      circle,
      1.5708, // start at bottom
      3.1416, // sweep the left half
      true,
      Paint()..color = WizardPalette.lightIcon,
    );
    canvas.drawArc(
      circle,
      -1.5708, // start at top
      3.1416, // sweep the right half
      true,
      Paint()..color = WizardPalette.darkIcon,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = WizardPalette.seed,
    );
  }

  @override
  bool shouldRepaint(_HalfAndHalfPainter oldDelegate) => false;
}
