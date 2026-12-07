import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/app_ui.dart';
import '../../../core/style.dart';

const _kBlue = AppUi.brandDeep;

/// Smooth scale + fade entrance wrapper for all custom downloader dialogs.
class AnimatedDialogShell extends StatefulWidget {
  final Widget child;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const AnimatedDialogShell({
    super.key,
    required this.child,
    this.backgroundColor,
    this.padding = const EdgeInsets.all(24),
    this.borderRadius = 24,
  });

  @override
  State<AnimatedDialogShell> createState() => _AnimatedDialogShellState();
}

class _AnimatedDialogShellState extends State<AnimatedDialogShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _scale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = widget.backgroundColor ??
        (isDark ? const Color(0xFF141821) : Colors.white);

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(
          scale: _scale,
          child: Dialog(
            backgroundColor: bg,
            elevation: 16,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              side: BorderSide(
                color: isDark ? Colors.white12 : Colors.grey.shade200,
              ),
            ),
            child: Padding(
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom orbital-ring + pulsing icon loader with optional animated text label.
class CustomAnimatedLoader extends StatefulWidget {
  final double size;
  final Color color;
  final IconData icon;
  final String? label;
  final TextStyle? labelStyle;

  const CustomAnimatedLoader({
    super.key,
    this.size = 56,
    this.color = _kBlue,
    this.icon = Icons.downloading_rounded,
    this.label,
    this.labelStyle,
  });

  @override
  State<CustomAnimatedLoader> createState() => _CustomAnimatedLoaderState();
}

class _CustomAnimatedLoaderState extends State<CustomAnimatedLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final pulse = 0.88 + 0.14 * math.sin(t * 2 * math.pi);
            return SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.square(widget.size),
                    painter: _OrbitalLoaderPainter(
                      progress: t,
                      color: widget.color,
                    ),
                  ),
                  Transform.scale(
                    scale: pulse,
                    child: Container(
                      width: widget.size * 0.54,
                      height: widget.size * 0.54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppUi.accentGradient(widget.color),
                        boxShadow: AppUi.softGlow(widget.color, opacity: 0.35),
                      ),
                      child: Icon(
                        widget.icon,
                        color: Colors.white,
                        size: widget.size * 0.28,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              widget.label!,
              key: ValueKey(widget.label),
              textAlign: TextAlign.center,
              style: widget.labelStyle ??
                  openSansSemiBold.copyWith(
                    fontSize: 13,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white70
                        : Colors.black87,
                  ),
            ),
          ),
        ],
      ],
    );
  }
}

class _OrbitalLoaderPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _OrbitalLoaderPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide / 2) - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..color = color.withValues(alpha: 0.16);
    canvas.drawCircle(center, radius, trackPaint);

    final startAngle = progress * 2 * math.pi;
    final sweep = 1.65 * math.pi;
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweep,
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.65),
          color,
        ],
        transform: GradientRotation(startAngle),
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _OrbitalLoaderPainter oldDelegate) =>
      progress != oldDelegate.progress || color != oldDelegate.color;
}

/// Smooth custom linear progress bar with shimmer sweep, animated icon, and text.
class MotionProgressBar extends StatefulWidget {
  final double progress;
  final Color color;
  final double height;
  final String? leadingText;
  final String? trailingText;
  final IconData? icon;
  final bool indeterminate;
  final bool animate;

  const MotionProgressBar({
    super.key,
    required this.progress,
    this.color = _kBlue,
    this.height = 8,
    this.leadingText,
    this.trailingText,
    this.icon,
    this.indeterminate = false,
    this.animate = true,
  });

  @override
  State<MotionProgressBar> createState() => _MotionProgressBarState();
}

class _MotionProgressBarState extends State<MotionProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  bool get _shouldAnimate => widget.animate || widget.indeterminate;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (_shouldAnimate) {
      _shimmerController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant MotionProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate && !_shimmerController.isAnimating) {
      _shimmerController.repeat();
    } else if (!_shouldAnimate && _shimmerController.isAnimating) {
      _shimmerController.stop();
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clamped = widget.progress.clamp(0.0, 1.0);
    final trackColor = isDark ? Colors.white10 : Colors.grey.shade200;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.leadingText != null ||
            widget.trailingText != null ||
            widget.icon != null) ...[
          Row(
            children: [
              if (widget.icon != null) ...[
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    widget.icon,
                    key: ValueKey(widget.icon),
                    size: 15,
                    color: widget.color,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (widget.leadingText != null)
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Align(
                      key: ValueKey(widget.leadingText),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.leadingText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: openSansSemiBold.copyWith(
                          fontSize: 11.5,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.trailingText != null)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    widget.trailingText!,
                    key: ValueKey(widget.trailingText),
                    style: openSansBold.copyWith(
                      fontSize: 11.5,
                      color: widget.color,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        if (!_shouldAnimate)
          ClipRRect(
            borderRadius: BorderRadius.circular(widget.height),
            child: Container(
              height: widget.height,
              width: double.infinity,
              color: trackColor,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: clamped,
                heightFactor: 1.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(widget.height),
                  ),
                ),
              ),
            ),
          )
        else
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: clamped),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            builder: (context, animatedValue, _) {
              return AnimatedBuilder(
                animation: _shimmerController,
                builder: (context, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(widget.height),
                    child: Container(
                      height: widget.height,
                      width: double.infinity,
                      color: trackColor,
                      child: CustomPaint(
                        painter: _MotionLinearBarPainter(
                          progress: animatedValue,
                          shimmer: _shimmerController.value,
                          color: widget.color,
                          indeterminate: widget.indeterminate,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

class _MotionLinearBarPainter extends CustomPainter {
  final double progress;
  final double shimmer;
  final Color color;
  final bool indeterminate;

  const _MotionLinearBarPainter({
    required this.progress,
    required this.shimmer,
    required this.color,
    required this.indeterminate,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final light = Color.lerp(color, Colors.lightBlueAccent, 0.45)!;
    final crest = Color.lerp(color, Colors.white, 0.42)!;

    if (indeterminate) {
      final segWidth = size.width * 0.42;
      final left = (size.width + segWidth) * shimmer - segWidth;
      final rect = Rect.fromLTWH(left, 0, segWidth, size.height);
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(size.height));
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0.08),
            color,
            light,
            color.withValues(alpha: 0.08),
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect, paint);
      return;
    }

    final fillWidth = (size.width * progress).clamp(0.0, size.width);
    if (fillWidth <= 0) return;

    final fillRect = Rect.fromLTWH(0, 0, fillWidth, size.height);
    final fillRRect = RRect.fromRectAndRadius(
      fillRect,
      Radius.circular(size.height),
    );

    canvas.save();
    canvas.clipRRect(fillRRect);

    // Base fluid gradient
    final basePaint = Paint()
      ..shader = LinearGradient(
        colors: [color, light],
      ).createShader(fillRect);
    canvas.drawRect(fillRect, basePaint);

    // Overlapping animated liquid wave ribbon inside the bar
    final wavePhase = shimmer * 2 * math.pi;
    final wavePath = Path()..moveTo(0, size.height);
    final amp = (size.height * 0.24).clamp(1.2, 3.0);
    final baseY = size.height * 0.52;
    for (double x = 0; x <= fillWidth; x += 4) {
      final y = baseY + math.sin((x / 18.0) - wavePhase) * amp;
      wavePath.lineTo(x, y);
    }
    wavePath
      ..lineTo(fillWidth, size.height)
      ..close();

    final wavePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          crest.withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0.16),
        ],
      ).createShader(fillRect);
    canvas.drawPath(wavePath, wavePaint);

    // Fluid shimmer surge moving left -> right
    final highlightX = (fillWidth + 40) * shimmer - 20;
    final glowRect = Rect.fromLTWH(highlightX - 24, 0, 48, size.height);
    final glowPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.45),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(glowRect);
    canvas.drawRect(glowRect, glowPaint);

    // Soft glowing meniscus bead at the leading fluid tip
    if (fillWidth > 6 && progress < 0.995) {
      final tipPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawCircle(
        Offset(fillWidth - 2, size.height / 2),
        size.height * 0.48,
        tipPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MotionLinearBarPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      shimmer != oldDelegate.shimmer ||
      color != oldDelegate.color ||
      indeterminate != oldDelegate.indeterminate;
}

/// Custom liquid-wave sphere + glowing orbital progress ring with animated icon
/// and smoothly interpolated percentage text.
class MotionCircularProgress extends StatefulWidget {
  final double progress;
  final double size;
  final Color color;
  final IconData icon;
  final String subtitle;

  const MotionCircularProgress({
    super.key,
    required this.progress,
    this.size = 154,
    this.color = _kBlue,
    this.icon = Icons.arrow_downward_rounded,
    this.subtitle = '',
  });

  @override
  State<MotionCircularProgress> createState() => _MotionCircularProgressState();
}

class _MotionCircularProgressState extends State<MotionCircularProgress>
    with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clamped = widget.progress.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: clamped),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, animatedProgress, _) {
        final percent = (animatedProgress * 100).round();
        return AnimatedBuilder(
          animation: Listenable.merge([_waveController, _pulseController]),
          builder: (context, _) {
            final bounceY = -2.5 + 5.0 * _pulseController.value;
            final ringGlow = 0.25 + 0.3 * _pulseController.value;
            final onLiquid = animatedProgress > 0.52;
            final textColor = onLiquid
                ? Colors.white
                : (isDark ? Colors.white : Colors.black87);
            final subColor = onLiquid
                ? Colors.white.withValues(alpha: 0.85)
                : (isDark ? Colors.white60 : Colors.grey.shade600);

            return SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Rising liquid wave sphere inside the ring
                  CustomPaint(
                    size: Size.square(widget.size),
                    painter: _LiquidWaveSpherePainter(
                      progress: animatedProgress,
                      wavePhase: _waveController.value,
                      color: widget.color,
                      isDark: isDark,
                    ),
                  ),
                  // Outer glowing orbital arc
                  CustomPaint(
                    size: Size.square(widget.size),
                    painter: _MotionRingPainter(
                      progress: animatedProgress,
                      spin: _pulseController.value,
                      color: widget.color,
                      trackColor: isDark ? Colors.white12 : Colors.grey.shade200,
                      glowAlpha: ringGlow,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.translate(
                        offset: Offset(0, bounceY),
                        child: Icon(
                          widget.icon,
                          color: onLiquid ? Colors.white : widget.color,
                          size: 28,
                          shadows: onLiquid
                              ? [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$percent%',
                        style: openSansExtraBold.copyWith(
                          color: textColor,
                          fontSize: 25,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(
                                alpha: onLiquid ? 0.3 : 0.08,
                              ),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      if (widget.subtitle.isNotEmpty)
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: Text(
                            widget.subtitle,
                            key: ValueKey(widget.subtitle),
                            style: openSansSemiBold.copyWith(
                              color: subColor,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _LiquidWaveSpherePainter extends CustomPainter {
  final double progress;
  final double wavePhase;
  final Color color;
  final bool isDark;

  const _LiquidWaveSpherePainter({
    required this.progress,
    required this.wavePhase,
    required this.color,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final innerRadius = (size.shortestSide / 2) - 10.0;
    if (innerRadius <= 0) return;

    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
    final sphereClip = Path()..addOval(innerRect);

    canvas.save();
    canvas.clipPath(sphereClip);

    // Subtle spherical background well
    final bgPaint = Paint()
      ..color = color.withValues(alpha: isDark ? 0.08 : 0.05);
    canvas.drawRect(innerRect, bgPaint);

    // Keep subtle fluid motion visible even at 0%
    final effectiveFill = progress <= 0.0 ? 0.14 : (0.1 + 0.9 * progress);
    final baseY = innerRect.bottom - (innerRect.height * effectiveFill);
    final waveAmp = progress >= 0.99
        ? 1.5
        : (5.5 * (1.0 - (progress - 0.5).abs() * 0.45));
    final phaseRad = wavePhase * 2 * math.pi;

    final light = Color.lerp(color, Colors.lightBlueAccent, 0.45)!;

    // Back translucent wave moving opposite phase
    final backPath = Path()..moveTo(innerRect.left, innerRect.bottom);
    for (double x = innerRect.left; x <= innerRect.right; x += 2) {
      final norm = (x - innerRect.left) / innerRect.width;
      final y = baseY +
          math.cos((norm * 2 * math.pi) - phaseRad) * (waveAmp * 0.9);
      backPath.lineTo(x, y);
    }
    backPath
      ..lineTo(innerRect.right, innerRect.bottom)
      ..close();

    canvas.drawPath(
      backPath,
      Paint()..color = light.withValues(alpha: 0.36),
    );

    // Front rich gradient liquid wave
    final frontPath = Path()..moveTo(innerRect.left, innerRect.bottom);
    for (double x = innerRect.left; x <= innerRect.right; x += 2) {
      final norm = (x - innerRect.left) / innerRect.width;
      final y =
          baseY + math.sin((norm * 2.2 * math.pi) + phaseRad) * waveAmp;
      frontPath.lineTo(x, y);
    }
    frontPath
      ..lineTo(innerRect.right, innerRect.bottom)
      ..close();

    final frontPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          light.withValues(alpha: 0.78),
          color.withValues(alpha: 0.92),
        ],
      ).createShader(innerRect);
    canvas.drawPath(frontPath, frontPaint);

    // Subtle rising micro-bubbles inside the liquid
    if (effectiveFill > 0.18) {
      final bubblePaint = Paint()..color = Colors.white.withValues(alpha: 0.32);
      for (var i = 0; i < 3; i++) {
        final bProg = (wavePhase + i * 0.33) % 1.0;
        final bx = innerRect.left + innerRect.width * (0.28 + i * 0.22);
        final by =
            innerRect.bottom - ((innerRect.bottom - baseY) * bProg);
        if (by > baseY + 6) {
          canvas.drawCircle(Offset(bx, by), 2.2 + (i % 2), bubblePaint);
        }
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidWaveSpherePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      wavePhase != oldDelegate.wavePhase ||
      color != oldDelegate.color ||
      isDark != oldDelegate.isDark;
}

class _MotionRingPainter extends CustomPainter {
  final double progress;
  final double spin;
  final Color color;
  final Color trackColor;
  final double glowAlpha;

  const _MotionRingPainter({
    required this.progress,
    required this.spin,
    required this.color,
    required this.trackColor,
    required this.glowAlpha,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final stroke = 10.0;
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    final light = Color.lerp(color, Colors.lightBlueAccent, 0.4)!;
    final startAngle = -math.pi / 2 + (progress <= 0 ? spin * math.pi : 0);
    final sweep = progress > 0
        ? (2 * math.pi * progress).clamp(0.08, 2 * math.pi)
        : 0.75 * math.pi;

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 4
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: glowAlpha * 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawArc(rect, startAngle, sweep, false, glowPaint);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweep,
        colors: [color, light],
        transform: GradientRotation(startAngle),
      ).createShader(rect);
    canvas.drawArc(rect, startAngle, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _MotionRingPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      spin != oldDelegate.spin ||
      color != oldDelegate.color ||
      glowAlpha != oldDelegate.glowAlpha;
}
