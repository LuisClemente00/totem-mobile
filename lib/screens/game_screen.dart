import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/game_audio_service.dart';
import '../services/game_service.dart';
import '../services/monotonic_clock.dart';
import '../services/shake_detector.dart';
import '../widgets/game_effects.dart';


class _TotemAmbientGlow extends StatelessWidget {
  const _TotemAmbientGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 205,
          height: 205,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFFB8F34A).withValues(alpha: 0.10),
                const Color(0xFFB8F34A).withValues(alpha: 0.025),
                Colors.transparent,
              ],
              stops: const [0, 0.58, 1],
            ),
          ),
        ),
      ),
    );
  }
}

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

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  final detector = ShakeDetector();
  final game = GameService();
  final audio = GameAudioService.instance;
  bool _musicOn = true;
  bool _effectsOn = true;

  RealtimeChannel? channel;
  Map<String, dynamic>? gameState;
  bool loading = true;
  bool sending = false;
  bool revealing = false;
  List<Map<String, dynamic>> visibleCards = [];
  List<Map<String, dynamic>> standings = [];
  int remainingCards = 0;
  String? error;
  String status = 'Sincronizando partida…';
  bool _hasObservedGameState = false;
  bool _sensorStarted = false;
  bool _totemFalling = false;
  String? _lastPenaltyAt;
  int _serverClockOffsetMicros = 0;
  int _estimatedRttMs = 0;
  Timer? _presenceTimer;
  Timer? _refreshTimer;
  bool _connectionIssue = false;
  bool _rebindingRealtime = false;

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
    WidgetsBinding.instance.addObserver(this);
    _musicOn = audio.musicEnabled;
    _effectsOn = audio.effectsEnabled;
    unawaited(audio.startMusic());
    _loadGame();
    _bindRealtime();
    _presenceTimer = Timer.periodic(const Duration(seconds: 20), (_) => unawaited(_touchPresence()));
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => unawaited(_loadGame()));
  }

  void _bindRealtime() {
    channel = game.watchGame(widget.gameId, _loadGame);
  }

  Future<void> _restoreConnection() async {
    if (_rebindingRealtime || !mounted) return;
    _rebindingRealtime = true;
    try {
      final old = channel;
      channel = null;
      if (old != null) await Supabase.instance.client.removeChannel(old);
      if (!mounted) return;
      _bindRealtime();
      await _loadGame();
      await _touchPresence();
    } finally {
      _rebindingRealtime = false;
    }
  }

  bool get duelActive => gameState?['active_duel'] == true;
  bool get gameFinished => gameState?['status'] == 'finished';
  bool get gameDraw => gameFinished && winnerId == null;
  String? get symbol => gameState?['duel_symbol']?.toString();
  String? get winnerId => gameState?['winner_user_id']?.toString();
  String? get currentUserId => Supabase.instance.client.auth.currentUser?.id;
  String? get currentPlayerId => (gameState?['state'] as Map?)?['current_player_id']?.toString();
  bool get isMyTurn => currentPlayerId == currentUserId;

  String _actionDescription(String action) {
    switch (action) {
      case 'pulse':
        return 'Salta el turno del siguiente jugador.';
      case 'eclipse':
        return 'Invierte el sentido de los turnos.';
      case 'mirror':
        return 'Repite el último efecto sencillo; si no hay ninguno, te protege.';
      case 'vortex':
        return 'Mezcla el orden de los turnos y juegas primero.';
      case 'shield':
        return 'Te protege del próximo castigo.';
      case 'echo':
        return 'Vuelves a jugar inmediatamente.';
      case 'shuffle':
        return 'Mezcla las cartas que aún quedan boca abajo.';
      case 'wild':
        return 'Inicia un duelo con el símbolo revelado más recientemente.';
      default:
        return 'Efecto especial.';
    }
  }

  String _actionName(String action) {
    const names = <String, String>{
      'pulse': 'Pulso',
      'eclipse': 'Eclipse',
      'mirror': 'Espejo',
      'vortex': 'Vórtice',
      'shield': 'Escudo',
      'echo': 'Eco',
      'shuffle': 'Barajada',
      'wild': 'Comodín',
    };
    return names[action] ?? action;
  }

  String _symbolName(String symbolId) {
    const names = <String, String>{
      'comet': 'Cometa',
      'crown': 'Corona',
      'moon': 'Luna',
      'flame': 'Llama',
      'leaf': 'Hoja',
      'lightning': 'Rayo',
      'diamond': 'Diamante',
      'spiral': 'Espiral',
    };
    return names[symbolId] ?? symbolId;
  }

  Future<void> _loadGame() async {
    try {
      final next = await game.getGame(widget.gameId);
      await _touchPresence(roomId: next['room_id']?.toString());
      final cards = await game.getVisibleCards(widget.gameId);
      final scores = await game.getStandings(widget.gameId);
      final uid = currentUserId;
      final remaining = uid == null ? 0 : await game.getRemainingCards(widget.gameId, uid);
      if (!mounted) return;

      final previousCardIds = visibleCards.map((card) => card['id']?.toString()).toSet();
      final addedCards = _hasObservedGameState
          ? cards.where((card) => !previousCardIds.contains(card['id']?.toString())).toList()
          : <Map<String, dynamic>>[];
      final wasActive = duelActive;
      final wasWinner = winnerId;
      final nextActive = next['active_duel'] == true;
      final nextWinner = next['winner_user_id']?.toString();
      final nextState = next['state'] as Map? ?? {};
      final penaltyAt = nextState['last_penalty_at']?.toString();
      final newPenalty = _lastPenaltyAt != null && penaltyAt != null && penaltyAt != _lastPenaltyAt;
      if (penaltyAt != null) _lastPenaltyAt = penaltyAt;
      if (_hasObservedGameState && !wasActive && nextActive) {
        unawaited(HapticFeedback.mediumImpact());
        unawaited(audio.play('duel'));
      }
      if (addedCards.isNotEmpty) {
        final latestData = Map<String, dynamic>.from(addedCards.last['card_data'] as Map? ?? {});
        unawaited(audio.play(latestData['action_id'] == null ? 'reveal' : 'special'));
        if (latestData['action_id'] == 'shield') unawaited(audio.play('shield'));
      }
      if (_hasObservedGameState && wasWinner == null && nextWinner != null) {
        unawaited(HapticFeedback.heavyImpact());
        unawaited(audio.play(nextWinner == currentUserId ? 'win' : 'capture'));
      }
      _hasObservedGameState = true;
      setState(() {
        gameState = next;
        visibleCards = cards;
        standings = scores;
        remainingCards = remaining;
        loading = false;
        error = null;
      });

      if (newPenalty) {
        unawaited(audio.play('penalty'));
        final penaltyUser = nextState['last_penalty_user_id']?.toString();
        final count = nextState['last_penalty_cards'] ?? 0;
        final mine = penaltyUser == currentUserId;
        setState(() {
          _totemFalling = true;
          status = mine
              ? '¡FALLO! El tótem cae y recoges $count cartas del montón.'
              : '¡Agarre en falso! Otro jugador recoge $count cartas del montón.';
        });
        unawaited(HapticFeedback.heavyImpact());
        Future<void>.delayed(const Duration(milliseconds: 1100)).then((_) {
          if (mounted) setState(() => _totemFalling = false);
        });
      } else if (next['status'] == 'finished') {
        detector.stop();
        final won = nextWinner == currentUserId;
        if (mounted) setState(() => status = nextWinner == null
            ? 'La partida ha terminado sin jugadores con cartas. No hay ganador.'
            : won ? '¡HAS GANADO TOTEM!' : 'La partida ha terminado. Otro jugador ha ganado.');
      } else {
        if (!_sensorStarted) unawaited(_activateSensor());
        if (newPenalty) {
          // Keep the shared penalty announcement visible instead of replacing it with turn text.
        } else if (next['active_duel'] == true && mounted) {
          setState(() => status = '¡Sacude el móvil cuando veas tu oportunidad!');
        }
        if (next['winner_user_id'] != null) {
          final won = next['winner_user_id'] == currentUserId;
          setState(() => status = won
              ? '¡HAS GANADO ESTE DUELO!'
              : 'Otro jugador ha atrapado el tótem.');
        } else {
          setState(() => status = isMyTurn ? '¡Tu turno! Revela la siguiente carta.' : 'Turno de otro jugador. Espera a que revele su carta.');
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

  Future<void> _touchPresence({String? roomId}) async {
    final id = roomId ?? gameState?['room_id']?.toString();
    if (id == null || id.isEmpty) return;
    try {
      await game.touchRoomPresence(id);
      if (_connectionIssue && mounted) setState(() => _connectionIssue = false);
    } catch (_) {
      if (mounted && !_connectionIssue) setState(() => _connectionIssue = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_restoreConnection());
    }
  }

  Future<void> _activateSensor() async {
    try {
      final sync = await game.syncCaptureClock();
      _serverClockOffsetMicros = sync['offsetMicros'] as int;
      _estimatedRttMs = sync['rttMs'] as int;
    } catch (_) {
      // Fallback if sync fails; the server still validates timing plausibility.
      _serverClockOffsetMicros = 0;
      _estimatedRttMs = 0;
    }
    if (!mounted || gameFinished || _sensorStarted) return;
    _sensorStarted = true;
    detector.start((detectedAtMicros) => unawaited(_capture(detectedAtMicros)));
  }

  Future<void> _revealCard() async {
    if (revealing || duelActive || gameFinished || remainingCards <= 0 || !isMyTurn) return;
    setState(() {
      revealing = true;
      error = null;
    });
    try {
      await game.revealNextCard(widget.gameId);
      await _loadGame();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => revealing = false);
    }
  }

  Future<void> _capture(int detectedAtMicros) async {
    if (sending || !mounted || gameFinished) return;
    String? postRefreshStatus;
    final state = gameState?['state'] as Map? ?? {};
    final eligible = (state['eligible_user_ids'] as List? ?? const [])
        .map((id) => id.toString()).contains(currentUserId);
    setState(() {
      sending = true;
      status = '¡Movimiento detectado!';
    });
    try {
      if (!duelActive || !eligible) {
        final penalty = await game.submitFalseGrab(widget.gameId);
        if (!mounted) return;
        if (penalty['accepted'] == true && penalty['penalty'] == 'shield_blocked') {
          postRefreshStatus = '¡ESCUDO ACTIVADO! Has evitado la penalización.';
          setState(() => status = postRefreshStatus!);
          unawaited(HapticFeedback.mediumImpact());
          unawaited(audio.play('shield'));
        } else if (penalty['accepted'] == true) {
          final count = penalty['cards_collected'] ?? 0;
          setState(() {
            _totemFalling = true;
            status = count == 0
                ? '¡Has agarrado el tótem antes de tiempo! No había cartas en el montón.'
                : '¡FALLO! El tótem cae y recoges $count cartas del montón.';
          });
          unawaited(HapticFeedback.heavyImpact());
          await Future<void>.delayed(const Duration(milliseconds: 950));
          if (mounted) setState(() => _totemFalling = false);
        } else {
          setState(() => status = 'Agarre no válido: ${penalty['reason'] ?? 'inténtalo de nuevo'}');
        }
      } else {
        final result = await game.submitCapture(
          widget.gameId,
          estimatedServerAtMicros: detectedAtMicros + _serverClockOffsetMicros,
          estimatedRttMs: _estimatedRttMs,
        );
        if (!mounted) return;
        if (result['accepted'] == true) {
          setState(() => status = '¡Sacudida detectada! Comprobando quién llega primero…');
          await Future<void>.delayed(const Duration(milliseconds: 700));
          var resolution = await game.resolveCapture(widget.gameId);
          if (resolution['reason'] == 'collection_window_open') {
            await Future<void>.delayed(const Duration(milliseconds: 250));
            resolution = await game.resolveCapture(widget.gameId);
          }
          if (resolution['resolved'] == true) {
            setState(() => status = resolution['winner_user_id'] == currentUserId
                ? '¡Captura conseguida!'
                : 'Otro jugador ha llegado antes.');
          } else {
            setState(() => status = 'Intento registrado. Esperando al servidor…');
          }
        } else {
          setState(() => status = 'Intento no aceptado: ${result['reason'] ?? 'desconocido'}');
        }
      }
      await _loadGame();
      if (postRefreshStatus != null && mounted) {
        setState(() => status = postRefreshStatus!);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          status = 'No se pudo procesar el movimiento.';
          error = e.toString();
        });
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _toggleMusic() async {
    final enabled = !_musicOn;
    setState(() => _musicOn = enabled);
    await audio.setMusicEnabled(enabled);
  }

  void _toggleEffects() {
    final enabled = !_effectsOn;
    setState(() => _effectsOn = enabled);
    audio.setEffectsEnabled(enabled);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _presenceTimer?.cancel();
    _refreshTimer?.cancel();
    unawaited(audio.stopMusic());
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
      appBar: AppBar(
        title: const Text('TOTEM · PARTIDA'),
        actions: [
          IconButton(
            tooltip: _musicOn ? 'Silenciar música' : 'Activar música',
            onPressed: _toggleMusic,
            icon: Icon(_musicOn ? Icons.music_note : Icons.music_off),
          ),
          IconButton(
            tooltip: _effectsOn ? 'Silenciar efectos' : 'Activar efectos',
            onPressed: _toggleEffects,
            icon: Icon(_effectsOn ? Icons.volume_up : Icons.volume_off),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (_connectionIssue)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                    child: const Row(children: [Icon(Icons.wifi_off, size: 18, color: Colors.orangeAccent), SizedBox(width: 8), Expanded(child: Text('Conexión inestable. Intentando reconectar…', style: TextStyle(color: Colors.orangeAccent, fontSize: 12)))]),
                  ),
                Text(
                  'RONDA ${gameState?['round_number'] ?? 1}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white60, letterSpacing: 3),
                ),
                const SizedBox(height: 28),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned.fill(child: _TotemAmbientGlow()),
                    AnimatedDuelTotem(
                      active: duelActive,
                      falling: _totemFalling,
                      icon: duelActive ? icon : Icons.bolt,
                    ),
                    Positioned.fill(child: DuelStartEffect(active: duelActive)),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  loading
                      ? 'CARGANDO…'
                      : duelActive
                          ? '¡ATRAPA EL TÓTEM!'
                          : gameFinished
                              ? 'PARTIDA TERMINADA'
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
                if (gameFinished) ...[
                  const SizedBox(height: 18),
                  GameOutcomeEffect(
                    won: winner == currentUserId,
                    message: gameDraw
                        ? 'PARTIDA SIN GANADOR'
                        : winner == currentUserId ? '¡HAS GANADO TOTEM!' : 'OTRO JUGADOR HA GANADO',
                  ),
                ] else if (winner != null) ...[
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
                        Text(gameFinished ? (gameDraw ? 'PARTIDA SIN GANADOR' : 'PARTIDA FINALIZADA') : 'TU MAZO · $remainingCards CARTAS',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: loading || revealing || duelActive || gameFinished || remainingCards == 0 || !isMyTurn ? null : _revealCard,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            backgroundColor: const Color(0xFFB8F34A),
                            foregroundColor: const Color(0xFF10131C),
                          ),
                          child: revealing ? const CircularProgressIndicator() : Text(isMyTurn ? 'REVELAR SIGUIENTE CARTA' : 'ESPERANDO TU TURNO'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('CLASIFICACIÓN', textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
                const SizedBox(height: 8),
                ...standings.asMap().entries.map((entry) {
                  final player = entry.value;
                  final mine = player['user_id'] == currentUserId;
                  return Card(
                    color: mine ? const Color(0xFF29364A) : const Color(0xFF1A2030),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: entry.key == 0 ? const Color(0xFFB8F34A) : null,
                        foregroundColor: entry.key == 0 ? const Color(0xFF10131C) : null,
                        child: Text('${entry.key + 1}'),
                      ),
                      title: Text('${player['display_name'] ?? 'Jugador'}${mine ? ' · TÚ' : ''}'),
                      subtitle: Text(() {
                        final seen = DateTime.tryParse(player['last_seen_at']?.toString() ?? '');
                        final online = seen != null && DateTime.now().toUtc().difference(seen.toUtc()).inSeconds < 50;
                        if (player['is_eliminated'] == true) return 'ELIMINADO · ${online ? 'EN LÍNEA' : 'DESCONECTADO'}';
                        return '${player['remaining_cards']} cartas · ${player['duel_wins']} victorias · ${online ? 'EN LÍNEA' : 'DESCONECTADO'}';
                      }(),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: player['is_eliminated'] == true ? Colors.redAccent : Colors.white70,
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                const Text('CARTAS REVELADAS', textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
                const SizedBox(height: 8),
                ...visibleCards.asMap().entries.map((entry) {
                  final card = entry.value;
                  final data = Map<String, dynamic>.from(card['card_data'] as Map? ?? {});
                  final symbolId = card['symbol_id']?.toString() ?? '';
                  final owner = card['owner_user_id'] == currentUserId ? 'TÚ' : 'OTRO JUGADOR';
                  final action = data['action_id']?.toString();
                  return CardRevealEffect(
                    key: ValueKey(card['id']),
                    index: entry.key,
                    child: Card(
                    color: const Color(0xFF242D40),
                    child: ListTile(
                      leading: const Icon(Icons.style, color: Color(0xFFB8F34A)),
                      title: Text(
                        action == null ? _symbolName(symbolId) : 'ACCIÓN · ${_actionName(action)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(action == null
                          ? owner
                          : '${_actionDescription(action)}  ·  $owner'),
                    ),
                  ));
                }),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2030),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: duelActive
                        ? const Color(0xFFB8F34A).withValues(alpha: 0.65)
                        : Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.vibration,
                        color: duelActive ? const Color(0xFFB8F34A) : Colors.white54,
                        size: 25),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          duelActive
                              ? '¡Sacude el móvil con un movimiento rápido para intentar agarrar el tótem!'
                              : 'Cuando aparezca un duelo, agita el móvil para intentar agarrar el tótem. No hay que pulsar ningún botón.',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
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
