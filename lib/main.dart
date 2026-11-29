import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'l10n/app_translations.dart';
import 'screens/home_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/client/client_home_screen.dart';
import 'screens/velos/gestion_velos_screen.dart';

import 'screens/fournisseurs/gestion_fournisseurs_screen.dart';
import 'screens/stations/consultation_stations_screen.dart';
import 'screens/rental_screen.dart';
import 'screens/return_bike_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/routes_and_missions_screen.dart';
import 'screens/subscriptions_and_movements_screen.dart';
import 'services/auth_service.dart';
import 'services/data_service.dart';
import 'services/firebase_service.dart';
import 'services/prefs_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialisation de SharedPreferences
  await PrefsService.instance.init();

  // 2. Restaurer la langue et le rôle mémorisés
  LocalizationService.instance.initFromPrefs();
  VeloSfDataService.instance.initFromPrefs();

  // 3. Initialisation de Firebase
  await FirebaseService.instance.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider.value(value: VeloSfDataService.instance),
      ],
      child: const VeloSfApp(),
    ),
  );
}

class VeloSfApp extends StatelessWidget {
  const VeloSfApp({super.key});

  @override
  Widget build(BuildContext context) {
    final locService = LocalizationService.instance;

    return ListenableBuilder(
      listenable: locService,
      builder: (context, _) {
        return MaterialApp(
          title: 'VÉLOSF - Sfax Métropole',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          locale: locService.locale,
          supportedLocales: const [
            Locale('fr', ''),
            Locale('ar', ''),
            Locale('en', ''),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: '/',
          routes: {
            '/': (context) => const HomeScreen(),
            '/login': (context) => const LoginScreen(),
            '/admin': (context) => const AdminDashboardScreen(),
            '/client': (context) => const ClientHomeScreen(),
            '/velos': (context) => const GestionVelosScreen(),
            '/fournisseurs': (context) => const GestionFournisseursScreen(),
            '/stations': (context) => const ConsultationStationsScreen(),
            '/rental': (context) => const RentalScreen(),
            '/return': (context) => const ReturnBikeScreen(),
            '/maintenance': (context) => const MaintenanceScreen(),
            '/routes': (context) => const RoutesAndMissionsScreen(),
            '/subscriptions': (context) => const SubscriptionsAndMovementsScreen(),
          },
        );
      },
    );
  }
}
