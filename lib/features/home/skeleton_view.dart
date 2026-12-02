import 'package:material_ui/material_ui.dart';

import '../../ui/glass_card.dart';

/// Kerangka layar utama saat data dimuat. Berdenyut pelan; statis bila
/// pengaturan sistem "kurangi animasi" aktif.
class SkeletonView extends StatefulWidget {
  const SkeletonView({super.key});

  @override
  State<SkeletonView> createState() => _SkeletonViewState();
}

class _SkeletonViewState extends State<SkeletonView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 56;
    return Semantics(
      label: 'Memuat data cuaca',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Opacity(
            opacity: 0.55 + 0.45 * _c.value,
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16, top, 16, 16),
              children: const [
                Align(alignment: Alignment.centerLeft, child: _Bar(width: 150, height: 24)),
                SizedBox(height: 8),
                Align(alignment: Alignment.centerLeft, child: _Bar(width: 190, height: 14)),
                SizedBox(height: 32),
                Center(child: _Bar(width: 96, height: 96, round: true)),
                SizedBox(height: 16),
                Center(child: _Bar(width: 170, height: 84)),
                SizedBox(height: 12),
                Center(child: _Bar(width: 130, height: 18)),
                SizedBox(height: 32),
                GlassCard(child: SizedBox(height: 120)),
                SizedBox(height: 12),
                GlassCard(child: SizedBox(height: 150)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.height, this.round = false});

  final double width;
  final double height;
  final bool round;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0x38FFFFFF),
        borderRadius: BorderRadius.circular(round ? height / 2 : 12),
      ),
    );
  }
}
