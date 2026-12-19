import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const url = 'https://fgccpopvfxtxnumwfcez.supabase.co';
  static const publishableKey = 'sb_publishable__gc7MbfuYApAPicdhZsQmw_4NP3AZNu';

  static Future<void> init() async {
    await Supabase.initialize(url: url, publishableKey: publishableKey);
  }

  static SupabaseClient get client => Supabase.instance.client;
}