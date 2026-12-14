import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/totem_card.dart';
import 'totem_card_face.dart';

/// Card deal-in + 3D flip + optional match highlight.
class AnimatedTotemCard extends StatefulWidget {
  const AnimatedTotemCard({
    super.key,
    required this.card,
    this.highlighted = false,
    this.startFaceDown = true,
  });

  final TotemCard card;
  final bool highlighted;
  final bool startFaceDown;

  @override
  State<AnimatedTotemCard> createState() => _AnimatedTotemCardState();
}

class _AnimatedTotemCardState extends State<AnimatedTotemCard>
    with TickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: widget.startFaceDown ? 0 : 1,
  );
  late final AnimationController _deal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );

  bool get _showingBack => _flip.value < 0.5;

  @override
  void initState() {
    super.initState();
    _deal.forward();
    if (widget.highlighted) _glow.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant AnimatedTotemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.highlighted && !oldWidget.highlighted) {
      _glow.repeat(reverse: true);
    } else if (!widget.highlighted && oldWidget.highlighted) {
      _glow.stop();
      _glow.value = 0;
    }
  }

  void _flipCard() {
    if (_flip.isAnimating) return;
    if (_flip.value < 0.5) {
      _flip.forward();
    } else {
      _flip.reverse();
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    _deal.dispose();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _deal, curve: Curves.easeOut),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.16),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _deal, curve: Curves.easeOutBack)),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.88, end: 1).animate(
            CurvedAnimation(parent: _deal, curve: Curves.easeOutBack),
          ),
          child: AnimatedBuilder(
            animation: Listenable.merge([_flip, _glow]),
            builder: (context, _) {
              final showingBack = _showingBack;
              // Rotate the whole card through a full half-turn. The front
              // face is counter-rotated by PI below so its text and symbols
              // finish upright rather than mirrored/backwards.
              final angle = math.pi * _flip.value;
              final glow = widget.highlighted ? 8 + (_glow.value * 18) : 0.0;

              return GestureDetector(
                onTap: _flipCard,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: widget.highlighted
                        ? [
                            BoxShadow(
                              color: const Color(0xFFB8F34A)
                                  .withValues(alpha: 0.35 + _glow.value * 0.3),
                              blurRadius: glow,
                              spreadRadius: 2 + _glow.value * 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0015)
                      ..rotateY(angle),
                    child: showingBack
                        ? const _TotemCardBack()
                        : Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.rotationY(math.pi),
                            child: TotemCardFace(card: widget.card),
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TotemCardBack extends StatelessWidget {
  const _TotemCardBack();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.72,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF171D2B),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFB8F34A), width: 3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 12,
              offset: Offset(0, 7),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x55B8F34A), width: 1.5),
          ),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt, color: Color(0xFFB8F34A), size: 54),
                SizedBox(height: 10),
                Text(
                  'TOTEM',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    letterSpacing: 4,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'DESCUBRE EL SÍMBOLO',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white60,
                    fontWeight: FontWeight.w700,
                    fontSize: 8,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
