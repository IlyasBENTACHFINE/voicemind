import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The central microphone button. Idle: soft breathing halo. Active: halo
/// reacts to the live input level. Respects reduced-motion settings.
class MicButton extends StatefulWidget {
  const MicButton({
    super.key,
    required this.onPressed,
    this.size = 84,
    this.level = 0,
    this.active = false,
    this.icon,
    required this.semanticLabel,
  });

  final VoidCallback? onPressed;
  final double size;
  final double level; // 0..1 live amplitude
  final bool active;
  final IconData? icon;
  final String semanticLabel;

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: AnimatedBuilder(
          animation: _breath,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_breath.value);
            final halo = widget.active
                ? 0.18 + widget.level * 0.55
                : 0.08 + t * 0.08;
            return SizedBox(
              width: s * 1.7,
              height: s * 1.7,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: s * (1.0 + halo),
                    height: s * (1.0 + halo),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(
                        alpha: widget.active ? 0.18 : 0.12,
                      ),
                    ),
                  ),
                  AnimatedScale(
                    scale: _pressed ? 0.94 : 1,
                    duration: Motion.of(context, Motion.fast),
                    child: Container(
                      width: s,
                      height: s,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primary, AppColors.secondary],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.icon ?? Icons.mic_rounded,
                        color: Colors.white,
                        size: s * 0.42,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Real-time waveform: a scrolling history of amplitude samples rendered as
/// rounded bars mirrored around the center line.
class LiveWaveform extends StatelessWidget {
  const LiveWaveform({
    super.key,
    required this.samples,
    this.height = 96,
    this.color,
    this.paused = false,
  });

  final List<double> samples; // newest last, 0..1
  final double height;
  final Color? color;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _WaveformPainter(
            samples: samples,
            color: paused ? c.withValues(alpha: 0.35) : c,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.samples,
    required this.color,
    required this.rtl,
  });

  final List<double> samples;
  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const barWidth = 4.0;
    const gap = 3.0;
    final maxBars = (size.width / (barWidth + gap)).floor();
    final data = samples.length > maxBars
        ? samples.sublist(samples.length - maxBars)
        : samples;
    final mid = size.height / 2;
    final paint = Paint()..color = color;
    final idle = Paint()..color = color.withValues(alpha: 0.18);
    for (var i = 0; i < maxBars; i++) {
      final dataIndex = i - (maxBars - data.length);
      final x = rtl
          ? size.width - (i + 1) * (barWidth + gap)
          : i * (barWidth + gap);
      if (dataIndex < 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, mid - 1.5, barWidth, 3),
            const Radius.circular(2),
          ),
          idle,
        );
        continue;
      }
      final v = data[dataIndex].clamp(0.0, 1.0);
      final h = math.max(3.0, v * size.height * 0.95);
      // Older bars fade out slightly for depth.
      final age = (dataIndex / math.max(1, data.length - 1));
      paint.color = color.withValues(alpha: 0.35 + 0.65 * age);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, mid - h / 2, barWidth, h),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.samples != samples ||
      old.color != color ||
      old.samples.length != samples.length;
}

/// Brand mark: a speech bubble whose interior is a three-bar waveform.
class VoiceMindLogo extends StatelessWidget {
  const VoiceMindLogo({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _LogoPainter()),
  );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Rect.fromLTWH(0, 0, s, s);
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.primary, AppColors.secondary],
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(s * 0.28)),
      bg,
    );
    final white = Paint()..color = Colors.white;
    final bars = [0.30, 0.52, 0.38];
    final bw = s * 0.11;
    final gap = s * 0.07;
    final total = bars.length * bw + (bars.length - 1) * gap;
    var x = (s - total) / 2;
    for (var i = 0; i < bars.length; i++) {
      final h = s * bars[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, (s - h) / 2, bw, h),
          Radius.circular(bw / 2),
        ),
        white,
      );
      x += bw + gap;
    }
    // Accent dot: the "mind" spark.
    canvas.drawCircle(
      Offset(s * 0.76, s * 0.25),
      s * 0.06,
      Paint()..color = AppColors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
