import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'supabase_service.dart';

class GameService {
  GameService({Uuid? uuid, Random? random})
      : _uuid = uuid ?? const Uuid(),
        _random = random ?? Random();

  final SupabaseClient _client = SupabaseService.client;
  final Uuid _uuid;
  final Random _random;

  static const symbols = <String>[
    'comet',
    'crown',
    'moon',
    'flame',
    'leaf',
    'lightning',
    'diamond',
    'spiral',
  ];

  String get nextSymbol => symbols[_random.nextInt(symbols.length)];

  Future<void> beginDuel(String gameId, String symbolId) async {
    await _client.rpc('begin_duel', params: {
      'p_game_id': gameId,
      'p_symbol_id': symbolId,
    });
  }

  Future<Map<String, dynamic>> getGame(String gameId) async {
    final row = await _client
        .from('games')
        .select(
          'id, room_id, status, mode, round_number, active_duel, '
          'duel_symbol, winner_user_id',
        )
        .eq('id', gameId)
        .single();
    return Map<String, dynamic>.from(row);
  }

  RealtimeChannel watchGame(String gameId, void Function() onChange) {
    return _client
        .channel('game:$gameId:state')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'games',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: gameId,
          ),
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  Future<Map<String, dynamic>> submitCapture(String gameId) async {
    final result = await _client.rpc('submit_capture_attempt', params: {
      'p_game_id': gameId,
      'p_client_attempt_id': _uuid.v4(),
    });

    if (result is List && result.isNotEmpty) {
      return Map<String, dynamic>.from(result.first as Map);
    }
    if (result is Map) return Map<String, dynamic>.from(result);
    throw const FormatException('Respuesta inesperada al capturar el tótem.');
  }
}
