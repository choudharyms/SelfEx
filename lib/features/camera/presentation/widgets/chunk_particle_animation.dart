// chunk_particle_animation.dart — Selfex signature "chunks absorbed into cloud" animation
// PRD.md §6.4: Chunk-Flow Particle Animation
// "Small square/rectangular 'chunk' particles flow from shutter toward breathing cloud icon"

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class ChunkParticleAnimation extends StatefulWidget {
  const ChunkParticleAnimation({super.key});

  @override
  State<ChunkParticleAnimation> createState() => _ChunkParticleAnimationState();
}

class _ChunkParticleAnimationState extends State<ChunkParticleAnimation>
    with TickerProviderStateMixin {
  final List<_ParticleController> _particles = [];
  final _random = math.Random();
  late AnimationController _spawnController;

  @override
  void initState() {
    super.initState();
    _spawnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _spawnParticle();
          _spawnController.forward(from: 0);
        }
      });

    // Spawn first particle after short delay
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _spawnParticle();
        _spawnController.forward();
      }
    });
  }

  void _spawnParticle() {
    if (!mounted) return;
    final controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1200 + _random.nextInt(400)),
    );

    final particle = _ParticleController(
      controller: controller,
      offsetX: (_random.nextDouble() - 0.5) * 40,
    );

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) {
          setState(() => _particles.remove(particle));
          particle.controller.dispose();
        }
      }
    });

    setState(() => _particles.add(particle));
    controller.forward();
  }

  @override
  void dispose() {
    _spawnController.dispose();
    for (final p in _particles) {
      p.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: _particles
            .map((p) => _ParticleWidget(particle: p))
            .toList(),
      ),
    );
  }
}

class _ParticleController {
  final AnimationController controller;
  final double offsetX;

  _ParticleController({required this.controller, required this.offsetX});
}

class _ParticleWidget extends AnimatedWidget {
  final _ParticleController particle;

  _ParticleWidget({required this.particle})
      : super(listenable: particle.controller);

  @override
  Widget build(BuildContext context) {
    final t = particle.controller.value;
    final size = MediaQuery.of(context).size;

    // Start near shutter (bottom-center), end near cloud (top-left)
    final startX = size.width / 2 + particle.offsetX;
    final startY = size.height - 160.0;
    final endX = size.width * 0.15;
    const endY = 60.0;

    // Curved path using bezier interpolation
    final cx = startX - (startX - endX) * 0.3;
    final cy = startY - 200;

    final x = _bezier(startX, cx, endX, t);
    final y = _bezier(startY, cy, endY, t);
    final opacity = t < 0.7 ? 1.0 : (1.0 - t) / 0.3;
    final scale = 1.0 - t * 0.3;

    return Positioned(
      left: x - 4,
      top: y - 4,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: scale,
          child: Container(
            width: 8,
            height: 5,
            decoration: BoxDecoration(
              color: context.colors.accent.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }

  double _bezier(double p0, double p1, double p2, double t) {
    return (1 - t) * (1 - t) * p0 + 2 * (1 - t) * t * p1 + t * t * p2;
  }
}
