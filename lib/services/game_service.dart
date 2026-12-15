import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'supabase_service.dart';

class GameService {
  GameService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final SupabaseClient _client = SupabaseService.client;
  final Uuid _uuid;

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

  Future<Map<String, dynamic>> syncCaptureClock() async {
    final before = DateTime.now().toUtc();
    final serverValue = await _client.rpc('capture_clock_sync');
    final after = DateTime.now().toUtc();
    final serverTime = DateTime.parse(serverValue.toString()).toUtc();
    final midpoint = before.add(after.difference(before) ~/ 2);
    return {
      'offset': serverTime.difference(midpoint),
      'rttMs': after.difference(before).inMilliseconds,
    };
  }

  Future<Map<String, dynamic>> submitCapture(
    String gameId, {
    required DateTime estimatedServerAt,
    required int estimatedRttMs,
  }) async {
    final result = await _client.rpc('submit_capture_attempt', params: {
      'p_game_id': gameId,
      'p_client_attempt_id': _uuid.v4(),
      'p_estimated_server_at': estimatedServerAt.toUtc().toIso8601String(),
      'p_estimated_rtt_ms': estimatedRttMs,
    });
    if (result is List && result.isNotEmpty) {
      return Map<String, dynamic>.from(result.first as Map);
    }
    if (result is Map) return Map<String, dynamic>.from(result);
    throw const FormatException('Respuesta inesperada al capturar el tótem.');
  }

  Future<Map<String, dynamic>> resolveCapture(String gameId) async {
    final result = await _client.rpc('resolve_capture_attempts', params: {'p_game_id': gameId});
    if (result is List && result.isNotEmpty) return Map<String, dynamic>.from(result.first as Map);
    if (result is Map) return Map<String, dynamic>.from(result);
    throw const FormatException('Respuesta inesperada al resolver el duelo.');
  }
}
