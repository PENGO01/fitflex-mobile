import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design_tokens.dart';
import '../i18n.dart';

/// Kill switch: `--dart-define=SPLASH_ANIMATION=false`. Off by default under
/// MOCK_AUTH so UAT and widget runs are not delayed by it.
const bool kSplashAnimation = bool.fromEnvironment(
  'SPLASH_ANIMATION',
  defaultValue: !bool.fromEnvironment('MOCK_AUTH'),
);

/// Total length of the logo animation, in seconds.
const double kSplashLogoSeconds = 1.5;
const double _total = 2.3;

double _clamp(double v) => v.clamp(0.0, 1.0);
double _seg(double t, double a, double b) => _clamp((t - a) / (b - a));
double _easeOut(double p) => 1 - math.pow(1 - p, 3).toDouble();
/// The line under the symbol on the splash: the English tagline in
/// English; in Swahili no line at all (owner 2026-10-19: "Pamoja tuna
/// nguvu" removed from the splash, nothing in its place).
String? splashTagline(FFLocale locale) =>
    locale.locale.languageCode == 'sw' ? null : locale.t('splash.tagline');

/// Plays once per cold start over [child], then fades away and is removed.
/// Tap to skip. With "reduce motion" it shows the finished logo briefly.
class KineticSplashGate extends StatefulWidget {
  const KineticSplashGate({
    super.key,
    required this.child,
    this.tagline,
    this.enabled = kSplashAnimation,
  });

  final Widget child;

  /// The line under the symbol; null shows no line (Swahili, owner
  /// 2026-10-19: "Pamoja tuna nguvu" removed, nothing in its place).
  final String? tagline;
  final bool enabled;

  @override
  State<KineticSplashGate> createState() => _KineticSplashGateState();
}

class _KineticSplashGateState extends State<KineticSplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _done = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _done = !widget.enabled;
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (_total * 1000).round()),
    );
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || _done) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // Static logo for a moment, no motion.
      _c.value = kSplashLogoSeconds / _total;
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (mounted) setState(() => _done = true);
      });
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _skip() {
    if (!_done) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _skip,
            child: Semantics(
              label: 'FitFlex',
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final t = _c.value * _total;
                  // Fade the whole splash out over the last 0.35 s.
                  final out = 1 - _seg(t, _total - 0.35, _total);
                  return Opacity(
                    opacity: out,
                    child: _SplashFrame(t: t, tagline: widget.tagline),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SplashFrame extends StatelessWidget {
  const _SplashFrame({required this.t, this.tagline});

  final double t;
  final String? tagline;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final size = math.min(w * 0.34, 160.0);
    final textIn = _easeOut(_seg(t, 1.15, 1.6));
    // The symbol stands alone: the word FITFLEX never shares its setting.
    return ColoredBox(
      color: FFTokens.darkBg,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KineticLogo(t: t, size: size),
            if (tagline case final line?) ...[
              const SizedBox(height: FFTokens.spacingXl),
              Opacity(
                opacity: textIn,
                child: Transform.translate(
                  offset: Offset(0, (1 - textIn) * 8),
                  child: Text(
                    line,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: FFTokens.fontSans,
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The Cut: how the symbol is made, as a pure function of [t] seconds.
///
/// A solid block stands (one gym). The first cut lifts the bar. The second
/// takes the notch out along the 45 degree line, and the F turns lime.
/// One kind of movement, no bounce, ends on the exact mark.
class KineticLogo extends StatelessWidget {
  const KineticLogo({super.key, required this.t, this.size = 160});

  final double t;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _CutPainter(t));
}

class _CutPainter extends CustomPainter {
  const _CutPainter(this.t);

  final double t;

  // The symbol's own geometry (brand kit, 98.45 square).
  static const double _box = 98.45;
  static const double _gap = 5.61;
  static const double _lean = 1.61;

  static Path _poly(List<Offset> p) => Path()..addPolygon(p, true);

  static final Path _block = _poly(const [
    Offset(28.23, 0),
    Offset(98.45, 0),
    Offset(1.61, 92.84),
  ]);
  static final Path _lower = _poly(const [
    Offset(20.71, 26.23),
    Offset(0, 98.45),
    Offset(72.21, 26.23),
  ]);
  static final Path _bar = _poly(const [
    Offset(28.23, 0),
    Offset(22.32, 20.62),
    Offset(77.83, 20.62),
    Offset(98.45, 0),
  ]);
  static final Path _bolt = _poly(const [
    Offset(20.71, 26.23),
    Offset(0, 98.45),
    Offset(31.16, 67.28),
    Offset(37.02, 46.85),
    Offset(51.60, 46.85),
    Offset(72.21, 26.23),
  ]);
  static final Path _notch = _poly(const [
    Offset(31.16, 67.28),
    Offset(37.02, 46.85),
    Offset(51.60, 46.85),
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _box);
    final show = _easeOut(_seg(t, 0.05, 0.3));
    if (show == 0) return;
    final first = _easeOut(_seg(t, 0.4, 0.75));
    final second = _easeOut(_seg(t, 0.75, 1.15));
    final white = Colors.white.withValues(alpha: show);

    final p = Paint()..isAntiAlias = true;
    // Solid until it is cut: no seams before the first cut lands.
    if (first == 0) {
      canvas.drawPath(_block, p..color = white);
      return;
    }
    canvas.drawPath(_bar, p..color = white);

    // Before the first cut the lower piece sits tight against the bar.
    final closed = 1 - first;
    canvas.save();
    canvas.translate(_lean * closed, -_gap * closed);
    canvas.drawPath(
      second == 0 ? _lower : _bolt,
      p..color = Color.lerp(white, FFTokens.volt, _seg(t, 0.85, 1.2))!,
    );
    if (second > 0 && second < 1) {
      canvas.save();
      canvas.translate(26 * second, 26 * second);
      canvas.drawPath(
        _notch,
        p..color = Colors.white.withValues(alpha: show * (1 - second)),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CutPainter old) => old.t != t;
}
