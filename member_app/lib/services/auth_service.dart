import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../screens/login_screen.dart';
import 'theme_service.dart';
import '../utils/constants.dart';
import '../utils/network_error_message.dart';
import '../utils/l10n_helpers.dart';

const bool kConfirmLogout = true;

class AuthService with ChangeNotifier {
  Map<String, dynamic>? _user;
  bool _isLoading = false;
  sb.RealtimeChannel? _userStatusSubscription;

  Map<String, dynamic>? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isLoading => _isLoading;

  int get userId {
    if (_user == null) return 0;
    final idVal = _user!['id'];
    if (idVal is int) return idVal;
    if (idVal is num) return idVal.toInt();
    if (idVal != null) return int.tryParse(idVal.toString()) ?? 0;
    return 0;
  }

  AuthService() {
    loadUser();
  }

  @override
  void dispose() {
    _cancelUserStatusListener();
    super.dispose();
  }

  void _cancelUserStatusListener() {
    if (_userStatusSubscription != null) {
      try {
        sb.Supabase.instance.client.removeChannel(_userStatusSubscription!);
      } catch (_) {}
      _userStatusSubscription = null;
    }
  }

  void _setupUserStatusListener(String userEmail, BuildContext? context) {
    _cancelUserStatusListener();
    try {
      _userStatusSubscription = sb.Supabase.instance.client
          .channel('user-status-$userEmail')
          .onPostgresChanges(
            event: sb.PostgresChangeEvent.all,
            schema: 'public',
            table: 'users',
            filter: sb.PostgresChangeFilter(
              type: sb.PostgresChangeFilterType.eq,
              column: 'email',
              value: userEmail,
            ),
            callback: (payload) async {
              final newRecord = payload.newRecord;
              if (newRecord != null) {
                final status = (newRecord['status'] ?? 'active').toString().toLowerCase();
                if (status == 'suspended' || status == 'disabled') {
                  debugPrint('User account status changed to $status. Forcing logout...');
                  await logout();
                  if (context != null && context.mounted) {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: AppTheme.card(context),
                        title: const Text('Account Suspended', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                        content: const Text(
                          'Your account has been suspended. Please contact support.',
                          style: TextStyle(color: Colors.white),
                        ),
                        actions: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.borderColor(context), foregroundColor: AppTheme.onAccent(context)),
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                                (route) => false,
                              );
                            },
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  }
                }
              }
            },
          )
          .subscribe();
    } catch (e) {
      debugPrint('User status listener error: $e');
    }
  }

  Future<void> loadUser([BuildContext? context]) async {
    final session = sb.Supabase.instance.client.auth.currentSession;
    if (session != null && session.user.email != null) {
      try {
        final emailLower = session.user.email!.trim().toLowerCase();
        final res = await sb.Supabase.instance.client
            .from('users')
            .select()
            .ilike('email', emailLower)
            .maybeSingle();

        if (res != null) {
          final status = (res['status'] ?? 'active').toString().toLowerCase();
          if (status == 'suspended' || status == 'disabled') {
            await sb.Supabase.instance.client.auth.signOut();
            _user = null;
            notifyListeners();
            return;
          }
          _user = Map<String, dynamic>.from(res);
          final rawRole = (_user!['role'] ?? 'member').toString();
          var normalized = rawRole.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
          if (emailLower == 'admin@urbannest.com' || normalized == 'owner') {
            normalized = 'admin';
          }
          _user!['role'] = normalized;

          if (context != null) {
            _setupUserStatusListener(emailLower, context);
          }

          notifyListeners();
        } else {
          await sb.Supabase.instance.client.auth.signOut();
          _user = null;
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Load user error: $e');
      }
    }
  }

  String _cleanErrorMessage(dynamic e) {
    if (NetworkErrorMessage.isNetworkFailure(e)) {
      return NetworkErrorMessage.sanitizeEnglish(e);
    }

    if (e is sb.AuthException) {
      final msg = e.message;
      final msgLower = msg.toLowerCase();
      if (msgLower.contains('email not confirmed')) {
        return 'Email not confirmed! Go to Supabase Dashboard > Authentication > Providers > Email and turn OFF "Confirm email".';
      }
      return msg;
    }

    final errStr = e.toString();
    if (errStr.toLowerCase().contains('socketexception') || errStr.toLowerCase().contains('network')) {
      return 'Unable to connect. Please check your internet connection.';
    }
    return errStr;
  }

  Future<Map<String, dynamic>> login(String email, String password, [BuildContext? context]) async {
    _isLoading = true;
    notifyListeners();

    final emailLower = email.trim().toLowerCase();

    try {
      final response = await sb.Supabase.instance.client.auth.signInWithPassword(
        email: emailLower,
        password: password,
      );

      if (response.user != null) {
        return await _finalizeLogin(emailLower, context);
      }
      return {'success': false, 'message': 'Login failed. Please check credentials.'};
    } catch (e) {
      debugPrint('Sign in failed: $e');
      if (NetworkErrorMessage.isNetworkFailure(e)) {
        return {
          'success': false,
          'message': NetworkErrorMessage.sanitizeEnglish(e),
        };
      }

      try {
        final profile = await sb.Supabase.instance.client
            .from('users')
            .select()
            .ilike('email', emailLower)
            .maybeSingle();

        if (profile != null) {
          try {
            await sb.Supabase.instance.client.auth.signUp(
              email: emailLower,
              password: password,
            );
          } catch (_) {}

          final retryResponse = await sb.Supabase.instance.client.auth.signInWithPassword(
            email: emailLower,
            password: password,
          );

          if (retryResponse.user != null) {
            return await _finalizeLogin(emailLower, context);
          }
        }
      } catch (recoveryErr) {
        debugPrint('Auto-recovery error: $recoveryErr');
      }

      return {'success': false, 'message': _cleanErrorMessage(e)};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> _finalizeLogin(String emailLower, [BuildContext? context]) async {
    final client = sb.Supabase.instance.client;
    Map<String, dynamic>? profile;
    Object? profileReadError;
    try {
      profile = await client
          .from('users')
          .select()
          .ilike('email', emailLower)
          .maybeSingle();
    } catch (dbErr) {
      profileReadError = dbErr;
      debugPrint('Profile fetch error: $dbErr');
    }

    // A database rebuild can remove public.users rows while leaving Auth users intact.
    // Restore the missing profile as a member; never grant admin from client metadata.
    if (profile == null) {
      final authUser = client.auth.currentUser;
      if (authUser == null) {
        return {
          'success': false,
          'message': 'Sign-in session expired. Please try signing in again.',
        };
      }

      final metadata = authUser.userMetadata ?? const <String, dynamic>{};
      final fallbackName = emailLower.split('@').first;
      final displayName = (metadata['full_name'] ?? metadata['name'] ?? fallbackName)
          .toString()
          .trim();

      try {
        profile = await client
            .from('users')
            .upsert({
              'name': displayName.isEmpty ? fallbackName : displayName,
              'email': emailLower,
              'phone': metadata['phone']?.toString() ?? '',
              'role': 'member',
              'status': 'active',
            }, onConflict: 'email')
            .select()
            .single();
      } catch (restoreError) {
        debugPrint('Profile restoration failed: $restoreError');
        await client.auth.signOut();
        _user = null;
        notifyListeners();
        final detail = _cleanErrorMessage(restoreError);
        return {
          'success': false,
          'message': 'Sign-in succeeded, but the app profile could not be restored. $detail',
        };
      }
    }

    if (profile == null) {
      await client.auth.signOut();
      _user = null;
      notifyListeners();
      final detail = profileReadError == null
          ? ''
          : ' ${_cleanErrorMessage(profileReadError)}';
      return {
        'success': false,
        'message': 'Could not load your app profile.$detail',
      };
    }

    final status = (profile['status'] ?? 'active').toString().toLowerCase();
    if (status == 'suspended' || status == 'disabled') {
      await sb.Supabase.instance.client.auth.signOut();
      _user = null;
      notifyListeners();
      return {'success': false, 'message': 'Your account has been suspended. Please contact support.'};
    }

    _user = Map<String, dynamic>.from(profile);
    final rawRole = (_user!['role'] ?? 'member').toString();
    var normalized = rawRole.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
    if (emailLower == 'admin@urbannest.com' || normalized == 'owner') {
      normalized = 'admin';
    }
    _user!['role'] = normalized;

    if (context != null) {
      _setupUserStatusListener(emailLower, context);
    }

    notifyListeners();
    return {'success': true, 'message': 'Login successful'};
  }

  Future<Map<String, dynamic>> register(String name, String email, String password, {String? phone, DateTime? dob}) async {
    _isLoading = true;
    notifyListeners();

    final nameTrimmed = name.trim();
    final emailLower = email.trim().toLowerCase();

    try {
      final response = await sb.Supabase.instance.client.auth.signUp(
        email: emailLower,
        password: password,
        data: {
          'name': nameTrimmed,
          'phone': phone?.trim() ?? '',
          if (dob != null) 'dob': dob.toIso8601String().substring(0, 10),
        },
      );

      if (response.user != null) {
        // public.users is created by the trusted auth.users database trigger.
        // Do not write directly to users here: sign-up may not have a session
        // while Supabase waits for the member to confirm their email.
        if (response.session != null) {
          try {
            final profile = await sb.Supabase.instance.client
                .from('users')
                .select()
                .eq('auth_user_id', response.user!.id)
                .maybeSingle();
            if (profile != null) {
              _user = Map<String, dynamic>.from(profile);
            } else {
              await sb.Supabase.instance.client.auth.signOut();
              return {
                'success': true,
                'signedIn': false,
                'message': 'Account created. Please sign in to continue.',
              };
            }
          } catch (profileError) {
            debugPrint('Created account profile lookup failed: $profileError');
            await sb.Supabase.instance.client.auth.signOut();
            return {
              'success': true,
              'signedIn': false,
              'message': 'Account created. Please sign in to continue.',
            };
          }
        }

        notifyListeners();
        return {
          'success': true,
          'signedIn': response.session != null && _user != null,
          'message': response.session == null
              ? 'Account created. Check your email to confirm your account.'
              : 'Registered successfully',
        };
      }
      return {'success': false, 'message': 'Registration failed. Please try again.'};
    } catch (e) {
      final errStr = e.toString();
      String userMsg = _cleanErrorMessage(e);
      if (errStr.contains('users_name_unique') || (errStr.toLowerCase().contains('unique') && errStr.toLowerCase().contains('name'))) {
        userMsg = 'This name is already taken';
      }
      return {'success': false, 'message': userMsg};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _cancelUserStatusListener();
    await sb.Supabase.instance.client.auth.signOut();
    _user = null;
    notifyListeners();
  }

  static bool _isLoggingOut = false;

  /// Unified Logout Confirmation Dialog function used across admin and member screens
  static Future<void> confirmAndLogout(BuildContext context) async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      if (kConfirmLogout) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.card(context),
            title: Text(
              localizedUiText(context, 'Log Out', '退出登录', 'Log Keluar'),
              style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
            ),
            content: Text(
              localizedUiText(context, 'Do you want to log out?', '确定要退出登录吗？', 'Adakah anda pasti mahu log keluar?'),
              style: TextStyle(color: AppTheme.text(context)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  localizedUiText(context, 'Cancel', '取消', 'Batal'),
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.borderColor(context), foregroundColor: AppTheme.onAccent(context)),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  localizedUiText(context, 'Log Out', '退出登录', 'Log Keluar'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );

        if (confirmed != true) {
          _isLoggingOut = false;
          return;
        }
      }

      if (!context.mounted) {
        _isLoggingOut = false;
        return;
      }

      // Reset the account palette before the login route is shown.
      await context.read<ThemeProvider>().loadUserTheme(null);

      // Navigate directly to Login so the previous screen is removed immediately.
      final navigator = Navigator.of(context, rootNavigator: true);
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );

      // 2. Sign out and cancel subscriptions AFTER navigation is complete
      final authService = context.read<AuthService>();
      await authService.logout();
    } finally {
      _isLoggingOut = false;
    }
  }
}