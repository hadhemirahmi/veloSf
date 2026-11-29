import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_models.dart';
import '../services/data_service.dart';
import 'client/client_home_screen.dart';
import 'stations/consultation_stations_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<VeloSfDataService>();

    // Si le rôle actif est Abonné ou Occasionnel -> Afficher le Portail Citoyen (Image 2)
    if (data.currentRole == UserRole.subscriber ||
        data.currentRole == UserRole.occasional) {
      return const ClientHomeScreen();
    }

    // Si le rôle actif est Administrateur ou Technicien -> Afficher le Dashboard Opérationnel (Image 1)
    return const ConsultationStationsScreen();
  }
}
