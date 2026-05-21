import 'package:flutter/material.dart';

class SpringSwipeDismissible extends StatefulWidget {
  final Widget child;
  final VoidCallback onDismissed;

  const SpringSwipeDismissible({
    required Key key,
    required this.child,
    required this.onDismissed,
  }) : super(key: key);

  @override
  State<SpringSwipeDismissible> createState() => _SpringSwipeDismissibleState();
}

class _SpringSwipeDismissibleState extends State<SpringSwipeDismissible> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;
  double _dragOffset = 0.0;
  bool _isDismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _animation = _controller.drive(Tween<double>(begin: 0.0, end: 0.0));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (_isDismissed) return;
    setState(() {
      _dragOffset += details.primaryDelta!;
      if (_dragOffset > 0) _dragOffset = 0; // Lock right swipes
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_isDismissed) return;

    final threshold = -MediaQuery.of(context).size.width * 0.35;
    if (_dragOffset < threshold) {
      // Complete dismissal
      final finalOffset = -MediaQuery.of(context).size.width;
      _animation = Tween<double>(
        begin: _dragOffset,
        end: finalOffset,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

      _controller.forward(from: 0.0).then((_) {
        setState(() {
          _isDismissed = true;
        });
        widget.onDismissed();
      });
    } else {
      // Spring back bounce
      _animation = Tween<double>(
        begin: _dragOffset,
        end: 0.0,
      ).animate(CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack, // Beautiful spring physics curves
      ));

      _controller.forward(from: 0.0);
      _controller.addListener(_updateOffsetListener);
    }
  }

  void _updateOffsetListener() {
    setState(() {
      _dragOffset = _animation.value;
    });
    if (_controller.isCompleted) {
      _controller.removeListener(_updateOffsetListener);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isDismissed) return const SizedBox.shrink();

    final screenWidth = MediaQuery.of(context).size.width;
    final swipeRatio = (_dragOffset.abs() / screenWidth).clamp(0.0, 1.0);

    return GestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          // Spring background actions
          Positioned.fill(
            child: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16.0),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity((swipeRatio * 1.5).clamp(0.0, 1.0)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Opacity(
                opacity: (swipeRatio * 3.0).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: (0.7 + (swipeRatio * 0.7)).clamp(0.7, 1.3),
                  child: const Icon(
                    Icons.delete_sweep,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
          // Swiping card
          Transform.translate(
            offset: Offset(_dragOffset, 0.0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
