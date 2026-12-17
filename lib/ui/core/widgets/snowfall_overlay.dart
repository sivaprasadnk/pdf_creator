import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Renders a non-interactive, continuous falling-snow particle overlay over [child].
class SnowfallOverlay extends StatefulWidget {
  const SnowfallOverlay({
    super.key,
    required this.child,
    this.enabled = true,
    this.flakeCount = 55,
  });

  final Widget child;
  final bool enabled;
  final int flakeCount;

  @override
  State<SnowfallOverlay> createState() => _SnowfallOverlayState();
}

class _SnowfallOverlayState extends State<SnowfallOverlay>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final List<_Snowflake> _flakes;
  Duration _lastElapsed = Duration.zero;
  double _timeSeconds = 0;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(20261225);
    _flakes = List.generate(
      widget.flakeCount,
      (_) => _Snowflake(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.6 + rng.nextDouble() * 3.0,
        speedY: 0.045 + rng.nextDouble() * 0.085,
        swayAmplitude: 0.008 + rng.nextDouble() * 0.018,
        swayFrequency: 0.7 + rng.nextDouble() * 1.4,
        phase: rng.nextDouble() * math.pi * 2,
        opacity: 0.45 + rng.nextDouble() * 0.45,
      ),
    );
    _ticker = createTicker(_onTick);
    if (widget.enabled) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(covariant SnowfallOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled) {
      if (widget.enabled) {
        _lastElapsed = Duration.zero;
        if (!_ticker.isActive) _ticker.start();
      } else {
        _ticker.stop();
      }
    }
  }

  void _onTick(Duration elapsed) {
    final dt =
        _lastElapsed == Duration.zero
            ? 1 / 60
            : (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    final clampedDt = dt.clamp(0.0, 0.05);
    _timeSeconds += clampedDt;

    for (final flake in _flakes) {
      flake.y += flake.speedY * clampedDt;
      if (flake.y > 1.04) {
        flake.y = -0.04;
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SnowfallPainter(
                flakes: _flakes,
                timeSeconds: _timeSeconds,
                isDark: isDark,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Snowflake {
  _Snowflake({
    required this.x,
    required this.y,
    required this.radius,
    required this.speedY,
    required this.swayAmplitude,
    required this.swayFrequency,
    required this.phase,
    required this.opacity,
  });

  final double x;
  double y;
  final double radius;
  final double speedY;
  final double swayAmplitude;
  final double swayFrequency;
  final double phase;
  final double opacity;
}

class _SnowfallPainter extends CustomPainter {
  const _SnowfallPainter({
    required this.flakes,
    required this.timeSeconds,
    required this.isDark,
  });

  final List<_Snowflake> flakes;
  final double timeSeconds;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final paint = Paint()..style = PaintingStyle.fill;
    final baseColor =
        isDark ? Colors.white : const Color(0xFF60A5FA);

    for (final flake in flakes) {
      final sway =
          math.sin(timeSeconds * flake.swayFrequency + flake.phase) *
          flake.swayAmplitude;
      final dx = ((flake.x + sway) % 1.0) * size.width;
      final dy = flake.y * size.height;

      paint.color = baseColor.withValues(
        alpha: isDark ? flake.opacity : flake.opacity * 0.65,
      );
      canvas.drawCircle(Offset(dx, dy), flake.radius, paint);

      if (!isDark && flake.radius >= 2.6) {
        paint.color = Colors.white.withValues(alpha: flake.opacity * 0.85);
        canvas.drawCircle(Offset(dx, dy), flake.radius * 0.55, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SnowfallPainter oldDelegate) => true;
}
