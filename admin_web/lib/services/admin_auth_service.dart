import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class AdminAuthService with ChangeNotifier {
  Map<String, dynamic>? _admin;
  bool get isLoggedIn => _admin != null;
  Map<String, dynamic>? get admin => _admin;
  int get adminId => _admin?['id'] ?? 1;

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final res = await sb.Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (res.user != null) {
        final userDoc = await sb.Supabase.instance.client
            .from('users')
            .select()
            .eq('email', email)
            .eq('role', 'admin')
            .maybeSingle();

        if (userDoc != null) {
          if (userDoc['status'] == 'disabled') {
            await sb.Supabase.instance.client.auth.signOut();
            _admin = null;
            notifyListeners();
            return {'success': false, 'message': 'Your account has been disabled.'};
          }
          _admin = userDoc;
          notifyListeners();
          return {'success': true};
        } else {
          return {'success': false, 'message': 'Not authorized as admin'};
        }
      }
      return {'success': false, 'message': 'Invalid credentials'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  void logout() async {
    await sb.Supabase.instance.client.auth.signOut();
    _admin = null;
    notifyListeners();
  }
}
