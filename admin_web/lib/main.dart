import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'l10n/app_localizations.dart';
import 'screens/admin_login_screen.dart';
import 'screens/admin_dashboard.dart';
import 'services/admin_auth_service.dart';
import 'services/admin_locale_provider.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );
  runApp(const UrbanNestAdminApp());
}

class UrbanNestAdminApp extends StatelessWidget {
  const UrbanNestAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AdminAuthService()),
        ChangeNotifierProvider(create: (_) => AdminLocaleProvider()),
      ],
      child: Consumer<AdminLocaleProvider>(
        builder: (context, localeProvider, _) {
          return MaterialApp(
            title: 'UrbanNest Admin',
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
            theme: ThemeData(
              brightness: Brightness.dark,
              primaryColor: AppColors.gold,
              scaffoldBackgroundColor: const Color(0xFF0F0F0F),
              textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
              colorScheme: const ColorScheme.dark(
                primary: AppColors.gold,
                surface: Color(0xFF1A1A1A),
              ),
            ),
            home: const AdminLoginScreen(),
            routes: {
              '/dashboard': (_) => const AdminDashboard(),
            },
          );
        },
      ),
    );
  }
}
