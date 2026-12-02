import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings.dart';
import '../../core/weather_exception.dart';
import '../../data/model/region.dart';
import '../../data/model/weather_forecast.dart';
import '../../ui/background/scene_painter.dart';
import '../../ui/background/weather_background.dart';
import '../../ui/glass_card.dart';
import '../../ui/text_styles.dart';
import '../../ui/weather_theme.dart';
import 'forecast_controller.dart';
import 'skeleton_view.dart';

// Alat uji: flutter run --dart-define=BG_KIND=thunder --dart-define=BG_PHASE=night
// (kind: clear|cloudy|rain|thunder|fog, phase: morning|noon|evening|night).
// Kosong di build normal.
const String _bgKind = String.fromEnvironment('BG_KIND');
const String _bgPhase = String.fromEnvironment('BG_PHASE');
final WeatherKind? _debugKind = WeatherKind.values
    .cast<WeatherKind?>()
    .firstWhere((k) => k!.name == _bgKind, orElse: () => null);
final DayPhase? _debugPhase = DayPhase.values.cast<DayPhase?>().firstWhere(
  (p) => p!.name == _bgPhase,
  orElse: () => null,
);

const double _screenPadding = 16;
const double _cardGap = 12;

/// Satu halaman cuaca untuk satu lokasi.
class ForecastView extends ConsumerWidget {
  const ForecastView({super.key, required this.region});

  final Region region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(forecastProvider(region.adm4));
    return state.when(
      loading: () => const _Background(
        colors: [Color(0xFF0B1D3A), Color(0xFF2B3F73)],
        light: false,
        child: SkeletonView(),
      ),
      error: (e, _) => _Background(
        colors: const [Color(0xFF1A2338), Color(0xFF394862)],
        light: false,
        child: _ErrorState(
          error: e,
          onRetry: () =>
              ref.read(forecastProvider(region.adm4).notifier).refresh(),
        ),
      ),
      data: (f) => _Loaded(region: region, forecast: f),
    );
  }
}

class _Background extends StatelessWidget {
  const _Background({
    required this.colors,
    required this.light,
    required this.child,
  });

  final List<Color> colors;
  final bool light;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: DecoratedBox(
        // Lapisan gelap tipis di latar terang agar kontras teks >= 4.5:1.
        decoration: BoxDecoration(
          color: light ? const Color(0x1F000000) : const Color(0x00000000),
        ),
        child: child,
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  WeatherErrorType get _type => error is WeatherException
      ? (error as WeatherException).type
      : WeatherErrorType.unknown;

  IconData get _icon {
    switch (_type) {
      case WeatherErrorType.offline:
        return Icons.wifi_off;
      case WeatherErrorType.timeout:
        return Icons.hourglass_empty;
      case WeatherErrorType.notFound:
        return Icons.location_off;
      case WeatherErrorType.empty:
        return Icons.cloud_queue;
      case WeatherErrorType.server:
      case WeatherErrorType.unknown:
        return Icons.cloud_off;
    }
  }

  String get _hint {
    switch (_type) {
      case WeatherErrorType.offline:
        return 'Sambungkan ke internet lalu coba lagi. Data terakhir akan '
            'tampil otomatis jika sudah pernah dimuat.';
      case WeatherErrorType.notFound:
        return 'Coba pilih desa lain lewat tombol lokasi di kanan atas.';
      default:
        return 'Coba lagi sebentar lagi.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, size: 64, color: Colors.white),
            const SizedBox(height: 16),
            Text(
              error is WeatherException
                  ? (error as WeatherException).message
                  : 'Gagal memuat cuaca.',
              textAlign: TextAlign.center,
              style: AppText.bodyMedium.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(_hint, textAlign: TextAlign.center, style: AppText.secondary),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

class _Loaded extends ConsumerWidget {
  const _Loaded({required this.region, required this.forecast});

  final Region region;
  final WeatherForecast forecast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Muat ulang tiap menit agar fase hari (pagi/siang/sore/malam) berganti.
    ref.watch(minuteProvider);
    final settings = ref.watch(settingsProvider);
    final powerSave = settings.powerSave;
    final f = settings.fahrenheit;
    final localNow = forecast.localNow();
    final current = forecast.current();
    final phase = _debugPhase ?? phaseOf(localNow.hour);
    final kind = _debugKind ?? kindOf(current);
    final night = phase == DayPhase.night;
    final today = _dateOnly(localNow);
    var todayEntries = [
      for (final e in forecast.entries)
        if (_dateOnly(e.localTime) == today) e,
    ];
    if (todayEntries.isEmpty) todayEntries = forecast.days.first;
    final high = todayEntries.map((e) => e.temperature).reduce(_max);
    final low = todayEntries.map((e) => e.temperature).reduce(_min);

    return WeatherBackground(
      powerSave: powerSave,
      spec: SceneSpec(
        kind: kind,
        phase: phase,
        cloudCover: current.cloudCover,
        precipitation: current.precipitation,
        hour: localNow.hour + localNow.minute / 60,
      ),
      child: RefreshIndicator(
        color: const Color(0xFF4FD1C5),
        onRefresh: () async {
          final err = await ref
              .read(forecastProvider(region.adm4).notifier)
              .refresh();
          if (err != null && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  err is WeatherException
                      ? err.message
                      : 'Gagal memperbarui data.',
                ),
              ),
            );
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            _screenPadding,
            MediaQuery.paddingOf(context).top + 56,
            _screenPadding,
            MediaQuery.paddingOf(context).bottom + _screenPadding,
          ),
          children: [
            _Header(region: region),
            const SizedBox(height: 8),
            _Hero(
              entry: current,
              night: night,
              high: high,
              low: low,
              bob: powerSave,
              fahrenheit: f,
            ),
            if (forecast.offline) ...[
              const SizedBox(height: _cardGap),
              _OfflineBanner(forecast: forecast),
            ],
            const SizedBox(height: 24),
            _HourlyCard(forecast: forecast, fahrenheit: f),
            const SizedBox(height: _cardGap),
            _DailyCard(forecast: forecast, today: today, fahrenheit: f),
            const SizedBox(height: _cardGap),
            _DetailGrid(entry: current),
            const SizedBox(height: 24),
            _Footer(forecast: forecast),
          ],
        ),
      ),
    );
  }
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
double _max(double a, double b) => a > b ? a : b;
double _min(double a, double b) => a < b ? a : b;

/// Suhu dalam satuan pilihan; data BMKG selalu °C.
String _deg(double celsius, bool fahrenheit) {
  final v = fahrenheit ? celsius * 9 / 5 + 32 : celsius;
  return '${v.round()}°';
}

class _Header extends StatelessWidget {
  const _Header({required this.region});

  final Region region;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(region.name, style: AppText.title),
        const SizedBox(height: 2),
        Text(region.subtitle, style: AppText.secondary),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.entry,
    required this.night,
    required this.high,
    required this.low,
    required this.bob,
    required this.fahrenheit,
  });

  final ForecastEntry entry;
  final bool night;
  final double high;
  final double low;

  /// Mode hemat daya: satu ikon kecil bergerak pelan sebagai ganti latar.
  final bool bob;
  final bool fahrenheit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          _BobbingIcon(
            enabled: bob,
            child: Icon(
              iconFor(entry, night: night),
              size: 96,
              color: Colors.white,
              semanticLabel: semanticLabel(entry),
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            label:
                'Suhu ${_deg(entry.temperature, fahrenheit)} '
                '${fahrenheit ? 'Fahrenheit' : 'Celsius'}',
            child: ExcludeSemantics(
              child: _AnimatedTemp(
                celsius: entry.temperature,
                fahrenheit: fahrenheit,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            entry.description,
            style: AppText.bodyMedium.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            'Tertinggi ${_deg(high, fahrenheit)}  ·  '
            'Terendah ${_deg(low, fahrenheit)}',
            style: AppText.secondary,
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.forecast});

  final WeatherForecast forecast;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('HH:mm').format(forecast.fetchedAt);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 20, color: Color(0xFFF6AD55)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Offline. Menampilkan data pukul $time.',
              style: AppText.body.copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, this.icon);

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppText.secondaryColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text.toUpperCase(),
              style: AppText.sectionTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _HourlyCard extends StatelessWidget {
  const _HourlyCard({required this.forecast, required this.fahrenheit});

  final WeatherForecast forecast;
  final bool fahrenheit;

  @override
  Widget build(BuildContext context) {
    final items = forecast.upcoming(hours: 24);
    final offset = forecast.location.utcOffset;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Per 3 jam', Icons.schedule),
          SizedBox(
            height:
                124 +
                80 *
                    (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(
                      0.0,
                      1.0,
                    ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final e = items[i];
                final hour = e.utcTime.add(offset).hour;
                final night = phaseOf(hour) == DayPhase.night;
                return SizedBox(
                  width:
                      60 +
                      32 *
                          (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(
                            0.0,
                            1.0,
                          ),
                  child: Column(
                    children: [
                      Text(
                        i == 0
                            ? 'Kini'
                            : DateFormat('HH:mm').format(e.localTime),
                        style: AppText.numberSecondary,
                      ),
                      const SizedBox(height: 8),
                      Icon(
                        iconFor(e, night: night),
                        size: 32,
                        color: Colors.white,
                        semanticLabel: semanticLabel(e),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _deg(e.temperature, fahrenheit),
                        style: AppText.number,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        e.precipitation > 0 ? '${_mm(e.precipitation)} mm' : '',
                        style: AppText.numberSecondary.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _mm(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

int _severity(WeatherKind k) {
  switch (k) {
    case WeatherKind.clear:
      return 0;
    case WeatherKind.cloudy:
      return 1;
    case WeatherKind.fog:
      return 2;
    case WeatherKind.rain:
      return 3;
    case WeatherKind.thunder:
      return 4;
  }
}

class _DayRow {
  const _DayRow(this.date, this.entries);
  final DateTime date;
  final List<ForecastEntry> entries;

  double get high => entries.map((e) => e.temperature).reduce(_max);
  double get low => entries.map((e) => e.temperature).reduce(_min);

  /// Entri yang mewakili hari: cuaca paling berat; seri dipilih yang
  /// paling dekat tengah hari.
  ForecastEntry get summary {
    var best = entries.first;
    for (final e in entries) {
      final s = _severity(kindOf(e));
      final b = _severity(kindOf(best));
      if (s > b ||
          (s == b &&
              (e.localTime.hour - 12).abs() <
                  (best.localTime.hour - 12).abs())) {
        best = e;
      }
    }
    return best;
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({
    required this.forecast,
    required this.today,
    required this.fahrenheit,
  });

  final WeatherForecast forecast;
  final DateTime today;
  final bool fahrenheit;

  String _label(DateTime d) {
    final diff = d.difference(today).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    return DateFormat('EEEE', 'id_ID').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final byDate = <DateTime, List<ForecastEntry>>{};
    for (final e in forecast.entries) {
      byDate.putIfAbsent(_dateOnly(e.localTime), () => []).add(e);
    }
    final rows = [
      for (final k in byDate.keys.toList()..sort()) _DayRow(k, byDate[k]!),
    ].take(3).toList();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Prakiraan 3 hari', Icons.calendar_month),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0x33FFFFFF)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 84,
                    child: Text(
                      _label(rows[i].date),
                      style: AppText.bodyMedium,
                    ),
                  ),
                  Icon(
                    iconFor(rows[i].summary, night: false),
                    size: 32,
                    color: Colors.white,
                    semanticLabel: semanticLabel(rows[i].summary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      rows[i].summary.description,
                      style: AppText.secondary,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${_deg(rows[i].low, fahrenheit)} / '
                    '${_deg(rows[i].high, fahrenheit)}',
                    style: AppText.number,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailGrid extends StatelessWidget {
  const _DetailGrid({required this.entry});

  final ForecastEntry entry;

  String get _visibility {
    final text = entry.visibilityText;
    if (text != null && text.isNotEmpty) return text;
    final v = entry.visibility;
    if (v == null) return 'Tidak tersedia';
    // BMKG memberi jarak pandang dalam meter.
    return '${(v / 1000).toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _DetailTile(
        icon: Icons.water_drop_outlined,
        label: 'Kelembapan',
        value: '${entry.humidity}%',
      ),
      _DetailTile(
        icon: Icons.air,
        label: 'Angin',
        value: '${entry.windSpeed.toStringAsFixed(1)} km/j ${entry.windFrom}',
      ),
      _DetailTile(
        icon: Icons.visibility_outlined,
        label: 'Jarak pandang',
        value: _visibility,
      ),
      _DetailTile(
        icon: Icons.cloud_outlined,
        label: 'Tutupan awan',
        value: '${entry.cloudCover}%',
      ),
    ];
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[0]),
              const SizedBox(width: _cardGap),
              Expanded(child: tiles[1]),
            ],
          ),
        ),
        const SizedBox(height: _cardGap),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[2]),
              const SizedBox(width: _cardGap),
              Expanded(child: tiles[3]),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      child: ExcludeSemantics(
        child: GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(label, icon),
              Text(value, style: AppText.bodyMedium.copyWith(fontSize: 18)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.forecast});

  final WeatherForecast forecast;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('HH:mm').format(forecast.fetchedAt);
    final suffix = forecast.offline ? ' · offline' : '';
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Column(
        children: [
          const Text('Sumber data: BMKG', style: AppText.secondary),
          const SizedBox(height: 2),
          Text('Diperbarui pukul $time$suffix', style: AppText.numberSecondary),
        ],
      ),
    );
  }
}

/// Pembaruan tiap menit untuk mengganti fase hari.
final minuteProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now()),
);

class _BobbingIcon extends StatefulWidget {
  const _BobbingIcon({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_BobbingIcon> createState() => _BobbingIconState();
}

class _BobbingIconState extends State<_BobbingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  bool get _run => widget.enabled && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_BobbingIcon old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_run) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, 5 * Curves.easeInOut.transform(_c.value) - 2.5),
        child: child,
      ),
    );
  }
}

/// Angka suhu besar dengan animasi hitung saat nilai berubah (ganti lokasi
/// atau satuan). Saat pertama tampil, menghitung naik dari nilai sedikit
/// lebih rendah.
class _AnimatedTemp extends StatefulWidget {
  const _AnimatedTemp({required this.celsius, required this.fahrenheit});

  final double celsius;
  final bool fahrenheit;

  @override
  State<_AnimatedTemp> createState() => _AnimatedTempState();
}

class _AnimatedTempState extends State<_AnimatedTemp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late double _from;
  late double _to;
  bool _started = false;

  double get _target =>
      widget.fahrenheit ? widget.celsius * 9 / 5 + 32 : widget.celsius;

  @override
  void initState() {
    super.initState();
    _to = _target;
    _from = _to - 10;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  @override
  void didUpdateWidget(_AnimatedTemp old) {
    super.didUpdateWidget(old);
    final next = _target;
    if (next != _to) {
      _from = _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value);
      _to = next;
      if (MediaQuery.disableAnimationsOf(context)) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_c.value);
        final v = _from + (_to - _from) * t;
        return Text('${v.round()}°', style: AppText.hugeTemp);
      },
    );
  }
}
