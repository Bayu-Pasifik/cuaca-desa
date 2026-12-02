import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../glass_card.dart';
import '../weather_theme.dart';
import 'scene_painter.dart';

/// Latar cuaca: gradien dengan cross-fade 1 dtk, ditambah adegan animasi
/// (matahari, awan, hujan, petir, bintang, kabut) bila animasi aktif.
///
/// Satu [Ticker] bersama menggerakkan seluruh adegan lewat satu
/// [CustomPaint] di dalam satu [RepaintBoundary]. Mode hemat daya atau
/// pengaturan sistem "kurangi animasi" membuat latar menjadi gradien statis.
class WeatherBackground extends StatefulWidget {
  const WeatherBackground({
    super.key,
    required this.spec,
    required this.powerSave,
    required this.child,
  });

  final SceneSpec spec;
  final bool powerSave;
  final Widget child;

  @override
  State<WeatherBackground> createState() => _WeatherBackgroundState();
}

class _WeatherBackgroundState extends State<WeatherBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _time.value = elapsed.inMicroseconds / 1e6;
    });
  }

  bool get _animate =>
      !widget.powerSave && !MediaQuery.disableAnimationsOf(context);

  void _syncTicker() {
    if (_animate) {
      if (!_ticker.isActive) _ticker.start();
    } else {
      if (_ticker.isActive) _ticker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(WeatherBackground old) {
    super.didUpdateWidget(old);
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final colors = gradientFor(spec.kind, spec.phase);
    final light = isLightBackground(spec.kind, spec.phase);
    final scrim = scrimAlphaFor(spec.kind, spec.phase);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_animate)
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: ScenePainter(spec: spec, time: _time),
                  size: Size.infinite,
                ),
              ),
            ),
          // Lapisan gelap tipis di latar terang agar kontras teks >= 4.5:1.
          AnimatedContainer(
            duration: const Duration(milliseconds: 1000),
            color: Color.fromRGBO(0, 0, 0, scrim),
            child: LightSurface(light: light, child: widget.child),
          ),
        ],
      ),
    );
  }
}
