import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class RoomService {
  final SupabaseClient _client = SupabaseService.client;

  Future<({String id, String code})> createRoom({
    required String displayName,
    required String mode,
    int maxPlayers = 8,
  }) async {
    final result = await _client.rpc('create_room', params: {
      'p_display_name': displayName.trim(),
      'p_mode': mode,
      'p_max_players': maxPlayers,
    });
    final row = (result as List).first as Map<String, dynamic>;
    return (id: row['room_id'] as String, code: row['room_code'] as String);
  }

  Future<String> joinRoom({required String code, required String displayName}) async {
    final result = await _client.rpc('join_room', params: {
      'p_code': code.trim().toUpperCase(),
      'p_display_name': displayName.trim(),
    });
    return result as String;
  }

  Future<void> touchPresence(String roomId) async {
    await _client.rpc('touch_room_presence', params: {'p_room_id': roomId});
  }

  Future<void> setReady(String roomId, bool ready) async {
    await _client.rpc('set_player_ready', params: {
      'p_room_id': roomId,
      'p_ready': ready,
    });
  }

  Future<String> startGame(String roomId, String mode) async {
    final result = await _client.rpc('start_game', params: {
      'p_room_id': roomId,
      'p_mode': mode,
    });
    return result as String;
  }

  Future<List<Map<String, dynamic>>> getPlayers(String roomId) async {
    final rows = await _client
        .from('room_players')
        .select('user_id, display_name, seat, is_ready, is_host, last_seen_at')
        .eq('room_id', roomId)
        .order('seat');
    return List<Map<String, dynamic>>.from(rows);
  }

  RealtimeChannel watchPlayers(String roomId, void Function() onChange) {
    return _client
        .channel('room:$roomId:players')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_players',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  RealtimeChannel watchGameStart(
    String roomId,
    void Function(String gameId) onStarted,
  ) {
    return _client
        .channel('room:$roomId:game-start')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'games',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (payload) {
            final id = payload.newRecord['id']?.toString();
            if (id != null && id.isNotEmpty) onStarted(id);
          },
        )
        .subscribe();
  }

  Future<void> removeChannel(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}
