import 'dart:async';

import 'package:material_ui/material_ui.dart';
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

class _LobbyScreenState extends State<LobbyScreen> {
  final service = RoomService();
  List<Map<String, dynamic>> players = [];
  RealtimeChannel? channel;
  RealtimeChannel? gameStartChannel;
  bool navigatingToGame = false;
  bool ready = false;
  bool starting = false;
  bool changingReady = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _refresh();
    channel = service.watchPlayers(widget.roomId, _refresh);
    gameStartChannel = service.watchGameStart(widget.roomId, _onGameStarted);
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
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  void _onGameStarted(String gameId) {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    final host = players.any(
      (player) => player['user_id'] == uid && player['is_host'] == true,
    );
    if (host || navigatingToGame || !mounted) return;
    navigatingToGame = true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(gameId: gameId, isHost: false),
      ),
    );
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
          const SizedBox(height: 28),
          const Text('JUGADORES', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...players.map(
            (player) => Card(
              color: const Color(0xFF1A2030),
              child: ListTile(
                leading: CircleAvatar(
                  child: Text('${player['seat']}'),
                ),
                title: Text(player['display_name']?.toString() ?? 'Jugador'),
                subtitle: Text(player['is_host'] == true ? 'Anfitrión' : 'Jugador'),
                trailing: Icon(
                  player['is_ready'] == true
                      ? Icons.check_circle
                      : Icons.hourglass_empty,
                  color: player['is_ready'] == true
                      ? const Color(0xFFB8F34A)
                      : Colors.white54,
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
