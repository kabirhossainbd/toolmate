import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_ui.dart';
import '../style.dart';

/// Tactile press micro-interaction wrapper giving cards & buttons spring feel.
class AppScaleTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptics;

  const AppScaleTap({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.965,
    this.enableHaptics = false,
  });

  @override
  State<AppScaleTap> createState() => _AppScaleTapState();
}

class _AppScaleTapState extends State<AppScaleTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              if (widget.enableHaptics) {
                HapticFeedback.selectionClick();
              }
            },
      onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Elastic spring dialog container shared across Toolmate screens.
class AppAnimatedDialogShell extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double maxWidth;

  const AppAnimatedDialogShell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.accentColor,
    this.maxWidth = 380,
  });

  @override
  State<AppAnimatedDialogShell> createState() => _AppAnimatedDialogShellState();
}

class _AppAnimatedDialogShellState extends State<AppAnimatedDialogShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..forward();
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.accentColor ?? AppUi.brandDeep;

    return Center(
      child: FadeTransition(
        opacity: _opacity,
        child: ScaleTransition(
          scale: _scale,
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.maxWidth),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: AppUi.cardSurface(context),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.28 : 0.16),
                    width: 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.16),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable animated confirmation dialog with gradient icon badge and spring pop.
class AppConfirmDialog {
  AppConfirmDialog._();

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
    Color accentColor = AppUi.brandDeep,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
  }) async {
    final color = isDestructive ? AppUi.brandCoral : accentColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss dialog',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) {
        return AppAnimatedDialogShell(
          accentColor: color,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: AppUi.accentGradient(color),
                  shape: BoxShape.circle,
                  boxShadow: AppUi.softGlow(color, opacity: 0.34),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: openSansBold.copyWith(
                  fontSize: 18,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: openSansRegular.copyWith(
                  fontSize: 13.5,
                  color: isDark ? Colors.white70 : Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: Text(cancelLabel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: color),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: Text(
                        confirmLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
    return result == true;
  }
}

/// Sleek orbital ring loader with optional status caption.
class AppOrbitalLoader extends StatefulWidget {
  final double size;
  final Color color;
  final IconData icon;
  final String? label;

  const AppOrbitalLoader({
    super.key,
    this.size = 58,
    this.color = AppUi.brandDeep,
    this.icon = Icons.bolt_rounded,
    this.label,
  });

  @override
  State<AppOrbitalLoader> createState() => _AppOrbitalLoaderState();
}

class _AppOrbitalLoaderState extends State<AppOrbitalLoader>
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final pulse =
                0.92 + 0.08 * math.sin(_controller.value * 2 * math.pi);
            return SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.square(widget.size),
                    painter: _OrbitalPainter(
                      progress: _controller.value,
                      color: widget.color,
                    ),
                  ),
                  Transform.scale(
                    scale: pulse,
                    child: Container(
                      width: widget.size * 0.54,
                      height: widget.size * 0.54,
                      decoration: BoxDecoration(
                        gradient: AppUi.accentGradient(widget.color),
                        shape: BoxShape.circle,
                        boxShadow: AppUi.softGlow(widget.color, opacity: 0.35),
                      ),
                      child: Icon(
                        widget.icon,
                        color: Colors.white,
                        size: widget.size * 0.27,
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
          Text(
            widget.label!,
            textAlign: TextAlign.center,
            style: openSansMedium.copyWith(
              fontSize: 13,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ],
      ],
    );
  }
}

class _OrbitalPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _OrbitalPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide / 2) - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color.withValues(alpha: 0.16),
    );

    final start = progress * 2 * math.pi;
    const sweep = 1.65 * math.pi;
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + sweep,
          colors: [
            color.withValues(alpha: 0.0),
            color.withValues(alpha: 0.65),
            color,
          ],
          transform: GradientRotation(start),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitalPainter oldDelegate) =>
      progress != oldDelegate.progress || color != oldDelegate.color;
}

/// Circular liquid wave sphere + progress arc + animated tabular percentage counter.
class AppLiquidCircularProgress extends StatefulWidget {
  final double progress;
  final double size;
  final Color color;
  final String? subtitle;
  final bool darkBackground;

  const AppLiquidCircularProgress({
    super.key,
    required this.progress,
    this.size = 152,
    this.color = Colors.white,
    this.subtitle,
    this.darkBackground = true,
  });

  @override
  State<AppLiquidCircularProgress> createState() =>
      _AppLiquidCircularProgressState();
}

class _AppLiquidCircularProgressState extends State<AppLiquidCircularProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.progress.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: target),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final pct = (value * 100).toStringAsFixed(1);
        final textColor = widget.darkBackground ? Colors.white : Colors.black87;
        final subColor = widget.darkBackground
            ? Colors.white.withValues(alpha: 0.8)
            : Colors.black54;

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _waveController,
            builder: (context, _) {
              return CustomPaint(
                painter: _LiquidSphereArcPainter(
                  progress: value,
                  phase: _waveController.value * 2 * math.pi,
                  color: widget.color,
                  darkBackground: widget.darkBackground,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$pct%',
                        style: openSansNumeric.copyWith(
                          fontSize: widget.size * 0.19,
                          color: textColor,
                        ),
                      ),
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle!,
                          style: openSansMedium.copyWith(
                            fontSize: 12,
                            color: subColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _LiquidSphereArcPainter extends CustomPainter {
  final double progress;
  final double phase;
  final Color color;
  final bool darkBackground;

  const _LiquidSphereArcPainter({
    required this.progress,
    required this.phase,
    required this.color,
    required this.darkBackground,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerRadius = (size.shortestSide / 2) - 5;
    final innerRadius = outerRadius - 8;

    // Inner circular wave pool
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: innerRadius)),
    );
    canvas.drawCircle(
      center,
      innerRadius,
      Paint()
        ..color = darkBackground
            ? Colors.white.withValues(alpha: 0.1)
            : color.withValues(alpha: 0.08),
    );

    final topY = center.dy + innerRadius;
    final fillHeight = innerRadius * 2 * progress.clamp(0.03, 1.0);
    final baseY = topY - fillHeight;
    final leftX = center.dx - innerRadius;
    final width = innerRadius * 2;

    if (progress > 0.0) {
      final backWave = Path()..moveTo(leftX, topY);
      for (double dx = 0; dx <= width; dx += 4) {
        final dy = math.sin((dx / width) * 2 * math.pi + phase + 1.4) * 5.0;
        backWave.lineTo(leftX + dx, baseY + dy);
      }
      backWave
        ..lineTo(leftX + width, topY)
        ..close();
      canvas.drawPath(
        backWave,
        Paint()..color = color.withValues(alpha: darkBackground ? 0.22 : 0.24),
      );

      final frontWave = Path()..moveTo(leftX, topY);
      for (double dx = 0; dx <= width; dx += 4) {
        final dy = math.sin((dx / width) * 2 * math.pi - phase) * 4.5;
        frontWave.lineTo(leftX + dx, baseY + dy);
      }
      frontWave
        ..lineTo(leftX + width, topY)
        ..close();
      canvas.drawPath(
        frontWave,
        Paint()..color = color.withValues(alpha: darkBackground ? 0.36 : 0.42),
      );
    }
    canvas.restore();

    // Outer track + arc
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = darkBackground
            ? Colors.white.withValues(alpha: 0.2)
            : color.withValues(alpha: 0.15),
    );

    if (progress > 0.005) {
      final arcRect = Rect.fromCircle(center: center, radius: outerRadius);
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidSphereArcPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      phase != oldDelegate.phase ||
      color != oldDelegate.color;
}
