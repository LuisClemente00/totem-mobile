import 'package:flutter/material.dart';
import '../services/game_service.dart';
import '../services/shake_detector.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.gameId});
  final String gameId;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final detector = ShakeDetector();
  final game = GameService();
  bool active = false, sending = false;
  String status = 'Esperando a que comience el duelo';

  void _activate(bool value) {
    setState(() => active = value);
    if (value) detector.start(_capture); else detector.stop();
  }

  Future<void> _capture() async {
    if (!active || sending) return;
    setState(() { sending = true; status = 'Sacudida detectada. Enviando intento…'; });
    try {
      final result = await game.submitCapture(widget.gameId);
      if (mounted) setState(() => status = 'Respuesta del servidor: ${result.toString()}');
    } catch (e) { if (mounted) setState(() => status = 'Error al enviar: $e'); }
    finally { if (mounted) setState(() => sending = false); }
  }

  @override
  void dispose() { detector.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('TOTEM · PARTIDA')),
    body: Padding(padding: const EdgeInsets.all(24), child: Column(
      mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('RONDA 1', style: TextStyle(color: Colors.white60, letterSpacing: 3)),
        const SizedBox(height: 30),
        Container(width: 210, height: 210,
          decoration: BoxDecoration(shape: BoxShape.circle,
            color: active ? const Color(0xFFB8F34A) : const Color(0xFF1A2030)),
          child: Icon(Icons.bolt, size: 100,
            color: active ? const Color(0xFF10131C) : Colors.white38)),
        const SizedBox(height: 30),
        Text(active ? '¡ATRAPA EL TÓTEM!' : 'PREPÁRATE',
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Text(status, textAlign: TextAlign.center),
        const SizedBox(height: 26),
        FilledButton(onPressed: sending ? null : () => _activate(!active),
          child: Text(active ? 'DESACTIVAR PRUEBA DE SHAKE' : 'ACTIVAR PRUEBA DE SHAKE')),
        const SizedBox(height: 14),
        const Text('Control provisional para pruebas. El duelo automático y las reglas se implementarán después.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.white54)),
      ],
    )),
  );
}
