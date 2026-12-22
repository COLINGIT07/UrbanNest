import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/l10n_extension.dart';
import '../services/auth_service.dart';
import '../services/permissions_provider.dart';
import '../utils/constants.dart';
import '../utils/top_toast.dart';
import '../utils/network_error_message.dart';
import 'home_screen.dart';
import 'register_screen.dart';
import 'admin_mobile_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;
  static const _forgotCooldownPrefsKey = 'urbannest_forgot_password_cooldown_until_ms';
  final ValueNotifier<int> _forgotCooldownSeconds = ValueNotifier(0);
  DateTime? _forgotCooldownUntil;
  Timer? _forgotCooldownTimer;

  @override
  void initState() {
    super.initState();
    _restoreForgotCooldown();
  }

  int _secondsUntil(DateTime deadline) {
    final remainingMs = deadline.difference(DateTime.now()).inMilliseconds;
    return remainingMs <= 0 ? 0 : (remainingMs + 999) ~/ 1000;
  }

  Future<void> _restoreForgotCooldown() async {
    final prefs = await SharedPreferences.getInstance();
    final expiryMs = prefs.getInt(_forgotCooldownPrefsKey);
    if (expiryMs == null) return;

    final deadline = DateTime.fromMillisecondsSinceEpoch(expiryMs);
    final remaining = _secondsUntil(deadline);
    if (!mounted) return;

    if (remaining == 0) {
      await _removeExpiredCooldown(expiryMs);
      return;
    }

    _forgotCooldownUntil = deadline;
    _forgotCooldownSeconds.value = remaining;
    _startForgotCooldownTicker();
  }

  void _startForgotCooldown() {
    final deadline = DateTime.now().add(const Duration(seconds: 60));
    _forgotCooldownUntil = deadline;
    _forgotCooldownSeconds.value = _secondsUntil(deadline);
    unawaited(_saveForgotCooldown(deadline.millisecondsSinceEpoch));
    _startForgotCooldownTicker();
  }

  void _startForgotCooldownTicker() {
    _forgotCooldownTimer?.cancel();
    _updateForgotCooldown();
    if (_forgotCooldownSeconds.value == 0) return;

    _forgotCooldownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateForgotCooldown(),
    );
  }

  void _updateForgotCooldown() {
    final deadline = _forgotCooldownUntil;
    if (deadline == null) {
      _forgotCooldownSeconds.value = 0;
      return;
    }

    final remaining = _secondsUntil(deadline);
    _forgotCooldownSeconds.value = remaining;
    if (remaining == 0) {
      _forgotCooldownTimer?.cancel();
      _forgotCooldownTimer = null;
      _forgotCooldownUntil = null;
      unawaited(_removeExpiredCooldown(deadline.millisecondsSinceEpoch));
    }
  }

  Future<void> _saveForgotCooldown(int expiryMs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_forgotCooldownPrefsKey, expiryMs);
  }

  Future<void> _removeExpiredCooldown(int expiryMs) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getInt(_forgotCooldownPrefsKey) == expiryMs) {
      await prefs.remove(_forgotCooldownPrefsKey);
    }
  }

  @override
  void dispose() {
    _forgotCooldownTimer?.cancel();
    _forgotCooldownSeconds.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _showForgotPasswordSheet() {
    final forgotEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    bool isSending = false;
    String? statusMsg;
    bool statusIsError = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.l10n.forgotPassword, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18)),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(context.l10n.enterEmailToReset, style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                const SizedBox(height: 20),
                TextField(
                  controller: forgotEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: context.l10n.email,
                    labelStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: Icon(Icons.email_outlined, color: AppTheme.borderColor(context)),
                    filled: true,
                    fillColor: AppTheme.bg(context),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                if (statusMsg != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    statusMsg!,
                    style: TextStyle(
                      color: statusIsError ? Colors.redAccent : AppTheme.borderColor(context),
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ValueListenableBuilder<int>(
                    valueListenable: _forgotCooldownSeconds,
                    builder: (context, cooldownSeconds, _) => ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.borderColor(context),
                        foregroundColor: AppTheme.onAccent(context),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: (isSending || cooldownSeconds > 0)
                          ? null
                          : () async {
                              final emailStr = forgotEmailCtrl.text.trim().toLowerCase();
                              if (emailStr.isEmpty || !emailStr.contains('@')) {
                                setSheetState(() {
                                  statusMsg = 'Please enter a valid email address.';
                                  statusIsError = true;
                                });
                                return;
                              }
                              setSheetState(() => isSending = true);
                              String? requestError;
                              try {
                                await Supabase.instance.client.auth.resetPasswordForEmail(
                                  emailStr,
                                  redirectTo: 'io.urbannest.app://reset-password',
                                );
                              } on AuthException catch (error) {
                                final message = error.message.toLowerCase();
                                if (NetworkErrorMessage.isNetworkFailure(error)) {
                                  requestError = NetworkErrorMessage.localized(context);
                                } else if (message.contains('email_address_not_authorized') ||
                                    message.contains('email address not authorized')) {
                                  requestError = 'Supabase email delivery is not enabled for this address. Configure custom SMTP in Supabase Auth.';
                                } else if (message.contains('rate limit') ||
                                    message.contains('too many requests')) {
                                  requestError = 'Too many reset emails were requested. Please wait and try again.';
                                } else {
                                  requestError = 'Could not send the reset email. Please try again.';
                                }
                              } catch (error) {
                                requestError = NetworkErrorMessage.isNetworkFailure(error)
                                    ? NetworkErrorMessage.localized(context)
                                    : 'Could not send the reset email. Please try again.';
                              }
                              if (!context.mounted) return;
                              if (requestError == null) {
                                _startForgotCooldown();
                              }
                              setSheetState(() {
                                isSending = false;
                                statusMsg = requestError ??
                                    'If this email is registered, a reset link has been sent. Check your inbox and spam folder.';
                                statusIsError = requestError != null;
                              });
                            },
                      child: isSending
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                          : Text(
                              cooldownSeconds > 0
                                  ? 'Resend in ${cooldownSeconds}s'
                                  : 'Send Reset Link',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _login() async {
    setState(() {
      _error = null;
      _loading = true;
    });
    final auth = Provider.of<AuthService>(context, listen: false);
    final emailInput = _emailCtrl.text.trim().toLowerCase();
    final result = await auth.login(emailInput, _passCtrl.text, context);

    setState(() => _loading = false);

    if (!mounted) return;

    if (result['success'] == true) {
      TopToast.show(context, 'Welcome back!', type: ToastType.success);
      final role = auth.user?['role']?.toString().toLowerCase() ?? 'member';
      final email = auth.user?['email']?.toString().toLowerCase() ?? emailInput;
      final perm = Provider.of<PermissionsProvider>(context, listen: false);
      await perm.updateUser(auth.userId, auth.user?['role']);
      goHome(context, role, email);
    } else {
      final errMsg = NetworkErrorMessage.sanitize(
        context,
        result['message'] ?? 'Incorrect email or password. Please try again.',
      );
      setState(() => _error = errMsg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2C2219), AppTheme.bg(context), Color(0xFF14100D)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo Emblem
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.card(context),
                      border: Border.all(color: AppTheme.borderColor(context), width: 2),
                      boxShadow: [
                        BoxShadow(color: AppTheme.borderColor(context).withOpacity(0.3), blurRadius: 20, spreadRadius: 5),
                      ],
                    ),
                    child: Icon(Icons.home_rounded, size: 52, color: AppTheme.borderColor(context)),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    context.l10n.appTitle,
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.borderColor(context), letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 4),
                  Text(context.l10n.liveStylishLiveBetter, style: TextStyle(color: Colors.grey[400], fontSize: 13, letterSpacing: 0.5)),
                  const SizedBox(height: 36),

                  // Glassmorphism Card Container
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.card(context).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.2)),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 25, offset: const Offset(0, 10)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.welcomeBack,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(context.l10n.signIn, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                        const SizedBox(height: 24),

                        // Email Field
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: context.l10n.email,
                            labelStyle: TextStyle(color: Colors.grey[400]),
                            prefixIcon: Icon(Icons.email_outlined, color: AppTheme.borderColor(context)),
                            filled: true,
                            fillColor: AppTheme.bg(context),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Password Field
                        TextField(
                          controller: _passCtrl,
                          obscureText: _obscure,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: context.l10n.password,
                            labelStyle: TextStyle(color: Colors.grey[400]),
                            prefixIcon: Icon(Icons.lock_outline, color: AppTheme.borderColor(context)),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                            filled: true,
                            fillColor: AppTheme.bg(context),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showForgotPasswordSheet,
                            child: Text(context.l10n.forgotPassword, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Color(0xFFEF5350).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Color(0xFFEF5350).withOpacity(0.4)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline_rounded, color: Color(0xFFEF5350), size: 20),
                                const SizedBox(width: 10),
                                Expanded(child: Text(_error!, style: TextStyle(color: Color(0xFFEF5350), fontSize: 13, fontWeight: FontWeight.w500))),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Login Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.borderColor(context),
                              foregroundColor: AppTheme.onAccent(context),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 4,
                            ),
                            child: _loading
                                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                                : Text(context.l10n.signIn, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Register Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
                        },
                        child: Text(context.l10n.dontHaveAccount, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}