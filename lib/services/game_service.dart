import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'monotonic_clock.dart';

import 'supabase_service.dart';

class GameService {
  GameService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final SupabaseClient _client = SupabaseService.client;
  final Uuid _uuid;

  Future<void> touchRoomPresence(String roomId) async {
    await _client.rpc('touch_room_presence', params: {'p_room_id': roomId});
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

  Future<List<Map<String, dynamic>>> getStandings(String gameId) async {
    final gameRow = await _client.from('games').select('room_id').eq('id', gameId).single();
    final roomId = gameRow['room_id'].toString();
    final players = await _client.from('room_players')
        .select('user_id, display_name, seat, last_seen_at')
        .eq('room_id', roomId)
        .order('seat');
    final events = await _client.from('game_events')
        .select('actor_user_id')
        .eq('game_id', gameId)
        .eq('event_type', 'capture_resolved');
    final cards = await _client.from('game_cards')
        .select('owner_user_id')
        .eq('game_id', gameId)
        .eq('is_consumed', false);
    final remaining = <String, int>{};
    for (final card in cards) {
      final id = card['owner_user_id']?.toString();
      if (id != null) remaining[id] = (remaining[id] ?? 0) + 1;
    }
    final wins = <String, int>{};
    for (final event in events) {
      final id = event['actor_user_id']?.toString();
      if (id != null) wins[id] = (wins[id] ?? 0) + 1;
    }
    final result = List<Map<String, dynamic>>.from(players);
    for (final player in result) {
      final id = player['user_id']?.toString();
      player['duel_wins'] = wins[id] ?? 0;
      player['remaining_cards'] = remaining[id] ?? 0;
      player['is_eliminated'] = (remaining[id] ?? 0) == 0;
    }
    result.sort((a, b) {
      final aEliminated = a['is_eliminated'] as bool;
      final bEliminated = b['is_eliminated'] as bool;
      final byStatus = aEliminated == bEliminated ? 0 : (aEliminated ? 1 : -1);
      if (byStatus != 0) return byStatus;
      final byWins = (b['duel_wins'] as int).compareTo(a['duel_wins'] as int);
      return byWins != 0 ? byWins : (a['seat'] as int).compareTo(b['seat'] as int);
    });
    return result;
  }

  Future<int> getRemainingCards(String gameId, String userId) async {
    final rows = await _client.from('game_cards').select('id')
      .eq('game_id', gameId).eq('owner_user_id', userId)
      .eq('is_consumed', false).eq('is_face_up', false);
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
      .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public',
        table: 'game_events', filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq, column: 'game_id', value: gameId),
        callback: (_) => onChange())
      .subscribe();
  }

  Future<Map<String, dynamic>> syncCaptureClock() async {
    // Use several NTP-style samples and keep the one with the lowest RTT.
    var bestRttMicros = 1 << 60;
    var bestOffsetMicros = 0;
    for (var i = 0; i < 5; i++) {
      final before = MonotonicClock.microseconds;
      final serverValue = await _client.rpc('capture_clock_sync');
      final after = MonotonicClock.microseconds;
      final serverTime = DateTime.parse(serverValue.toString()).toUtc();
      final serverMicros = serverTime.microsecondsSinceEpoch;
      final rtt = after - before;
      if (rtt < bestRttMicros) {
        bestRttMicros = rtt;
        bestOffsetMicros = serverMicros - ((before + after) ~/ 2);
      }
    }
    return {
      'offsetMicros': bestOffsetMicros,
      'rttMs': (bestRttMicros / 1000).round(),
    };
  }

  Future<Map<String, dynamic>> submitCapture(
    String gameId, {
    required int estimatedServerAtMicros,
    required int estimatedRttMs,
  }) async {
    final result = await _client.rpc('submit_capture_attempt', params: {
      'p_game_id': gameId,
      'p_client_attempt_id': _uuid.v4(),
      'p_estimated_server_at': DateTime.fromMicrosecondsSinceEpoch(estimatedServerAtMicros, isUtc: true).toIso8601String(),
      'p_estimated_rtt_ms': estimatedRttMs,
    });
    if (result is List && result.isNotEmpty) {
      return Map<String, dynamic>.from(result.first as Map);
    }
    if (result is Map) return Map<String, dynamic>.from(result);
    throw const FormatException('Respuesta inesperada al capturar el tótem.');
  }

  Future<Map<String, dynamic>> submitFalseGrab(String gameId) async {
    final result = await _client.rpc('submit_false_grab', params: {'p_game_id': gameId});
    if (result is Map) return Map<String, dynamic>.from(result);
    throw const FormatException('Respuesta inesperada al resolver el agarre fallido.');
  }

  Future<Map<String, dynamic>> resolveCapture(String gameId) async {
    final result = await _client.rpc('resolve_capture_attempts', params: {'p_game_id': gameId});
    if (result is List && result.isNotEmpty) return Map<String, dynamic>.from(result.first as Map);
    if (result is Map) return Map<String, dynamic>.from(result);
    throw const FormatException('Respuesta inesperada al resolver el duelo.');
  }
}
