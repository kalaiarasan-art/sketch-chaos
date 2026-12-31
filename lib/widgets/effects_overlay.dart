import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../models/profile_models.dart';

class AnimatedDoodleBackground extends StatefulWidget {
  const AnimatedDoodleBackground({super.key, required this.child});
  final Widget child;

  @override
  State<AnimatedDoodleBackground> createState() => _AnimatedDoodleBackgroundState();
}

class _AnimatedDoodleBackgroundState extends State<AnimatedDoodleBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0D1020), Color(0xFF141A33), Color(0xFF191335)],
            ),
          ),
        ),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => CustomPaint(painter: _BgOrbsPainter(_ctrl.value)),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BgOrbsPainter extends CustomPainter {
  _BgOrbsPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final orbs = [
      (0.18, 0.14, 110.0, const Color(0x28FF5C77)),
      (0.84, 0.22, 125.0, const Color(0x242EE6D6)),
      (0.76, 0.78, 130.0, const Color(0x249B6DFF)),
      (0.14, 0.80, 95.0, const Color(0x20FFC847)),
    ];
    for (int i = 0; i < orbs.length; i++) {
      final (xf, yf, r, col) = orbs[i];
      final ox = size.width * xf + sin(t * pi * 2 + i * 1.6) * 26;
      final oy = size.height * yf + cos(t * pi * 2 + i * 1.2) * 22;
      canvas.drawCircle(
        Offset(ox, oy),
        r,
        Paint()
          ..color = col
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42),
      );
    }
    // Subtle decorative dot pattern
    final dp = Paint()..color = Colors.white.withValues(alpha: 0.035);
    for (double x = 18; x < size.width; x += 34) {
      for (double y = 18; y < size.height; y += 34) {
        canvas.drawCircle(Offset(x, y), 1.3, dp);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BgOrbsPainter old) => true;
}

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({
    super.key,
    required this.avatarIndex,
    this.size = 42,
    this.ringColor,
  });

  final int avatarIndex;
  final double size;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final av = kAvatars[avatarIndex % kAvatars.length];
    final bg = _parseHex(av.colorHex);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.25),
        shape: BoxShape.circle,
        border: Border.all(color: ringColor ?? bg, width: 2.2),
      ),
      child: Text(av.emoji, style: TextStyle(fontSize: size * 0.52)),
    );
  }
}

Color _parseHex(String hex) {
  final clean = hex.replaceAll('#', '');
  final val = int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
  return Color(val ?? 0xFFFF5C77);
}

class FloatingReactionsLayer extends StatelessWidget {
  const FloatingReactionsLayer({super.key, required this.reactions});
  final List<FloatingReaction> reactions;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (ctx, c) {
          final now = DateTime.now();
          return Stack(
            children: reactions.map((r) {
              final age = now.difference(r.createdAt).inMilliseconds / 2200.0;
              if (age < 0 || age > 1) return const SizedBox.shrink();
              final y = c.maxHeight * (0.85 - age * 0.72);
              final x = c.maxWidth * r.xFrac + sin(age * pi * 3) * 14;
              return Positioned(
                left: x.clamp(8, c.maxWidth - 48),
                top: y,
                child: Opacity(
                  opacity: (1 - age).clamp(0, 1),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(r.emoji, style: const TextStyle(fontSize: 30)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          r.from,
                          style: const TextStyle(fontSize: 9, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, required this.triggerKey});
  final int triggerKey;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final _rng = Random();
  List<_Particle> _particles = [];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    if (widget.triggerKey > 0) _spawn();
  }

  @override
  void didUpdateWidget(covariant ConfettiBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerKey != oldWidget.triggerKey && widget.triggerKey > 0) {
      _spawn();
    }
  }

  void _spawn() {
    const palette = [
      Color(0xFFFF5C77),
      Color(0xFFFFC847),
      Color(0xFF2EE6D6),
      Color(0xFF9B6DFF),
      Color(0xFF3DF59A),
      Color(0xFF38BDF8),
    ];
    _particles = List.generate(48, (i) {
      return _Particle(
        x: 0.5 + (_rng.nextDouble() - 0.5) * 0.25,
        y: 0.45,
        vx: (_rng.nextDouble() - 0.5) * 1.1,
        vy: -0.6 - _rng.nextDouble() * 0.9,
        color: palette[i % palette.length],
        size: 5 + _rng.nextDouble() * 6,
      );
    });
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          if (!_ctrl.isAnimating || _particles.isEmpty) return const SizedBox.shrink();
          return CustomPaint(
            painter: _ConfettiPainter(_particles, _ctrl.value),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _Particle {
  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
  });
  final double x, y, vx, vy, size;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.particles, this.t);
  final List<_Particle> particles;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final px = (p.x + p.vx * t) * size.width;
      final py = (p.y + p.vy * t + 0.95 * t * t) * size.height;
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(t * 9 * (p.vx >= 0 ? 1 : -1));
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55),
        Paint()..color = p.color.withValues(alpha: (1 - t).clamp(0, 1)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => true;
}

class GlowCard extends StatelessWidget {
  const GlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.accent = const Color(0xFF2EE6D6),
    this.padding = const EdgeInsets.all(14),
    this.gradient,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color accent;
  final EdgeInsets padding;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null ? const Color(0xFF161C34) : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.42), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: card,
      ),
    );
  }
}
