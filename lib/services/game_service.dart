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

  Future<void> beginDuel(String gameId, String symbolId) async {
    await _client.rpc('begin_duel', params: {
      'p_game_id': gameId,
      'p_symbol_id': symbolId,
    });
  }

  Future<Map<String, dynamic>> getGame(String gameId) async {
    final row = await _client.from('games').select(
      'id, room_id, status, mode, round_number, active_duel, duel_symbol, winner_user_id, state',
    ).eq('id', gameId).single();
    return Map<String, dynamic>.from(row);
  }

  Future<Map<String, dynamic>> revealNextCard(String gameId) async {
    final result = await _client.rpc('reveal_next_card', params: {'p_game_id': gameId});
    return Map<String, dynamic>.from(result as Map);
  }

  Future<List<Map<String, dynamic>>> getVisibleCards(String gameId) async {
    final rows = await _client.from('game_cards').select(
      'id, owner_user_id, position, symbol_id, card_data, is_face_up, revealed_at',
    ).eq('game_id', gameId).eq('is_face_up', true).order('revealed_at');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<int> getRemainingCards(String gameId, String userId) async {
    final rows = await _client.from('game_cards').select('id')
      .eq('game_id', gameId).eq('owner_user_id', userId).eq('is_face_up', false);
    return rows.length;
  }

  RealtimeChannel watchGame(String gameId, void Function() onChange) {
    return _client.channel('game:$gameId:state')
      .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public',
        table: 'games', filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq, column: 'id', value: gameId),
        callback: (_) => onChange())
      .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public',
        table: 'game_cards', filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq, column: 'game_id', value: gameId),
        callback: (_) => onChange())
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
