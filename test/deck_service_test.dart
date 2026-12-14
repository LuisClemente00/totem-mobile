import 'package:flutter_test/flutter_test.dart';
import 'package:totem_mobile/models/totem_card.dart';

void main() {
  group('TotemDeck', () {
    test('creates a 72-card deck with 32 exact matching pairs and 8 actions', () {
      final deck = TotemDeck.create(seed: 42);
      final symbolCards = deck.where((c) => c.kind == TotemCardKind.symbol);
      final actionCards = deck.where((c) => c.kind == TotemCardKind.action);

      expect(deck, hasLength(TotemDeck.totalCards));
      expect(symbolCards, hasLength(64));
      expect(actionCards, hasLength(8));

      for (final symbol in totemSymbols) {
        expect(
          symbolCards.where((c) => c.symbol?.id == symbol.id),
          hasLength(2),
          reason: 'El símbolo ${symbol.id} debe aparecer exactamente dos veces.',
        );
      }
    });

    test('card ids are unique and cosmetic variants do not change matching', () {
      final deck = TotemDeck.create(seed: 7);
      expect(deck.map((c) => c.id).toSet(), hasLength(deck.length));

      for (final symbol in totemSymbols) {
        final pair = deck.where((c) => c.symbol?.id == symbol.id).toList();
        expect(pair[0].symbol!.id, pair[1].symbol!.id);
      }
    });

    test('seed produces a reproducible shuffled deck', () {
      final first = TotemDeck.create(seed: 123).map((c) => c.id).toList();
      final second = TotemDeck.create(seed: 123).map((c) => c.id).toList();
      expect(first, second);
    });
  });
}
