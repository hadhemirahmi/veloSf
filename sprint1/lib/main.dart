import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/client/client_home_screen.dart';
import 'screens/velos/gestion_velos_screen.dart';
import 'screens/fournisseurs/gestion_fournisseurs_screen.dart';
import 'screens/stations/consultation_stations_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation de Firebase
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Info Firebase : Non initialisé ou options par défaut (${e.toString()})");
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: const VelosfApp(),
    ),
  );
}

class VelosfApp extends StatelessWidget {
  const VelosfApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VELOSF - Gestion de Vélos en Libre-Service',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: const Color(0xFF1B365D),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B365D),
          primary: const Color(0xFF1B365D),
          secondary: const Color(0xFF2563EB),
        ),
        fontFamily: 'Segoe UI',
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1B365D),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/admin': (context) => const AdminDashboardScreen(),
        '/client': (context) => const ClientHomeScreen(),
        '/velos': (context) => const GestionVelosScreen(),
        '/fournisseurs': (context) => const GestionFournisseursScreen(),
        '/stations': (context) => const ConsultationStationsScreen(),
      },
    );
  }
}
