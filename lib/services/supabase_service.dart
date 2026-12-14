import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();
  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> ensureGuestSession() async {
    if (client.auth.currentSession == null) {
      await client.auth.signInAnonymously();
    }
  }

  static String? get currentUserId => client.auth.currentUser?.id;
}
