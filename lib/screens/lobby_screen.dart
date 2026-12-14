import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/room_service.dart';
import 'game_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key, required this.roomId, required this.roomCode, required this.mode});
  final String roomId, roomCode, mode;
  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final service = RoomService();
  List<Map<String, dynamic>> players = [];
  RealtimeChannel? channel;
  bool ready = false, starting = false;
  String? error;

  @override
  void initState() { super.initState(); _refresh(); channel = service.watchPlayers(widget.roomId, _refresh); }

  Future<void> _refresh() async {
    try {
      final list = await service.getPlayers(widget.roomId);
      final uid = Supabase.instance.client.auth.currentUser?.id;
      final mine = list.where((p) => p['user_id'] == uid);
      if (mounted) setState(() {
        players = list;
        if (mine.isNotEmpty) ready = mine.first['is_ready'] == true;
      });
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
  }

  Future<void> _toggle() async {
    try { await service.setReady(widget.roomId, !ready); await _refresh(); }
    catch (e) { setState(() => error = e.toString()); }
  }

  Future<void> _start() async {
    setState(() => starting = true);
    try {
      final gameId = await service.startGame(widget.roomId, widget.mode);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => GameScreen(gameId: gameId)));
    } catch (e) { setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => starting = false); }
  }

  @override
  void dispose() { if (channel != null) service.removeChannel(channel!); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    final host = players.any((p) => p['user_id'] == uid && p['is_host'] == true);
    return Scaffold(appBar: AppBar(title: const Text('SALA DE JUEGO')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Text('CÓDIGO DE SALA', textAlign: TextAlign.center),
        const SizedBox(height: 8),
        SelectableText(widget.roomCode, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w900, letterSpacing: 8)),
        const SizedBox(height: 10),
        Text('${players.length} / 8 jugadores', textAlign: TextAlign.center),
        const SizedBox(height: 28),
        const Text('JUGADORES', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...players.map((p) => Card(color: const Color(0xFF1A2030), child: ListTile(
          leading: CircleAvatar(child: Text('${p['seat']}')),
          title: Text(p['display_name']?.toString() ?? 'Jugador'),
          subtitle: Text(p['is_host'] == true ? 'Anfitrión' : 'Jugador'),
          trailing: Icon(p['is_ready'] == true ? Icons.check_circle : Icons.hourglass_empty,
            color: p['is_ready'] == true ? const Color(0xFFB8F34A) : Colors.white54),
        ))),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.redAccent)),
        const SizedBox(height: 20),
        OutlinedButton(onPressed: _toggle, child: Text(ready ? 'CAMBIAR A NO PREPARADO' : 'ESTOY PREPARADO')),
        if (host) ...[
          const SizedBox(height: 10),
          FilledButton(onPressed: starting || players.length < 2 ? null : _start,
            child: starting ? const CircularProgressIndicator() : const Text('EMPEZAR PARTIDA')),
        ],
      ]),
    );
  }
}
