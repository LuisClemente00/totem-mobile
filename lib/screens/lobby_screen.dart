import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/room_service.dart';
import 'game_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({
    super.key,
    required this.roomId,
    required this.roomCode,
    required this.mode,
  });

  final String roomId;
  final String roomCode;
  final String mode;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> with WidgetsBindingObserver {
  final service = RoomService();
  List<Map<String, dynamic>> players = [];
  RealtimeChannel? channel;
  RealtimeChannel? gameStartChannel;
  bool navigatingToGame = false;
  bool ready = false;
  bool starting = false;
  bool changingReady = false;
  bool leaving = false;
  String? error;
  Timer? _presenceTimer;
  Timer? _refreshTimer;
  bool _reconnecting = false;
  bool _rebindingRealtime = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    unawaited(_heartbeat());
    _presenceTimer = Timer.periodic(const Duration(seconds: 20), (_) => unawaited(_heartbeat()));
    _bindRealtime();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => unawaited(_refresh()));
  }

  void _bindRealtime() {
    channel = service.watchPlayers(widget.roomId, _refresh);
    gameStartChannel = service.watchGameStart(widget.roomId, _onGameStarted);
  }

  Future<void> _restoreConnection() async {
    if (_rebindingRealtime || !mounted) return;
    _rebindingRealtime = true;
    try {
      final oldPlayers = channel;
      final oldStart = gameStartChannel;
      channel = null;
      gameStartChannel = null;
      if (oldPlayers != null) await service.removeChannel(oldPlayers);
      if (oldStart != null) await service.removeChannel(oldStart);
      if (!mounted) return;
      _bindRealtime();
      await _heartbeat();
      await _refresh();
    } finally {
      _rebindingRealtime = false;
    }
  }

  Future<void> _heartbeat() async {
    try {
      await service.touchPresence(widget.roomId);
      if (_reconnecting && mounted) setState(() => _reconnecting = false);
    } catch (_) {
      if (mounted && !_reconnecting) setState(() => _reconnecting = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_restoreConnection());
    }
  }

  Future<void> _refresh() async {
    try {
      final list = await service.getPlayers(widget.roomId);
      final uid = Supabase.instance.client.auth.currentUser?.id;
      final mine = list.where((player) => player['user_id'] == uid);
      if (!mounted) return;
      setState(() {
        players = list;
        if (mine.isNotEmpty) ready = mine.first['is_ready'] == true;
        error = null;
      });
      // A stale host can be replaced only by an active member while the room
      // is still in the lobby. The database serializes competing claims.
      try {
        await service.touchPresence(widget.roomId);
        final hostChanged = await service.claimHostIfStale(widget.roomId);
        if (hostChanged) {
          final refreshedPlayers = await service.getPlayers(widget.roomId);
          if (mounted) setState(() => players = refreshedPlayers);
        }
      } catch (_) {
        // Presence recovery must not prevent the lobby from remaining usable.
      }

      final activeGameId = await service.getActiveGameForRoom(widget.roomId);
      if (activeGameId != null) _openGame(activeGameId);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  void _onGameStarted(String gameId) => _openGame(gameId);

  void _openGame(String gameId) {
    if (navigatingToGame || !mounted) return;
    navigatingToGame = true;
    final uid = Supabase.instance.client.auth.currentUser?.id;
    final host = players.any(
      (player) => player['user_id'] == uid && player['is_host'] == true,
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(gameId: gameId, isHost: host),
      ),
    );
  }

  Future<void> _leave() async {
    if (leaving) return;
    setState(() {
      leaving = true;
      error = null;
    });
    try {
      await service.leaveRoom(widget.roomId);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e.toString().contains('game_in_progress')
          ? 'La partida ya ha comenzado. Puedes salir de esta pantalla, pero no abandonar tu plaza en mitad de la partida.'
          : 'No se pudo abandonar la sala: $e');
    } finally {
      if (mounted) setState(() => leaving = false);
    }
  }

  Future<void> _toggleReady() async {
    if (changingReady) return;
    setState(() => changingReady = true);
    try {
      await service.setReady(widget.roomId, !ready);
      await _refresh();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => changingReady = false);
    }
  }

  Future<void> _start() async {
    if (starting) return;
    setState(() {
      starting = true;
      error = null;
    });
    try {
      final gameId = await service.startGame(widget.roomId, widget.mode);
      if (!mounted || navigatingToGame) return;
      navigatingToGame = true;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => GameScreen(gameId: gameId, isHost: true),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _presenceTimer?.cancel();
    _refreshTimer?.cancel();
    final current = channel;
    final startListener = gameStartChannel;
    if (current != null) unawaited(service.removeChannel(current));
    if (startListener != null) unawaited(service.removeChannel(startListener));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    final host = players.any(
      (player) => player['user_id'] == uid && player['is_host'] == true,
    );
    final everyoneReady = players.length >= 2 &&
        players.every((player) => player['is_ready'] == true);

    return Scaffold(
      appBar: AppBar(title: const Text('SALA DE JUEGO')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('CÓDIGO DE SALA', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          SelectableText(
            widget.roomCode,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.w900,
              letterSpacing: 8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${players.length} / 8 jugadores',
            textAlign: TextAlign.center,
          ),
          if (_reconnecting)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('RECONECTANDO…', textAlign: TextAlign.center,
                style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
            ),
          const SizedBox(height: 28),
          const Text('JUGADORES', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...players.map(
            (player) => Card(
              color: const Color(0xFF141B2D),
              child: ListTile(
                leading: CircleAvatar(
                  child: Text('${player['seat']}'),
                ),
                title: Text(player['display_name']?.toString() ?? 'Jugador'),
                subtitle: Text(() {
                  final seen = DateTime.tryParse(player['last_seen_at']?.toString() ?? '');
                  final online = seen != null && DateTime.now().toUtc().difference(seen.toUtc()).inSeconds < 50;
                  final role = player['is_host'] == true ? 'Anfitrión' : 'Jugador';
                  return '$role · ${online ? 'En línea' : 'Desconectado'}';
                }()),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 8, height: 8,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: (() {
                        final seen = DateTime.tryParse(player['last_seen_at']?.toString() ?? '');
                        final online = seen != null && DateTime.now().toUtc().difference(seen.toUtc()).inSeconds < 50;
                        return online ? const Color(0xFFFF8A2A) : Colors.redAccent;
                      })())),
                    const SizedBox(width: 8),
                    Icon(player['is_ready'] == true ? Icons.check_circle : Icons.hourglass_empty,
                      color: player['is_ready'] == true ? const Color(0xFFFF8A2A) : Colors.white54),
                  ],
                ),
              ),
            ),
          ),
          if (players.length < 2)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Necesitáis al menos 2 jugadores para empezar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(error!, style: const TextStyle(color: Colors.redAccent)),
            ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: changingReady ? null : _toggleReady,
            child: changingReady
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(ready ? 'CAMBIAR A NO PREPARADO' : 'ESTOY PREPARADO'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: leaving ? null : _leave,
            icon: leaving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.exit_to_app),
            label: Text(leaving ? 'SALIENDO…' : 'ABANDONAR SALA'),
          ),
          if (host) ...[
            const SizedBox(height: 10),
            FilledButton(
              onPressed: starting || !everyoneReady ? null : _start,
              child: starting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('EMPEZAR PARTIDA'),
            ),
            if (!everyoneReady && players.length >= 2)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Todos los jugadores deben estar preparados.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
