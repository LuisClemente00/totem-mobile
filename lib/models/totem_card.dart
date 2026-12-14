import 'dart:math' as math;

import 'package:flutter/material.dart';

enum TotemCardKind { symbol, action }

enum TotemAction {
  pulse,
  eclipse,
  mirror,
  vortex,
  shield,
  echo,
  shuffle,
  wild,
}

class TotemSymbol {
  const TotemSymbol({
    required this.id,
    required this.name,
    required this.icon,
    required this.family,
  });

  final String id;
  final String name;
  final IconData icon;
  final String family;
}

/// Original TOTEM icon catalogue. Matching is based on [id], never on colour
/// or rotation, so cosmetic variants cannot alter the rules.
const totemSymbols = <TotemSymbol>[
  TotemSymbol(id: 'sun-knot', name: 'Nudo solar', icon: Icons.wb_sunny, family: 'cielo'),
  TotemSymbol(id: 'moon-arch', name: 'Arco lunar', icon: Icons.nightlight_round, family: 'cielo'),
  TotemSymbol(id: 'comet-tail', name: 'Cometa', icon: Icons.auto_awesome, family: 'cielo'),
  TotemSymbol(id: 'storm-eye', name: 'Ojo de tormenta', icon: Icons.remove_red_eye, family: 'cielo'),
  TotemSymbol(id: 'star-gate', name: 'Portal estelar', icon: Icons.stars, family: 'cielo'),
  TotemSymbol(id: 'cloud-spiral', name: 'Espiral de nube', icon: Icons.cloud, family: 'cielo'),
  TotemSymbol(id: 'ember-mark', name: 'Brasa', icon: Icons.local_fire_department, family: 'naturaleza'),
  TotemSymbol(id: 'frost-leaf', name: 'Hoja de escarcha', icon: Icons.ac_unit, family: 'naturaleza'),
  TotemSymbol(id: 'root-crown', name: 'Corona de raíces', icon: Icons.park, family: 'naturaleza'),
  TotemSymbol(id: 'thorn-ring', name: 'Anillo de espinas', icon: Icons.circle, family: 'naturaleza'),
  TotemSymbol(id: 'wave-shell', name: 'Concha de ola', icon: Icons.waves, family: 'naturaleza'),
  TotemSymbol(id: 'wind-feather', name: 'Pluma de viento', icon: Icons.air, family: 'naturaleza'),
  TotemSymbol(id: 'crystal-eye', name: 'Ojo de cristal', icon: Icons.diamond, family: 'materia'),
  TotemSymbol(id: 'iron-mask', name: 'Máscara de hierro', icon: Icons.masks, family: 'materia'),
  TotemSymbol(id: 'glass-key', name: 'Llave de vidrio', icon: Icons.key, family: 'materia'),
  TotemSymbol(id: 'stone-glyph', name: 'Glifo de piedra', icon: Icons.hexagon, family: 'materia'),
  TotemSymbol(id: 'copper-coil', name: 'Espiral de cobre', icon: Icons.cyclone, family: 'materia'),
  TotemSymbol(id: 'prism-heart', name: 'Corazón prisma', icon: Icons.favorite, family: 'materia'),
  TotemSymbol(id: 'owl-sigil', name: 'Sello del búho', icon: Icons.pets, family: 'guardianes'),
  TotemSymbol(id: 'fox-track', name: 'Huella del zorro', icon: Icons.fingerprint, family: 'guardianes'),
  TotemSymbol(id: 'serpent-loop', name: 'Lazo serpiente', icon: Icons.gesture, family: 'guardianes'),
  TotemSymbol(id: 'beetle-shield', name: 'Escudo escarabajo', icon: Icons.shield, family: 'guardianes'),
  TotemSymbol(id: 'raven-wing', name: 'Ala de cuervo', icon: Icons.flight, family: 'guardianes'),
  TotemSymbol(id: 'stag-antler', name: 'Astas del ciervo', icon: Icons.account_tree, family: 'guardianes'),
  TotemSymbol(id: 'maze-mark', name: 'Marca del laberinto', icon: Icons.grid_4x4, family: 'signos'),
  TotemSymbol(id: 'orbit-cross', name: 'Cruce orbital', icon: Icons.control_camera, family: 'signos'),
  TotemSymbol(id: 'echo-rune', name: 'Runa del eco', icon: Icons.graphic_eq, family: 'signos'),
  TotemSymbol(id: 'portal-notch', name: 'Muesca del portal', icon: Icons.crop_square, family: 'signos'),
  TotemSymbol(id: 'twin-flame', name: 'Llama gemela', icon: Icons.whatshot, family: 'signos'),
  TotemSymbol(id: 'spiral-eye', name: 'Ojo espiral', icon: Icons.blur_circular, family: 'signos'),
  TotemSymbol(id: 'broken-crown', name: 'Corona rota', icon: Icons.workspace_premium, family: 'signos'),
  TotemSymbol(id: 'void-star', name: 'Estrella del vacío', icon: Icons.brightness_3, family: 'signos'),
];

class TotemCard {
  const TotemCard({
    required this.id,
    required this.kind,
    required this.colorIndex,
    required this.rotation,
    this.symbol,
    this.action,
  });

  final String id;
  final TotemCardKind kind;
  final TotemSymbol? symbol;
  final TotemAction? action;
  final int colorIndex;
  final double rotation;

  String get title => kind == TotemCardKind.symbol
      ? symbol!.name
      : action!.label;

  String get rulesText => action?.rulesText ?? 'Busca otra carta con el mismo símbolo.';
}

extension TotemActionCopy on TotemAction {
  String get label => switch (this) {
        TotemAction.pulse => 'Pulso',
        TotemAction.eclipse => 'Eclipse',
        TotemAction.mirror => 'Espejo',
        TotemAction.vortex => 'Vórtice',
        TotemAction.shield => 'Amparo',
        TotemAction.echo => 'Eco',
        TotemAction.shuffle => 'Revuelo',
        TotemAction.wild => 'Comodín',
      };

  String get rulesText => switch (this) {
        TotemAction.pulse => 'Todos los jugadores compiten por el tótem.',
        TotemAction.eclipse => 'Se revela una carta adicional antes del siguiente duelo.',
        TotemAction.mirror => 'El duelo se resuelve entre los dos jugadores con menos cartas.',
        TotemAction.vortex => 'Se invierte el sentido de juego.',
        TotemAction.shield => 'Quien la revela queda protegido de la próxima penalización.',
        TotemAction.echo => 'Se repite el efecto de la última carta de acción.',
        TotemAction.shuffle => 'Se mezclan los descartes y vuelven al mazo.',
        TotemAction.wild => 'El jugador elige qué símbolo cuenta como coincidencia.',
      };
}

class TotemDeck {
  TotemDeck._();

  static const int symbolPairs = 32;
  static const int actionCards = 8;
  static const int totalCards = symbolPairs * 2 + actionCards;

  static const List<Color> palette = [
    Color(0xFFB8F34A),
    Color(0xFF53D6D0),
    Color(0xFFFFB454),
    Color(0xFFB69CFF),
    Color(0xFFFF7895),
    Color(0xFF78A9FF),
  ];

  static List<TotemCard> create({int? seed}) {
    final random = math.Random(seed);
    final cards = <TotemCard>[];
    var serial = 0;

    for (final symbol in totemSymbols) {
      for (var copy = 0; copy < 2; copy++) {
        cards.add(TotemCard(
          id: 'totem-${(serial++).toString().padLeft(3, '0')}',
          kind: TotemCardKind.symbol,
          symbol: symbol,
          colorIndex: random.nextInt(palette.length),
          rotation: (random.nextInt(7) - 3) * math.pi / 18,
        ));
      }
    }

    for (final action in TotemAction.values) {
      cards.add(TotemCard(
        id: 'totem-${(serial++).toString().padLeft(3, '0')}',
        kind: TotemCardKind.action,
        action: action,
        colorIndex: random.nextInt(palette.length),
        rotation: (random.nextInt(7) - 3) * math.pi / 18,
      ));
    }

    cards.shuffle(random);
    return List.unmodifiable(cards);
  }
}
