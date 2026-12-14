import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class GameService {
  final SupabaseClient _client = SupabaseService.client;

  Future<void> beginDuel(String gameId, String symbolId) async {
    await _client.rpc('begin_duel', params: {'p_game_id': gameId, 'p_symbol_id': symbolId});
  }

  Future<Map<String, dynamic>> submitCapture(String gameId) async {
    final result = await _client.rpc('submit_capture_attempt', params: {'p_game_id': gameId});
    return (result as List).first as Map<String, dynamic>;
  }
}
