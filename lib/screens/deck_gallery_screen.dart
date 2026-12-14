import 'package:flutter/material.dart';

import '../models/totem_card.dart';
import '../widgets/animated_totem_card.dart';

class DeckGalleryScreen extends StatefulWidget {
  const DeckGalleryScreen({super.key});

  @override
  State<DeckGalleryScreen> createState() => _DeckGalleryScreenState();
}

class _DeckGalleryScreenState extends State<DeckGalleryScreen> {
  late List<TotemCard> cards;
  String filter = 'all';

  @override
  void initState() {
    super.initState();
    cards = TotemDeck.create();
  }

  @override
  Widget build(BuildContext context) {
    final visible = cards.where((card) {
      if (filter == 'symbols') return card.kind == TotemCardKind.symbol;
      if (filter == 'actions') return card.kind == TotemCardKind.action;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('LA BARAJA TOTEM'),
        actions: [
          IconButton(
            tooltip: 'Mezclar de nuevo',
            onPressed: () => setState(() => cards = TotemDeck.create()),
            icon: const Icon(Icons.shuffle),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'all', label: Text('Todas · 72')),
                ButtonSegment(value: 'symbols', label: Text('Símbolos · 64')),
                ButtonSegment(value: 'actions', label: Text('Acción · 8')),
              ],
              selected: {filter},
              onSelectionChanged: (value) => setState(() => filter = value.first),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 18,
                childAspectRatio: 0.72,
              ),
              itemCount: visible.length,
              itemBuilder: (context, index) => AnimatedTotemCard(card: visible[index]),
            ),
          ),
        ],
      ),
    );
  }
}
