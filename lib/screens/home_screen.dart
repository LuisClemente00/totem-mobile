import 'package:flutter/material.dart';

import '../services/room_service.dart';
import '../services/supabase_service.dart';
import 'lobby_screen.dart';
import 'game_screen.dart';
import 'deck_gallery_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final name = TextEditingController();
  final code = TextEditingController();
  final rooms = RoomService();

  String mode = 'local';
  bool loading = false;
  bool authLoading = true;
  bool authReady = false;
  String? authError;
  Map<String, dynamic>? activeSession;

  @override
  void initState() {
    super.initState();
    _guest();
  }

  Future<void> _guest() async {
    if (authLoading && authReady) return;
    setState(() {
      authLoading = true;
      authError = null;
    });
    try {
      await SupabaseService.ensureGuestSession();
      final session = await rooms.getActiveSession();
      if (!mounted) return;
      setState(() {
        authReady = true;
        authError = null;
        activeSession = session;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        authReady = false;
        authError = e.toString();
      });
    } finally {
      if (mounted) setState(() => authLoading = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _resume() async {
    final session = activeSession;
    if (session == null) return;
    final settings = Map<String, dynamic>.from(session['settings'] as Map? ?? {});
    final sessionMode = settings['mode']?.toString() ?? mode;
    final game = session['game'];
    if (game is Map && game['id'] != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => GameScreen(
        gameId: game['id'].toString(), isHost: session['is_host'] == true)));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => LobbyScreen(
      roomId: session['id'].toString(),
      roomCode: session['code'].toString(),
      mode: sessionMode,
    )));
  }

  Future<void> _create() async {
    if (!authReady) {
      _message('Estamos preparando tu sesión de invitado. Inténtalo de nuevo en unos segundos.');
      return;
    }
    if (name.text.trim().isEmpty) {
      _message('Escribe tu nombre.');
      return;
    }

    setState(() => loading = true);
    try {
      final room = await rooms.createRoom(
        displayName: name.text,
        mode: mode,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LobbyScreen(
            roomId: room.id,
            roomCode: room.code,
            mode: mode,
          ),
        ),
      );
    } catch (e) {
      _message('No se pudo crear la sala: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _join() async {
    if (!authReady) {
      _message('Estamos preparando tu sesión de invitado. Inténtalo de nuevo en unos segundos.');
      return;
    }
    if (name.text.trim().isEmpty || code.text.trim().length != 6) {
      _message('Introduce tu nombre y un código de 6 caracteres.');
      return;
    }

    setState(() => loading = true);
    try {
      final id = await rooms.joinRoom(
        code: code.text,
        displayName: name.text,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LobbyScreen(
            roomId: id,
            roomCode: code.text.toUpperCase(),
            mode: mode,
          ),
        ),
      );
    } catch (e) {
      _message('No se pudo entrar: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busy = loading || authLoading || !authReady;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 32),
                const Icon(Icons.theater_comedy, size: 66, color: Color(0xFF00C8FF),
                  shadows: [Shadow(color: Color(0x9900C8FF), blurRadius: 24)]),
                const SizedBox(height: 4),
                const Text(
                  'TOTEM',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 8,
                    color: Color(0xFFFF8A2A),
                    shadows: [
                      Shadow(color: Color(0xAAFF8A2A), blurRadius: 22),
                      Shadow(color: Color(0x8800C8FF), blurRadius: 34, offset: Offset(-3, 0)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'MIRA. REACCIONA. ATRAPA.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF00C8FF),
                    letterSpacing: 2.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 42),
                const Text(
                  '¿Cómo te llamas?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: name,
                  maxLength: 24,
                  decoration: const InputDecoration(
                    hintText: 'Tu nombre de jugador',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Tipo de partida',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'local',
                      label: Text('Presencial'),
                      icon: Icon(Icons.groups),
                    ),
                    ButtonSegment(
                      value: 'online',
                      label: Text('Online'),
                      icon: Icon(Icons.public),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (value) {
                    setState(() => mode = value.first);
                  },
                ),
                const SizedBox(height: 24),
                if (authLoading) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  const Text(
                    'Preparando acceso de invitado…',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
                if (activeSession != null) ...[
                  FilledButton.icon(
                    onPressed: busy ? null : _resume,
                    icon: const Icon(Icons.replay),
                    label: const Text('VOLVER A MI PARTIDA'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: const Color(0xFF00C8FF),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (authError != null) ...[
                  Text(
                    'No se pudo iniciar la sesión: $authError',
                    style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                  ),
                  TextButton(
                    onPressed: authLoading ? null : _guest,
                    child: const Text('REINTENTAR'),
                  ),
                ],
                FilledButton(
                  onPressed: busy ? null : _create,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: const Color(0xFFFF8A2A),
                    foregroundColor: const Color(0xFF080B18),
                  ),
                  child: loading
                      ? const CircularProgressIndicator()
                      : const Text('CREAR PARTIDA'),
                ),
                const SizedBox(height: 26),
                const Center(child: Text('O ÚNETE A UNA SALA')),
                const SizedBox(height: 14),
                TextField(
                  controller: code,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'CÓDIGO',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: busy ? null : _join,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: const Text('ENTRAR EN PARTIDA'),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DeckGalleryScreen()),
                  ),
                  icon: const Icon(Icons.style),
                  label: const Text('DESCUBRIR LA BARAJA'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                const SizedBox(height: 28),
                const Text(
                  'De 2 a 8 jugadores · Sin registro · Cada jugador usa su móvil',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
