import 'package:flutter/material.dart';

/// Pulsing, rotating energy ring used while a duel is live.
class AnimatedDuelTotem extends StatefulWidget {
  const AnimatedDuelTotem({super.key, required this.active, required this.icon, this.falling = false});
  final bool active;
  final IconData icon;
  final bool falling;

  @override
  State<AnimatedDuelTotem> createState() => _AnimatedDuelTotemState();
}

class _AnimatedDuelTotemState extends State<AnimatedDuelTotem>
    with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 620),
  );
  late final AnimationController _spin = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 5200),
  );
  late final AnimationController _idle = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1900),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant AnimatedDuelTotem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _syncAnimations();
  }

  void _syncAnimations() {
    if (widget.active) {
      _pulse.repeat(reverse: true);
      _spin.repeat();
    } else {
      _pulse.stop();
      _pulse.value = 0;
      _spin.stop();
      _spin.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _spin.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulse, _spin, _idle]),
      builder: (context, _) {
        final scale = widget.active ? 1 + (_pulse.value * 0.075) : 1.0;
        final bob = widget.active ? -3.0 - (_pulse.value * 5) : -3.0 - (_idle.value * 6);
        final tilt = widget.active ? ((_pulse.value - 0.5) * 0.055) : ((_idle.value - 0.5) * 0.025);
        final glow = widget.active ? 14 + (_pulse.value * 22) : 0.0;
        return Transform.translate(
          offset: Offset(0, bob),
          child: Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scale: scale,
              child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: widget.falling ? 1 : 0),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeInBack,
            builder: (context, fall, child) => Transform.translate(
              offset: Offset(76 * fall, 54 * fall),
              child: Transform.rotate(
                angle: 1.28 * fall,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
            child: SizedBox(
            width: 230,
            height: 250,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  bottom: 12,
                  child: Container(
                    width: 164,
                    height: 18,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      color: Colors.black.withValues(alpha: 0.32),
                      boxShadow: [
                        BoxShadow(
                          color: widget.active
                              ? const Color(0xFFFF8A2A).withValues(alpha: 0.35)
                              : Colors.black26,
                          blurRadius: widget.active ? glow : 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 25,
                  child: Transform.rotate(
                    angle: widget.active ? (0.035 + (_pulse.value * 0.025)) : (_idle.value - 0.5) * 0.012,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _TotemSegment(
                          width: 92,
                          height: 62,
                          color: const Color(0xFFD49A52),
                          icon: Icons.visibility,
                          active: widget.active,
                        ),
                        const SizedBox(height: 3),
                        _TotemSegment(
                          width: 112,
                          height: 70,
                          color: const Color(0xFFB8733E),
                          icon: widget.icon,
                          active: widget.active,
                        ),
                        const SizedBox(height: 3),
                        _TotemSegment(
                          width: 100,
                          height: 58,
                          color: const Color(0xFF8F5737),
                          icon: Icons.bolt,
                          active: widget.active,
                        ),
                        Container(
                          width: 124,
                          height: 15,
                          decoration: BoxDecoration(
                            color: const Color(0xFF5C382A),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: const Color(0xFFE0B16E), width: 2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.active)
                  Positioned(
                    top: 4,
                    child: Transform.rotate(
                      angle: _spin.value * 6.28318,
                      child: Container(
                        width: 210,
                        height: 210,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFFF8A2A).withValues(alpha: 0.45),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF8A2A).withValues(alpha: 0.13 + _pulse.value * 0.12),
                              blurRadius: glow,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  child: Text(
                    widget.active ? '¡A POR EL TÓTEM!' : 'TÓTEM',
                    style: TextStyle(
                      color: widget.active ? const Color(0xFFFF8A2A) : Colors.white54,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TotemSegment extends StatelessWidget {
  const _TotemSegment({
    required this.width,
    required this.height,
    required this.color,
    required this.icon,
    required this.active,
  });

  final double width;
  final double height;
  final Color color;
  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.92), color, color.withValues(alpha: 0.72)],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: active ? const Color(0xFFFF8A2A) : const Color(0xFFE4B77D),
          width: active ? 2.5 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 10,
            right: 10,
            top: 8,
            child: Container(height: 2, color: Colors.white.withValues(alpha: 0.2)),
          ),
          Icon(icon, size: height * 0.58, color: const Color(0xFFFFE6B8)),
          Positioned(
            bottom: 7,
            child: Row(
              children: [
                Container(width: 5, height: 5, decoration: const BoxDecoration(color: Color(0xFFFFD18B), shape: BoxShape.circle)),
                const SizedBox(width: 9),
                Container(width: 5, height: 5, decoration: const BoxDecoration(color: Color(0xFFFFD18B), shape: BoxShape.circle)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Server-confirmed outcome banner with a short impact/celebration entrance.
class GameOutcomeEffect extends StatefulWidget {
  const GameOutcomeEffect({super.key, required this.won, required this.message});
  final bool won;
  final String message;

  @override
  State<GameOutcomeEffect> createState() => _GameOutcomeEffectState();
}

class _GameOutcomeEffectState extends State<GameOutcomeEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 680),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.won ? const Color(0xFFFF8A2A) : const Color(0xFFFF7895);
    return FadeTransition(
      opacity: CurvedAnimation(parent: _controller, curve: Curves.easeOut),
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.72, end: 1).animate(
          CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.75), width: 2),
          ),
          child: Row(
            children: [
              Icon(widget.won ? Icons.emoji_events : Icons.flash_on, color: color, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.message,
                  style: TextStyle(color: color, fontWeight: FontWeight.w900, letterSpacing: 0.6),
                ),
              ),
              if (widget.won) const Icon(Icons.auto_awesome, color: Color(0xFFFF8A2A)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card-flight effect for a penalty/transfer event. Mount it when the server
/// publishes a penalty event; the current backend does not emit penalty events yet.
class PenaltyCardFlight extends StatefulWidget {
  const PenaltyCardFlight({super.key, required this.child, this.onComplete});
  final Widget child;
  final VoidCallback? onComplete;

  @override
  State<PenaltyCardFlight> createState() => _PenaltyCardFlightState();
}

class _PenaltyCardFlightState extends State<PenaltyCardFlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 560),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(() {
      if (mounted) widget.onComplete?.call();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    return AnimatedBuilder(
      animation: curved,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: 1 - (curved.value * 0.15),
        child: Transform.translate(
          offset: Offset(0, -36 * curved.value),
          child: Transform.rotate(
            angle: 0.18 * curved.value,
            child: Transform.scale(scale: 1 - (0.12 * curved.value), child: child),
          ),
        ),
      ),
    );
  }
}


/// Staggered entrance for cards as they are revealed or arrive through realtime.
class CardRevealEffect extends StatelessWidget {
  const CardRevealEffect({
    super.key,
    required this.child,
    this.index = 0,
  });

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: key,
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + (index.clamp(0, 5) * 65)),
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 22 * (1 - value)),
          child: Transform.scale(
            scale: 0.94 + (0.06 * value),
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Short, bright impact pulse when a duel appears.
class DuelStartEffect extends StatefulWidget {
  const DuelStartEffect({super.key, required this.active});
  final bool active;

  @override
  State<DuelStartEffect> createState() => _DuelStartEffectState();
}

class _DuelStartEffectState extends State<DuelStartEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );

  @override
  void didUpdateWidget(covariant DuelStartEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _controller.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeOut.transform(_controller.value);
          return Opacity(
            opacity: (1 - t) * 0.8,
            child: Transform.scale(
              scale: 0.72 + (t * 0.8),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: const Color(0xFFFF8A2A),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF8A2A).withValues(alpha: 0.8 * (1 - t)),
                      blurRadius: 28 * (1 - t),
                      spreadRadius: 8 * (1 - t),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
