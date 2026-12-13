import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'l10n/app_translations.dart';
import 'models/app_models.dart';
import 'screens/home_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/landing_page_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/users_management_screen.dart';
import 'screens/technician/technician_dashboard_screen.dart';
import 'screens/client/client_home_screen.dart';
import 'screens/velos/gestion_velos_screen.dart';

import 'screens/fournisseurs/gestion_fournisseurs_screen.dart';
import 'screens/stations/consultation_stations_screen.dart';
import 'screens/rental_screen.dart';
import 'screens/return_bike_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/routes_and_missions_screen.dart';
import 'screens/subscriptions_and_movements_screen.dart';
import 'screens/reparations/planifier_reparation_screen.dart';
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

  // 3. Initialisation de Firebase et chargement des données Firestore
  await FirebaseService.instance.initialize();
  await VeloSfDataService.instance.loadFromFirestore();
  VeloSfDataService.instance.startFirestoreSync();

  // 4. Restauration de la session JWT si valide + synchronisation Firestore
  final authService = AuthService();
  authService.restoreSessionFromJwt();
  await authService.refreshCurrentUserFromFirestore();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        ChangeNotifierProvider.value(value: VeloSfDataService.instance),
        ChangeNotifierProvider.value(value: LocalizationService.instance),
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
            '/': (context) => const AuthGate(),
            '/landing': (context) => const LandingPageScreen(),
            '/home': (context) => const RequireAuthGuard(child: HomeScreen()),
            '/login': (context) => const LoginScreen(),
            '/admin': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.admin],
                  child: AdminDashboardScreen(),
                ),
            '/technician': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.admin, UserRole.technician],
                  child: TechnicianDashboardScreen(),
                ),
            '/users': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.admin],
                  child: UsersManagementScreen(),
                ),
            '/client': (context) => const RequireAuthGuard(child: ClientHomeScreen()),
            '/velos': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.admin, UserRole.technician],
                  child: GestionVelosScreen(),
                ),
            '/fournisseurs': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.admin],
                  child: GestionFournisseursScreen(),
                ),
            '/stations': (context) => const RequireAuthGuard(child: ConsultationStationsScreen()),
            '/rental': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.subscriber, UserRole.occasional, UserRole.admin],
                  child: RentalScreen(),
                ),
            '/return': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.subscriber, UserRole.occasional, UserRole.admin],
                  child: ReturnBikeScreen(),
                ),
            '/maintenance': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.admin, UserRole.technician],
                  child: MaintenanceScreen(),
                ),
            '/routes': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.admin, UserRole.technician],
                  child: RoutesAndMissionsScreen(),
                ),
            '/subscriptions': (context) => const RequireAuthGuard(child: SubscriptionsAndMovementsScreen()),
            '/planifier-reparation': (context) => const RequireRoleGuard(
                  allowedRoles: [UserRole.admin, UserRole.technician],
                  child: PlanifierReparationScreen(),
                ),
          },
        );
      },
    );
  }
}

/// Contrôle d'accès initial : affiche l'onboarding sur mobile lors du premier lancement,
/// puis redirige vers LoginScreen si non authentifié ou HomeScreen si une session JWT est valide.
/// Écoute les DEUX providers : AuthService (session) et VeloSfDataService (rôle).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _onboardingDismissed = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    // Écouter aussi VeloSfDataService pour réagir aux changements de rôle
    context.watch<VeloSfDataService>();

    final isMobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    if (isMobile && !_onboardingDismissed && !PrefsService.instance.hasSeenOnboarding()) {
      return OnboardingScreen(
        onComplete: () => setState(() => _onboardingDismissed = true),
      );
    }

    if (auth.isAuthenticated) {
      return const HomeScreen();
    }
    // Sur le Web et ordinateurs de bureau, la page d'accueil officielle pour les visiteurs est la Landing Page
    if (kIsWeb || !isMobile) {
      return const LandingPageScreen();
    }
    return const LoginScreen();
  }
}

/// Empêche tout accès aux fonctionnalités sans authentification préalable (login ou inscription).
class RequireAuthGuard extends StatelessWidget {
  final Widget child;
  const RequireAuthGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.isAuthenticated) {
      return const LoginScreen();
    }
    return child;
  }
}

/// Restreint l'accès aux routes sensibles selon le rôle (Admin / Technicien).
class RequireRoleGuard extends StatelessWidget {
  final List<UserRole> allowedRoles;
  final Widget child;

  const RequireRoleGuard({
    super.key,
    required this.allowedRoles,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.isAuthenticated) {
      return const LoginScreen();
    }
    if (!allowedRoles.contains(auth.activeUserRole)) {
      return const HomeScreen();
    }
    return child;
  }
}
