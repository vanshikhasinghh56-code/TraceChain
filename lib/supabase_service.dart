
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://dknucfwdewiroxdhhmmu.supabase.co',
      publishableKey:
          'sb_publishable_1Nx_s1jfDB7Sr6Xx57rRUw_kCz7vMIa',
      accessToken: () async {
        final user = FirebaseAuth.instance.currentUser;

        if (user == null) {
          return null;
        }

        final token = await user.getIdToken();

        if (token == null || token.isEmpty) {
          return null;
        }

        return token;
      },
    );
  }

  static SupabaseClient get client {
    return Supabase.instance.client;
  }
}
