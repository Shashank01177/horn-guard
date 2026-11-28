import 'package:flutter/material.dart';

class HornIndicator extends StatefulWidget {
  final bool isListening;
  final bool hornDetected;
  final double size;

  const HornIndicator({
    super.key,
    this.isListening = false,
    this.hornDetected = false,
    this.size = 180.0,
  });

  @override
  State<HornIndicator> createState() => _HornIndicatorState();
}

class _HornIndicatorState extends State<HornIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _animationDuration,
    );
    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
    _syncAnimation();
  }

  Duration get _animationDuration => widget.hornDetected
      ? const Duration(milliseconds: 300)
      : const Duration(milliseconds: 1200);

  void _syncAnimation() {
    _controller.duration = _animationDuration;
    if (widget.hornDetected || widget.isListening) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void didUpdateWidget(covariant HornIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isListening != widget.isListening ||
        oldWidget.hornDetected != widget.hornDetected) {
      _syncAnimation();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor;
    final IconData iconData;

    if (widget.hornDetected) {
      primaryColor = Colors.red;
      iconData = Icons.campaign;
    } else if (widget.isListening) {
      primaryColor = Colors.blue;
      iconData = Icons.mic;
    } else {
      primaryColor = Colors.grey;
      iconData = Icons.mic;
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final bool isActive = widget.hornDetected || widget.isListening;
          final double scale = isActive ? _pulseAnimation.value : 1.0;
          final double outerOpacity = widget.hornDetected
              ? 0.25 + (0.45 * _controller.value)
              : widget.isListening
                  ? 0.15 + (0.25 * _controller.value)
                  : 0.12;
          final double innerOpacity = widget.hornDetected
              ? 0.65 + (0.35 * _controller.value)
              : widget.isListening
                  ? 0.85
                  : 0.25;

          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: scale,
                child: Container(
                  width: widget.size * 0.85,
                  height: widget.size * 0.85,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primaryColor.withOpacity(outerOpacity),
                  ),
                ),
              ),
              Container(
                width: widget.size * 0.62,
                height: widget.size * 0.62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primaryColor.withOpacity(innerOpacity),
                  border: Border.all(
                    color: primaryColor,
                    width: 3.0,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.4),
                            blurRadius: 18.0,
                            spreadRadius: 2.0,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  iconData,
                  size: widget.size * 0.3,
                  color: isActive ? Colors.white : Colors.grey.shade400,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}