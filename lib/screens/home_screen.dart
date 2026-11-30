import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_models.dart';
import '../services/auth_service.dart';
import '../services/data_service.dart';
import 'admin/admin_dashboard_screen.dart';
import 'stations/consultation_stations_screen.dart';
import 'technician/technician_dashboard_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Écouter les DEUX providers pour réagir à tout changement de rôle
    final auth = context.watch<AuthService>();
    // Synchroniser VeloSfDataService en cas de désynchronisation
    final role = auth.activeUserRole;
    final data = context.read<VeloSfDataService>();
    if (data.currentRole != role) {
      // Correction silencieuse : synchroniser immédiatement
      WidgetsBinding.instance.addPostFrameCallback((_) {
        data.switchRole(role);
      });
    }

    switch (role) {
      case UserRole.admin:
        return const AdminDashboardScreen();
      case UserRole.technician:
        return const TechnicianDashboardScreen();
      case UserRole.subscriber:
      case UserRole.occasional:
        return const ConsultationStationsScreen();
    }
  }
}
