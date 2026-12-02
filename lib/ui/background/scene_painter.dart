import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:material_ui/material_ui.dart';

import '../weather_theme.dart';

/// Parameter adegan latar. Semua nilai sudah dihitung dari data BMKG.
class SceneSpec {
  const SceneSpec({
    required this.kind,
    required this.phase,
    required this.cloudCover,
    required this.precipitation,
    required this.hour,
  });

  final WeatherKind kind;
  final DayPhase phase;

  /// Tutupan awan 0-100.
  final int cloudCover;

  /// Curah hujan mm (dipakai untuk jumlah partikel hujan).
  final double precipitation;

  /// Jam setempat dengan pecahan (mis. 13.5), untuk posisi matahari.
  final double hour;

  bool get isNight => phase == DayPhase.night;

  int get rainCount {
    if (kind == WeatherKind.thunder) return 150;
    if (kind != WeatherKind.rain) return 0;
    if (precipitation >= 5) return 150;
    if (precipitation >= 1) return 100;
    return 60;
  }

  int get cloudCount {
    switch (kind) {
      case WeatherKind.fog:
        return 0;
      case WeatherKind.cloudy:
      case WeatherKind.rain:
      case WeatherKind.thunder:
        return 5;
      case WeatherKind.clear:
        return (cloudCover / 25).round().clamp(0, 4);
    }
  }

  int get starCount => kind == WeatherKind.clear ? 70 : 40;

  bool get showStars =>
      isNight && (kind == WeatherKind.clear || kind == WeatherKind.cloudy);
}

class _Cloud {
  _Cloud(this.y, this.scale, this.speed, this.x0, this.opacity);
  final double y; // 0..1 tinggi layar
  final double scale; // lebar awan relatif terhadap lebar layar
  final double speed; // px per detik
  final double x0; // 0..1
  final double opacity;
}

class _Star {
  _Star(this.x, this.y, this.r, this.speed, this.phase);
  final double x;
  final double y;
  final double r;
  final double speed;
  final double phase;
}

class _Drop {
  _Drop(this.x, this.y, this.speed, this.length);
  final double x;
  final double y;
  final double speed;
  final double length;
}

/// Seluruh adegan digambar oleh satu painter yang dipicu satu ticker
/// bersama ([time], dalam detik). Tata letak acak memakai seed tetap supaya
/// stabil saat widget dibangun ulang.
class ScenePainter extends CustomPainter {
  ScenePainter({required this.spec, required ValueListenable<double> time})
      : _time = time,
        super(repaint: time) {
    final rnd = math.Random(7);
    final n = spec.cloudCount;
    final dark = spec.kind == WeatherKind.rain || spec.kind == WeatherKind.thunder;
    _clouds = [
      for (var i = 0; i < n; i++)
        _Cloud(
          0.06 + rnd.nextDouble() * 0.38,
          0.45 + rnd.nextDouble() * 0.45,
          6 + rnd.nextDouble() * 16,
          rnd.nextDouble(),
          // Opasitas 0.5 - 0.9; awan tipis di langit cerah.
          (spec.kind == WeatherKind.clear ? 0.5 : 0.65) +
              rnd.nextDouble() * (dark ? 0.25 : 0.25),
        ),
    ];
    _stars = [
      for (var i = 0; i < spec.starCount; i++)
        _Star(
          rnd.nextDouble(),
          rnd.nextDouble() * 0.6,
          0.6 + rnd.nextDouble() * 1.2,
          0.6 + rnd.nextDouble() * 1.8,
          rnd.nextDouble() * math.pi * 2,
        ),
    ];
    _drops = [
      for (var i = 0; i < spec.rainCount; i++)
        _Drop(
          rnd.nextDouble(),
          rnd.nextDouble(),
          0.7 + rnd.nextDouble() * 0.6,
          14 + rnd.nextDouble() * 14,
        ),
    ];
    final cloudTint = dark
        ? const Color(0xFF8A94A6)
        : spec.isNight
            ? const Color(0xFFB8C4DC)
            : const Color(0xFFFFFFFF);
    _cloudShaders = [
      for (final c in _clouds)
        ui.Gradient.radial(
          Offset.zero,
          1,
          [
            cloudTint.withValues(alpha: c.opacity),
            cloudTint.withValues(alpha: c.opacity * 0.5),
            cloudTint.withValues(alpha: 0),
          ],
          const [0, 0.55, 1],
        ),
    ];
  }

  final SceneSpec spec;
  final ValueListenable<double> _time;

  late final List<_Cloud> _clouds;
  late final List<_Star> _stars;
  late final List<_Drop> _drops;
  late final List<ui.Shader> _cloudShaders;

  static const double _rainTilt = 0.2;

  @override
  void paint(Canvas canvas, Size size) {
    final t = _time.value;
    if (spec.showStars) _paintStars(canvas, size, t);
    if (!spec.isNight && spec.kind == WeatherKind.clear) {
      _paintSun(canvas, size, t);
    }
    if (spec.isNight && spec.kind == WeatherKind.clear) {
      _paintMoon(canvas, size);
    }
    _paintClouds(canvas, size, t);
    if (spec.kind == WeatherKind.fog) _paintFog(canvas, size, t);
    if (spec.rainCount > 0) _paintRain(canvas, size, t);
    if (spec.kind == WeatherKind.thunder) _paintLightning(canvas, size, t);
  }

  void _paintStars(Canvas canvas, Size size, double t) {
    final paint = Paint();
    for (final s in _stars) {
      final tw = 0.5 + 0.5 * math.sin(t * s.speed + s.phase);
      paint.color = Colors.white.withValues(alpha: 0.25 + 0.75 * tw);
      canvas.drawCircle(
        Offset(s.x * size.width, s.y * size.height),
        s.r,
        paint,
      );
    }
  }

  void _paintSun(Canvas canvas, Size size, double t) {
    final progress = ((spec.hour - 6) / 12).clamp(0.0, 1.0);
    final cx = size.width * (0.18 + 0.64 * progress);
    final cy = size.height * (0.30 - 0.14 * math.sin(math.pi * progress));
    final center = Offset(cx, cy);
    final base = size.shortestSide;
    final warm = spec.phase == DayPhase.evening || spec.phase == DayPhase.morning;
    final core = warm ? const Color(0xFFFFD27A) : const Color(0xFFFFF3C4);
    final glow = Paint()
      ..shader = ui.Gradient.radial(
        center,
        base * 0.55,
        [
          core.withValues(alpha: 0.55),
          core.withValues(alpha: 0.18),
          core.withValues(alpha: 0),
        ],
        const [0, 0.35, 1],
      );
    canvas.drawCircle(center, base * 0.55, glow);

    final rays = Paint()
      ..color = core.withValues(alpha: 0.35)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final rot = t * 0.06;
    final r0 = base * 0.13;
    final r1 = base * 0.2;
    for (var i = 0; i < 12; i++) {
      final a = rot + i * math.pi / 6;
      canvas.drawLine(
        center + Offset(math.cos(a), math.sin(a)) * r0,
        center + Offset(math.cos(a), math.sin(a)) * r1,
        rays,
      );
    }
    canvas.drawCircle(center, base * 0.1, Paint()..color = core);
  }

  void _paintMoon(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.75, size.height * 0.16);
    final base = size.shortestSide;
    canvas.drawCircle(
      center,
      base * 0.3,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          base * 0.3,
          [const Color(0x55DCE6FF), const Color(0x00DCE6FF)],
        ),
    );
    canvas.drawCircle(center, base * 0.055, Paint()..color = const Color(0xFFF1F4FF));
  }

  void _paintClouds(Canvas canvas, Size size, double t) {
    final paint = Paint();
    for (var i = 0; i < _clouds.length; i++) {
      final c = _clouds[i];
      final w = size.shortestSide * 1.2 * c.scale;
      final span = size.width + w * 2;
      final x = ((c.x0 * span + t * c.speed) % span) - w;
      final y = size.height * c.y;
      paint.shader = _cloudShaders[i];
      // Awan = beberapa lingkaran lembut berlapis.
      final r = w * 0.28;
      for (final o in const [
        Offset(-0.55, 0.05),
        Offset(-0.2, -0.12),
        Offset(0.2, -0.05),
        Offset(0.55, 0.06),
        Offset(0, 0.1),
      ]) {
        canvas.save();
        canvas.translate(x + w * 0.5 + o.dx * w * 0.5, y + o.dy * w * 0.5);
        canvas.scale(r, r * 0.72);
        canvas.drawCircle(Offset.zero, 1, paint);
        canvas.restore();
      }
    }
  }

  void _paintFog(Canvas canvas, Size size, double t) {
    final tint = spec.isNight ? const Color(0xFFB9C2D4) : const Color(0xFFFFFFFF);
    for (var i = 0; i < 3; i++) {
      final bandH = size.height * 0.34;
      final y = size.height * (0.12 + i * 0.27);
      final dx = math.sin(t * (0.05 + i * 0.02) + i * 2) * size.width * 0.15;
      final rect = Rect.fromLTWH(-size.width * 0.25 + dx, y, size.width * 1.5, bandH);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topCenter,
            rect.bottomCenter,
            [
              tint.withValues(alpha: 0),
              tint.withValues(alpha: 0.32),
              tint.withValues(alpha: 0),
            ],
            const [0, 0.5, 1],
          ),
      );
    }
  }

  void _paintRain(Canvas canvas, Size size, double t) {
    final scale = size.height / 800;
    final pts = <Offset>[];
    for (final d in _drops) {
      final len = d.length * scale.clamp(0.6, 1.6);
      final travel = size.height + len;
      final y = (d.y * travel + t * d.speed * 1000 * scale) % travel - len;
      final x = d.x * (size.width + _rainTilt * size.height) - y * _rainTilt;
      final dir = const Offset(-_rainTilt, 1) / math.sqrt(1 + _rainTilt * _rainTilt);
      pts
        ..add(Offset(x, y))
        ..add(Offset(x, y) + dir * len);
    }
    canvas.drawPoints(
      ui.PointMode.lines,
      pts,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Kilatan setiap ~10 dtk (jarak antar kilatan 7-13 dtk).
  void _paintLightning(Canvas canvas, Size size, double t) {
    const period = 10.0;
    final idx = (t / period).floor();
    final rnd = math.Random(idx * 7919 + 13);
    final start = idx * period + rnd.nextDouble() * 3;
    final local = t - start;
    if (local < 0 || local > 0.7) return;

    double flash;
    if (local < 0.08) {
      flash = 1;
    } else if (local < 0.16) {
      flash = 0.15;
    } else if (local < 0.26) {
      flash = 0.8;
    } else {
      flash = (1 - (local - 0.26) / 0.44).clamp(0.0, 1.0) * 0.4;
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white.withValues(alpha: 0.28 * flash),
    );

    if (local < 0.3) {
      final bolt = Path();
      var x = size.width * (0.2 + rnd.nextDouble() * 0.6);
      var y = 0.0;
      bolt.moveTo(x, y);
      final branchAt = 3 + rnd.nextInt(3);
      final segs = 9;
      double bx = 0, by = 0;
      for (var i = 0; i < segs; i++) {
        x += (rnd.nextDouble() - 0.5) * size.width * 0.14;
        y += size.height * 0.5 / segs;
        bolt.lineTo(x, y);
        if (i == branchAt) {
          bx = x;
          by = y;
        }
      }
      final branch = Path()..moveTo(bx, by);
      var qx = bx;
      var qy = by;
      for (var i = 0; i < 4; i++) {
        qx += (rnd.nextDouble() - 0.3) * size.width * 0.12;
        qy += size.height * 0.05;
        branch.lineTo(qx, qy);
      }
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFCBD8FF).withValues(alpha: 0.5 * flash)
        ..strokeWidth = 6;
      final core = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: flash)
        ..strokeWidth = 2;
      canvas
        ..drawPath(bolt, glow)
        ..drawPath(bolt, core)
        ..drawPath(branch, glow)
        ..drawPath(branch, core);
    }
  }

  @override
  bool shouldRepaint(ScenePainter old) => old.spec != spec;
}
