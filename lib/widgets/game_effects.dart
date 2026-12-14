import 'package:flutter/material.dart';

/// Pulsing, rotating energy ring used while a duel is live.
class AnimatedDuelTotem extends StatefulWidget {
  const AnimatedDuelTotem({super.key, required this.active, required this.icon});
  final bool active;
  final IconData icon;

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulse, _spin]),
      builder: (context, _) {
        final scale = widget.active ? 1 + (_pulse.value * 0.075) : 1.0;
        final glow = widget.active ? 12 + (_pulse.value * 24) : 0.0;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.active ? const Color(0xFFB8F34A) : const Color(0xFF1A2030),
              border: Border.all(
                color: widget.active ? const Color(0xFFB8F34A) : Colors.white12,
                width: 3,
              ),
              boxShadow: widget.active ? [
                BoxShadow(
                  color: const Color(0xFFB8F34A).withValues(alpha: 0.25 + _pulse.value * 0.25),
                  blurRadius: glow,
                  spreadRadius: 2 + _pulse.value * 5,
                ),
              ] : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.active)
                  Transform.rotate(
                    angle: _spin.value * 6.28318,
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF10131C).withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    widget.icon,
                    key: ValueKey(widget.active.toString() + widget.icon.codePoint.toString()),
                    size: 112,
                    color: widget.active ? const Color(0xFF10131C) : Colors.white38,
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
    final color = widget.won ? const Color(0xFFB8F34A) : const Color(0xFFFF7895);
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
              if (widget.won) const Icon(Icons.auto_awesome, color: Color(0xFFB8F34A)),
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
