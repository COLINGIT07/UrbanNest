import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'services/locale_provider.dart';
import 'services/cart_provider.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/address_service.dart';
import 'services/rewards_service.dart';
import 'services/notification_service.dart';
import 'services/theme_service.dart';
import 'services/wallet_service.dart';
import 'services/badge_provider.dart';
import 'services/permissions_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/reset_password_screen.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const UrbanNestApp());
}

class UrbanNestApp extends StatefulWidget {
  const UrbanNestApp({super.key});

  @override
  State<UrbanNestApp> createState() => _UrbanNestAppState();
}

class _UrbanNestAppState extends State<UrbanNestApp> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      if (event == AuthChangeEvent.passwordRecovery) {
        navigatorKey.currentState?.pushNamedAndRemoveUntil('/reset-password', (route) => false);
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => AddressService()),
        ChangeNotifierProvider(create: (_) => RewardsService()),
        ChangeNotifierProvider(create: (_) => NotificationService()),
        ChangeNotifierProxyProvider<AuthService, PermissionsProvider>(
          create: (_) => PermissionsProvider(),
          update: (context, auth, perm) {
            final p = perm ?? PermissionsProvider();
            if (auth.isLoggedIn) {
              p.updateUser(auth.userId, auth.user?['role']);
            } else {
              p.clear();
            }
            return p;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, WalletService>(
          create: (_) => WalletService(),
          update: (context, auth, wallet) {
            final w = wallet ?? WalletService();
            w.setUser(auth.isLoggedIn ? auth.userId : null);
            return w;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, CartProvider>(
          create: (_) => CartProvider(),
          update: (context, auth, cart) {
            final c = cart ?? CartProvider();
            c.setUser(auth.isLoggedIn ? auth.userId : null);
            return c;
          },
        ),
        ChangeNotifierProxyProvider2<AuthService, CartProvider, BadgeProvider>(
          create: (_) => BadgeProvider(),
          update: (context, auth, cart, badge) {
            final b = badge ?? BadgeProvider();
            b.setUser(auth.isLoggedIn ? auth.userId : null);
            b.updateCartCount(cart.cartCount);
            return b;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, ThemeProvider>(
          create: (_) => ThemeProvider(),
          update: (context, auth, theme) {
            final t = theme ?? ThemeProvider();
            t.loadUserTheme(auth.isLoggedIn ? auth.userId : null);
            return t;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, LocaleProvider>(
          create: (_) => LocaleProvider(),
          update: (context, auth, locale) {
            final provider = locale ?? LocaleProvider();
            provider.loadUserLocale(auth.isLoggedIn ? auth.userId : null);
            return provider;
          },
        ),
        Provider(create: (_) => ApiService()),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, themeProvider, localeProvider, _) {
          return MaterialApp(
            title: 'UrbanNest',
            navigatorKey: navigatorKey,
            navigatorObservers: [appRouteObserver],
            debugShowCheckedModeBanner: false,
            locale: localeProvider.locale,
            supportedLocales: const [
              Locale('en'),
              Locale('zh'),
              Locale('ms'),
            ],
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              final mediaQueryData = MediaQuery.of(context);
              return MediaQuery(
                data: mediaQueryData.copyWith(
                  textScaler: TextScaler.linear(
                    mediaQueryData.textScaler.scale(1.0).clamp(0.85, 1.15),
                  ),
                ),
                child: child!,
              );
            },
            theme: themeProvider.getThemeData(),
            darkTheme: themeProvider.getThemeData(),
            themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const SplashScreen(),
            routes: {
              '/login': (_) => const LoginScreen(),
              '/home': (_) => const HomeScreen(),
              '/reset-password': (_) => const ResetPasswordScreen(),
            },
          );
        },
      ),
    );
  }
}
