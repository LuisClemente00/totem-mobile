import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/game_service.dart';
import '../services/shake_detector.dart';
import '../widgets/game_effects.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.gameId,
    required this.isHost,
  });

  final String gameId;
  final bool isHost;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final detector = ShakeDetector();
  final game = GameService();

  RealtimeChannel? channel;
  Map<String, dynamic>? gameState;
  bool loading = true;
  bool sending = false;
  bool startingDuel = false;
  bool revealing = false;
  List<Map<String, dynamic>> visibleCards = [];
  int remainingCards = 0;
  String? error;
  String status = 'Sincronizando partida…';
  bool _hasObservedGameState = false;

  static const symbolIcons = <String, IconData>{
    'comet': Icons.auto_awesome,
    'crown': Icons.workspace_premium,
    'moon': Icons.nightlight_round,
    'flame': Icons.local_fire_department,
    'leaf': Icons.eco,
    'lightning': Icons.bolt,
    'diamond': Icons.diamond,
    'spiral': Icons.blur_circular,
  };

  @override
  void initState() {
    super.initState();
    _loadGame();
    channel = game.watchGame(widget.gameId, _loadGame);
  }

  bool get duelActive => gameState?['active_duel'] == true;
  String? get symbol => gameState?['duel_symbol']?.toString();
  String? get winnerId => gameState?['winner_user_id']?.toString();
  String? get currentUserId => Supabase.instance.client.auth.currentUser?.id;

  Future<void> _loadGame() async {
    try {
      final next = await game.getGame(widget.gameId);
      final cards = await game.getVisibleCards(widget.gameId);
      final uid = currentUserId;
      final remaining = uid == null ? 0 : await game.getRemainingCards(widget.gameId, uid);
      if (!mounted) return;

      final wasActive = duelActive;
      final wasWinner = winnerId;
      final nextActive = next['active_duel'] == true;
      final nextWinner = next['winner_user_id']?.toString();
      if (_hasObservedGameState && !wasActive && nextActive) {
        unawaited(HapticFeedback.mediumImpact());
      }
      if (_hasObservedGameState && wasWinner == null && nextWinner != null) {
        unawaited(HapticFeedback.heavyImpact());
      }
      _hasObservedGameState = true;
      setState(() {
        gameState = next;
        loading = false;
        error = null;
      });

      if (next['active_duel'] == true) {
        if (!wasActive) _activateSensor();
        if (mounted) {
          setState(() => status = '¡Sacude el móvil cuando veas tu oportunidad!');
        }
      } else {
        detector.stop();
        if (next['winner_user_id'] != null) {
          final won = next['winner_user_id'] == currentUserId;
          setState(() => status = won
              ? '¡HAS GANADO ESTE DUELO!'
              : 'Otro jugador ha atrapado el tótem.');
        } else {
          setState(() => status = 'Esperando al anfitrión para iniciar el duelo.');
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = e.toString();
        status = 'No se pudo sincronizar la partida.';
      });
    }
  }

  void _activateSensor() {
    detector.start(_capture);
  }

  Future<void> _revealCard() async {\n    if (revealing || duelActive || remainingCards <= 0) return;\n    setState(() { revealing = true; error = null; });\n    try {\n      await game.revealNextCard(widget.gameId);\n      await _loadGame();\n    } catch (e) {\n      if (mounted) setState(() => error = e.toString());\n    } finally {\n      if (mounted) setState(() => revealing = false);\n    }\n  }\n\n  Future<void> _startDuel() async {
    if (!widget.isHost || startingDuel || duelActive) return;
    setState(() {
      startingDuel = true;
      error = null;
    });
    try {
      await game.beginDuel(widget.gameId, game.nextSymbol);
      await _loadGame();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => startingDuel = false);
    }
  }

  Future<void> _capture() async {
    if (!duelActive || sending || !mounted) return;
    setState(() {
      sending = true;
      status = '¡Sacudida detectada! Comprobando quién ha llegado primero…';
    });
    try {
      final result = await game.submitCapture(widget.gameId);
      if (!mounted) return;
      if (result['accepted'] == true) {
        setState(() => status = '¡Captura registrada! Eres el ganador.');
      } else {
        setState(() {
          status = result['reason'] == 'no_active_duel'
              ? 'El duelo ya ha terminado.'
              : 'Intento no aceptado: ${result['reason'] ?? 'desconocido'}';
        });
      }
      await _loadGame();
    } catch (e) {
      if (mounted) {
        setState(() {
          status = 'No se pudo registrar la captura.';
          error = e.toString();
        });
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() {
    detector.dispose();
    final current = channel;
    if (current != null) unawaited(Supabase.instance.client.removeChannel(current));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentSymbol = symbol;
    final winner = winnerId;
    final icon = symbolIcons[currentSymbol] ?? Icons.bolt;

    return Scaffold(
      appBar: AppBar(title: const Text('TOTEM · PARTIDA')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'RONDA ${gameState?['round_number'] ?? 1}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white60, letterSpacing: 3),
                ),
                const SizedBox(height: 28),
                AnimatedDuelTotem(
                  active: duelActive,
                  icon: duelActive ? icon : Icons.bolt,
                ),
                const SizedBox(height: 28),
                Text(
                  loading
                      ? 'CARGANDO…'
                      : duelActive
                          ? '¡ATRAPA EL TÓTEM!'
                          : winner != null
                              ? 'DUELO TERMINADO'
                              : 'PREPÁRATE',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.12),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    status,
                    key: ValueKey(status),
                    textAlign: TextAlign.center,
                  ),
                ),
                if (winner != null) ...[
                  const SizedBox(height: 18),
                  GameOutcomeEffect(
                    won: winner == currentUserId,
                    message: winner == currentUserId
                        ? '¡CAPTURA CONSEGUIDA!'
                        : 'EL TÓTEM LO HA ATRAPADO OTRO JUGADOR',
                  ),
                ],
                if (sending) ...[
                  const SizedBox(height: 16),
                  const LinearProgressIndicator(),
                ],
                if (error != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 28),
                Card(
                  color: const Color(0xFF1A2030),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('TUS CARTAS RESTANTES: $remainingCards',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: loading || revealing || duelActive || remainingCards == 0 ? null : _revealCard,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            backgroundColor: const Color(0xFFB8F34A),
                            foregroundColor: const Color(0xFF10131C),
                          ),
                          child: revealing ? const CircularProgressIndicator() : const Text('REVELAR SIGUIENTE CARTA'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('CARTAS REVELADAS', textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
                const SizedBox(height: 8),
                ...visibleCards.map((card) {
                  final data = Map<String, dynamic>.from(card['card_data'] as Map? ?? {});
                  final symbolId = card['symbol_id']?.toString() ?? '';
                  final owner = card['owner_user_id'] == currentUserId ? 'TÚ' : 'OTRO JUGADOR';
                  final action = data['action_id']?.toString();
                  return Card(
                    color: const Color(0xFF242D40),
                    child: ListTile(
                      leading: const Icon(Icons.style, color: Color(0xFFB8F34A)),
                      title: Text(action == null ? symbolId : 'ACCIÓN · $action',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(owner),
                    ),
                  );
                }),
                if (duelActive)
                  OutlinedButton(
                    onPressed: sending ? null : _capture,
                    child: const Text('PROBAR CAPTURA MANUALMENTE'),
                  ),
                const SizedBox(height: 18),
                const Text(
                  'El sensor solo se activa durante el duelo. La captura se valida en el servidor y gana el primer intento aceptado.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.white54),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
