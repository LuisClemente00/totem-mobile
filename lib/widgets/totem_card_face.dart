import 'package:flutter/material.dart';

import '../models/totem_card.dart';

class TotemCardFace extends StatelessWidget {
  const TotemCardFace({
    super.key,
    required this.card,
    this.compact = false,
  });

  final TotemCard card;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = TotemDeck.palette[card.colorIndex];
    final isAction = card.kind == TotemCardKind.action;
    final icon = isAction ? _actionIcon(card.action!) : card.symbol!.icon;

    return AspectRatio(
      aspectRatio: 0.72,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF4F0E7),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF10182B), width: 3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 12,
              offset: Offset(0, 7),
            ),
          ],
        ),
        padding: EdgeInsets.all(compact ? 10 : 16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const Spacer(),
                Text(
                  isAction ? 'ACCIÓN' : 'TOTEM',
                  style: const TextStyle(
                    color: Color(0xFF252A33),
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Transform.rotate(
              angle: card.rotation,
              child: Container(
                width: compact ? 76 : 112,
                height: compact ? 76 : 112,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 4),
                ),
                child: Icon(
                  icon,
                  size: compact ? 42 : 66,
                  color: const Color(0xFF10182B),
                ),
              ),
            ),
            const Spacer(),
            Text(
              card.title.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                color: const Color(0xFF10182B),
                fontSize: compact ? 10 : 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _actionIcon(TotemAction action) => switch (action) {
        TotemAction.pulse => Icons.bolt,
        TotemAction.eclipse => Icons.brightness_2,
        TotemAction.mirror => Icons.flip,
        TotemAction.vortex => Icons.cyclone,
        TotemAction.shield => Icons.shield,
        TotemAction.echo => Icons.graphic_eq,
        TotemAction.shuffle => Icons.shuffle,
        TotemAction.wild => Icons.auto_awesome,
      };
}
