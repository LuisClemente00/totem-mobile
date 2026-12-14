import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/totem_card.dart';
import 'totem_card_face.dart';

/// Tap-to-flip preview used in the deck gallery.
/// The game will later drive the same transition when a card is revealed.
class AnimatedTotemCard extends StatefulWidget {
  const AnimatedTotemCard({
    super.key,
    required this.card,
  });

  final TotemCard card;

  @override
  State<AnimatedTotemCard> createState() => _AnimatedTotemCardState();
}

class _AnimatedTotemCardState extends State<AnimatedTotemCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  bool get _showingBack => _controller.value < 0.5;

  void _flip() {
    if (_controller.isAnimating) return;
    if (_controller.value < 0.5) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _flip,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final showingBack = _showingBack;
          final angle = showingBack
              ? math.pi * _controller.value
              : math.pi * (_controller.value - 1);

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateY(angle),
            child: showingBack ? const _TotemCardBack() : TotemCardFace(card: widget.card),
          );
        },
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
