import 'package:flutter/material.dart';

class LiquidNavItem {
  final IconData filledIcon;
  final IconData outlinedIcon;

  const LiquidNavItem({
    required this.filledIcon,
    required this.outlinedIcon,
  });
}

/// Custom liquid water-drop bottom navigation bar with balanced spacing
/// between the top water drop and raised icons, accurate multi-item layout,
/// and responsive non-blocking transitions.
class LiquidNavBar extends StatefulWidget {
  final List<LiquidNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final Color backgroundColor;
  final Color waterDropColor;
  final Color? inactiveIconColor;
  final double iconSize;
  final double? bottomPadding;
  final double contentHeight;

  const LiquidNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
    this.backgroundColor = Colors.white,
    this.waterDropColor = const Color(0xFF1565C0),
    this.inactiveIconColor,
    this.iconSize = 26.0,
    this.bottomPadding,
    this.contentHeight = 49.0,
  }) : assert(items.length >= 2, 'At least 2 items are required');

  @override
  State<LiquidNavBar> createState() => _LiquidNavBarState();
}

class _LiquidNavBarState extends State<LiquidNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late int _previousIndex;

  @override
  void initState() {
    super.initState();
    _previousIndex = widget.selectedIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant LiquidNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      _previousIndex = oldWidget.selectedIndex;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding =
        widget.bottomPadding ?? MediaQuery.paddingOf(context).bottom;
    final barHeight = widget.contentHeight + bottomPadding;
    final inactiveColor = widget.inactiveIconColor ?? widget.waterDropColor;

    return Container(
      height: barHeight,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : Colors.black.withValues(alpha: 0.05),
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / widget.items.length;
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final dropletEndY =
                  widget.contentHeight - (widget.iconSize / 2) - 5.0;

              return Stack(
                children: [
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Row(
                      children: List.generate(widget.items.length, (index) {
                        final item = widget.items[index];
                        final isSelected = widget.selectedIndex == index;
                        return _LiquidNavButton(
                          width: itemWidth,
                          height: barHeight,
                          bottomPadding: bottomPadding,
                          iconSize: widget.iconSize,
                          filledIcon: item.filledIcon,
                          outlinedIcon: item.outlinedIcon,
                          activeColor: widget.waterDropColor,
                          inactiveColor: inactiveColor,
                          isSelected: isSelected,
                          progress: t,
                          onTap: () => widget.onItemSelected(index),
                        );
                      }),
                    ),
                  ),
                  _RunningDrop(
                    itemWidth: itemWidth,
                    selectedIndex: widget.selectedIndex,
                    previousIndex: _previousIndex,
                    color: widget.waterDropColor,
                    controller: _controller,
                    dropletEndY: dropletEndY,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _LiquidNavButton extends StatelessWidget {
  final double width;
  final double height;
  final double bottomPadding;
  final double iconSize;
  final IconData filledIcon;
  final IconData outlinedIcon;
  final Color activeColor;
  final Color inactiveColor;
  final bool isSelected;
  final double progress;
  final VoidCallback onTap;

  const _LiquidNavButton({
    required this.width,
    required this.height,
    required this.bottomPadding,
    required this.iconSize,
    required this.filledIcon,
    required this.outlinedIcon,
    required this.activeColor,
    required this.inactiveColor,
    required this.isSelected,
    required this.progress,
    required this.onTap,
  });

  double _interval(double begin, double end) {
    if (progress <= begin) return 0.0;
    if (progress >= end) return 1.0;
    return (progress - begin) / (end - begin);
  }

  @override
  Widget build(BuildContext context) {
    final reveal = _interval(0.55, 1.0);
    final bottomScale = isSelected ? 1.0 - (0.3 * reveal) : 1.0;
    final topScale = 0.7 + (0.3 * reveal);
    final clipRadius = 30.0 * _interval(0.60, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: height,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomPadding),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Transform.scale(
                scale: bottomScale,
                child: Opacity(
                  opacity: isSelected && progress > 0.8 ? 0.0 : 1.0,
                  child: Icon(
                    outlinedIcon,
                    size: iconSize,
                    color: inactiveColor,
                  ),
                ),
              ),
              IgnorePointer(
                child: Transform.scale(
                  scale: topScale,
                  child: ClipOval(
                    clipper: _IconCircleClipper(radius: clipRadius),
                    child: Opacity(
                      opacity: isSelected && progress > 0.6 ? 1.0 : 0.0,
                      child: Icon(
                        filledIcon,
                        size: iconSize,
                        color: activeColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RunningDrop extends StatelessWidget {
  final double itemWidth;
  final int selectedIndex;
  final int previousIndex;
  final Color color;
  final AnimationController controller;
  final double dropletEndY;

  const _RunningDrop({
    required this.itemWidth,
    required this.selectedIndex,
    required this.previousIndex,
    required this.color,
    required this.controller,
    required this.dropletEndY,
  });

  @override
  Widget build(BuildContext context) {
    final t = controller.value;
    final slideProgress = Curves.easeInOutCubic.transform(
      (t / 0.35).clamp(0.0, 1.0),
    );
    final xOffset =
        (previousIndex + (selectedIndex - previousIndex) * slideProgress) *
            itemWidth;

    final double dropWidth;
    final double dropHeight;
    if (t <= 0.45) {
      final p = ((t - 0.30) / 0.15).clamp(0.0, 1.0);
      dropWidth = 72.0 - (16.0 * p);
      dropHeight = 16.0 + (8.0 * p);
    } else {
      final p = ((t - 0.45) / 0.15).clamp(0.0, 1.0);
      dropWidth = 56.0 + (16.0 * p);
      dropHeight = 24.0 - (8.0 * p);
    }

    final dropletProgress = ((t - 0.40) / 0.30).clamp(0.0, 1.0);
    final dropletY = 5.0 + ((dropletEndY - 5.0) * dropletProgress);

    return Transform.translate(
      offset: Offset(xOffset, 0),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          SizedBox(
            width: itemWidth,
            child: UnconstrainedBox(
              child: SizedBox(
                width: dropWidth,
                height: dropHeight,
                child: CustomPaint(
                  size: Size.zero,
                  painter: _WaterDropPainter(color),
                ),
              ),
            ),
          ),
          if (t >= 0.40 && t <= 0.65)
            Transform.translate(
              offset: Offset(0, dropletY),
              child: Container(
                width: 9.0,
                height: 9.0,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WaterDropPainter extends CustomPainter {
  final Color color;

  const _WaterDropPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..cubicTo(
        size.width * 0.239841,
        size.height * 0.06489535,
        size.width * 0.285956,
        size.height * 0.4886860,
        size.width * 0.42016,
        size.height * 0.8271512,
      )
      ..cubicTo(
        size.width * 0.467771,
        size.height * 0.9466628,
        size.width * 0.530574,
        size.height * 0.9472209,
        size.width * 0.578344,
        size.height * 0.8285814,
      )
      ..cubicTo(
        size.width * 0.7185669,
        size.height * 0.4786744,
        size.width * 0.757325,
        size.height * 0.06629070,
        size.width * 0.999682,
        0,
      )
      ..lineTo(0, 0)
      ..close();

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = color;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WaterDropPainter oldDelegate) =>
      color != oldDelegate.color;
}

class _IconCircleClipper extends CustomClipper<Rect> {
  final double radius;

  const _IconCircleClipper({required this.radius});

  @override
  Rect getClip(Size size) {
    return Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: radius,
    );
  }

  @override
  bool shouldReclip(covariant _IconCircleClipper oldClipper) =>
      radius != oldClipper.radius;
}
