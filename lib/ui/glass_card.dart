import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'weather_theme.dart';

/// Menandai subpohon berlatar terang: kartu kaca memakai tint gelap.
class LightSurface extends InheritedWidget {
  const LightSurface({super.key, required this.light, required super.child});

  final bool light;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LightSurface>()?.light ??
      false;

  @override
  bool updateShouldNotify(LightSurface old) => light != old.light;
}

/// Kartu kaca: putih 14% + blur 20 + garis tepi putih 22% (STYLE.md).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: LightSurface.of(context) ? lightCardTint : darkCardTint,
            borderRadius: radius,
            border: Border.all(color: const Color(0x38FFFFFF)),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
