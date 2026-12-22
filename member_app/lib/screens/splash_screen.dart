import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/l10n_extension.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../services/permissions_provider.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import 'admin_mobile_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _controller.forward();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.loadUser(context);

    if (!auth.isLoggedIn) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    final perm = Provider.of<PermissionsProvider>(context, listen: false);
    await perm.updateUser(auth.userId, auth.user?['role']);

    final email = auth.user?['email']?.toString().toLowerCase() ?? '';
    final role = auth.user?['role']?.toString().toLowerCase() ?? 'member';
    goHome(context, role, email);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.borderColor(context), width: 2),
                ),
                child: Icon(Icons.home_outlined, size: 60, color: AppTheme.borderColor(context)),
              ),
              const SizedBox(height: 24),
              Text(
                context.l10n.appTitle,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.borderColor(context),
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.liveStylishLiveBetter,
                style: TextStyle(color: Colors.grey[400], fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}