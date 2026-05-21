import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class Particle {
  Offset position;
  Offset velocity;
  final Color color;
  final double maxRadius;
  double radius;
  double life = 1.0; 
  final double decay;

  Particle({
    required this.position,
    required this.velocity,
    required this.color,
    required this.maxRadius,
    required this.decay,
  }) : radius = maxRadius;

  void update() {
    position += velocity;
    // Apply slight friction and gravity simulation
    velocity = Offset(velocity.dx * 0.95, velocity.dy * 0.95 + 0.16);
    life -= decay;
    radius = max(0.0, maxRadius * life);
  }
}

class ParticleBurstOverlay extends StatefulWidget {
  final Widget child;
  const ParticleBurstOverlay({super.key, required this.child});

  static void spawn(BuildContext context, Offset position, {bool isExpense = true}) {
    final state = context.findAncestorStateOfType<_ParticleBurstOverlayState>();
    state?.spawnParticles(position, isExpense);
  }

  @override
  State<ParticleBurstOverlay> createState() => _ParticleBurstOverlayState();
}

class _ParticleBurstOverlayState extends State<ParticleBurstOverlay> with SingleTickerProviderStateMixin {
  final List<Particle> _particles = [];
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      if (_particles.isEmpty) {
        _ticker.stop();
        return;
      }
      setState(() {
        for (var p in _particles) {
          p.update();
        }
        _particles.removeWhere((p) => p.life <= 0);
      });
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void spawnParticles(Offset position, bool isExpense) {
    final random = Random();
    final count = 35;
    final particles = <Particle>[];
    final color = isExpense ? Colors.redAccent : const Color(0xFF10B981);

    for (int i = 0; i < count; i++) {
      final angle = random.nextDouble() * 2 * pi;
      final speed = 1.5 + random.nextDouble() * 6.0;
      final velocity = Offset(cos(angle) * speed, sin(angle) * speed - 1.5);
      particles.add(
        Particle(
          position: position,
          velocity: velocity,
          color: color.withOpacity(0.7 + random.nextDouble() * 0.3),
          maxRadius: 2.0 + random.nextDouble() * 5.0,
          decay: 0.015 + random.nextDouble() * 0.02,
        ),
      );
    }

    setState(() {
      _particles.addAll(particles);
    });

    if (!_ticker.isTicking) {
      _ticker.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_particles.isNotEmpty)
          IgnorePointer(
            child: CustomPaint(
              size: Size.infinite,
              painter: _ParticlePainter(particles: _particles),
            ),
          ),
      ],
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  _ParticlePainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (var p in particles) {
      paint.color = p.color.withOpacity((p.life).clamp(0.0, 1.0));
      canvas.drawCircle(p.position, p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => true;
}
