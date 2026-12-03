import 'package:flutter/material.dart';

/// Displays tabbed pages with a smooth directional slide + fade transition
/// while keeping built tabs alive and isolated in [RepaintBoundary] layers.
class SmoothTabBody extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;
  final List<int> prewarmIndices;
  final Duration duration;
  final Curve curve;

  const SmoothTabBody({
    super.key,
    required this.currentIndex,
    required this.children,
    this.prewarmIndices = const [],
    this.duration = const Duration(milliseconds: 260),
    this.curve = Curves.easeOutCubic,
  });

  @override
  State<SmoothTabBody> createState() => _SmoothTabBodyState();
}

class _SmoothTabBodyState extends State<SmoothTabBody>
    with SingleTickerProviderStateMixin {
  static const _fullOpacity = AlwaysStoppedAnimation<double>(1.0);
  static const _zeroOffset = AlwaysStoppedAnimation<Offset>(Offset.zero);

  late final AnimationController _controller;
  late final CurvedAnimation _curvedAnimation;
  late List<bool> _built;
  late int _activeIndex;
  int? _previousIndex;

  @override
  void initState() {
    super.initState();
    _activeIndex = widget.currentIndex;
    _built = List<bool>.generate(
      widget.children.length,
      (i) => i == _activeIndex,
    );
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
    _curvedAnimation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed &&
          mounted &&
          _previousIndex != null) {
        setState(() {
          _previousIndex = null;
        });
      }
    });

    if (widget.prewarmIndices.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        bool changed = false;
        for (final idx in widget.prewarmIndices) {
          if (idx >= 0 && idx < _built.length && !_built[idx]) {
            _built[idx] = true;
            changed = true;
          }
        }
        if (changed) {
          setState(() {});
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant SmoothTabBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.children.length != _built.length) {
      _built = List<bool>.generate(
        widget.children.length,
        (i) => i < _built.length ? _built[i] : i == widget.currentIndex,
      );
    }
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.currentIndex != _activeIndex) {
      _previousIndex = _activeIndex;
      _activeIndex = widget.currentIndex;
      if (_activeIndex >= 0 && _activeIndex < _built.length) {
        _built[_activeIndex] = true;
      }
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _curvedAnimation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prev = _previousIndex;
    final forward = prev == null || _activeIndex >= prev;

    return Stack(
      fit: StackFit.expand,
      children: List<Widget>.generate(widget.children.length, (i) {
        if (!_built[i]) {
          return const SizedBox.shrink();
        }

        final isActive = i == _activeIndex;
        final isOutgoing = prev != null && i == prev;
        final isVisible = isActive || isOutgoing;

        final Animation<double> opacity;
        final Animation<Offset> position;

        if (isOutgoing) {
          opacity = Tween<double>(begin: 1.0, end: 0.0).animate(_curvedAnimation);
          position = Tween<Offset>(
            begin: Offset.zero,
            end: Offset(forward ? -0.05 : 0.05, 0.0),
          ).animate(_curvedAnimation);
        } else if (isActive && prev != null) {
          opacity = Tween<double>(begin: 0.0, end: 1.0).animate(_curvedAnimation);
          position = Tween<Offset>(
            begin: Offset(forward ? 0.06 : -0.06, 0.0),
            end: Offset.zero,
          ).animate(_curvedAnimation);
        } else {
          opacity = _fullOpacity;
          position = _zeroOffset;
        }

        return Offstage(
          key: ValueKey<int>(i),
          offstage: !isVisible,
          child: TickerMode(
            enabled: isVisible,
            child: IgnorePointer(
              ignoring: !isActive,
              child: FadeTransition(
                opacity: opacity,
                child: SlideTransition(
                  position: position,
                  child: RepaintBoundary(
                    child: widget.children[i],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
