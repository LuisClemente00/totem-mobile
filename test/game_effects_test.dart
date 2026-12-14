import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:totem_mobile/models/totem_card.dart';
import 'package:totem_mobile/widgets/animated_totem_card.dart';
import 'package:totem_mobile/widgets/game_effects.dart';

void main() {
  testWidgets('card enters face down and flips to reveal its symbol', (tester) async {
    final card = TotemDeck.create(seed: 9).firstWhere(
      (item) => item.kind == TotemCardKind.symbol,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 180,
              child: AnimatedTotemCard(card: card),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOTEM'), findsOneWidget);
    await tester.tap(find.byType(AnimatedTotemCard));
    await tester.pumpAndSettle();

    expect(find.text(card.title.toUpperCase()), findsOneWidget);
    // The revealed card face also has a small 'TOTEM' header, so check
    // for the back-only instruction instead of expecting 'TOTEM' to vanish.
    expect(find.text('DESCUBRE EL SÍMBOLO'), findsNothing);
  });

  testWidgets('duel and confirmed outcome effects render', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AnimatedDuelTotem(active: true, icon: Icons.bolt),
              GameOutcomeEffect(won: true, message: 'CAPTURA CONSEGUIDA'),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(AnimatedDuelTotem), findsOneWidget);
    expect(find.text('CAPTURA CONSEGUIDA'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
  });

  testWidgets('penalty card flight completes without removing its child', (tester) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PenaltyCardFlight(
            onComplete: () => completed = true,
            child: const Text('Carta penalizada'),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(find.text('Carta penalizada'), findsOneWidget);
  });
}
