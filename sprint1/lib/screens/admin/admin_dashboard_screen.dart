import 'package:flutter/material.dart';
import '../../widgets/app_navbar.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const AppNavbar(activeRoute: '/admin'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Espace Responsable — VELOSF',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B365D),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Bienvenue sur le tableau de bord de gestion du service de vélos en libre-service.',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 15),
            ),
            const SizedBox(height: 32),

            // Modules fonctionnels Sprint 1
            const Text(
              'Modules du Sprint 1 :',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 20,
              runSpacing: 20,
              children: [
                _buildModuleCard(
                  context,
                  title: 'Gestion des vélos',
                  description:
                      'Ajouter, modifier, supprimer, affecter à une station et suivre l\'état du parc.',
                  icon: Icons.directions_bike,
                  color: const Color(0xFF2563EB),
                  route: '/velos',
                ),
                _buildModuleCard(
                  context,
                  title: 'Gestion des fournisseurs',
                  description:
                      'Gérer le répertoire des fournisseurs et les lier aux nouveaux vélos.',
                  icon: Icons.business,
                  color: const Color(0xFF0D9488),
                  route: '/fournisseurs',
                ),
                _buildModuleCard(
                  context,
                  title: 'Consultation des stations',
                  description:
                      'Consulter les stations et le nombre de vélos disponibles en temps réel.',
                  icon: Icons.location_on,
                  color: const Color(0xFF7C3AED),
                  route: '/stations',
                ),
              ],
            ),

            const SizedBox(height: 40),
            // Modules des prochains sprints (Sprint 2 & 3)
            const Text(
              'Modules à venir (Sprints 2 et 3) :',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 20,
              runSpacing: 20,
              children: [
                _buildDisabledModuleCard(
                  title: 'Maintenance & Réparations',
                  description: 'Contrôles journaliers, pannes et interventions.',
                  icon: Icons.build,
                ),
                _buildDisabledModuleCard(
                  title: 'Itinéraires & Missions',
                  description: 'Rééquilibrage des stations par camion.',
                  icon: Icons.alt_route,
                ),
                _buildDisabledModuleCard(
                  title: 'Gestion des abonnements',
                  description: 'Validation des demandes d\'adhésion.',
                  icon: Icons.card_membership,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required String route,
  }) {
    return Container(
      width: 320,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            radius: 26,
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, route),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: const Text('Accéder'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisabledModuleCard({
    required String title,
    required String description,
    required IconData icon,
  }) {
    return Container(
      width: 320,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Colors.black12,
            radius: 26,
            child: Icon(icon, color: Colors.grey, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(fontSize: 13, color: Colors.black38),
          ),
          const SizedBox(height: 20),
          const Chip(
            label: Text('Sprint suivant', style: TextStyle(fontSize: 11)),
            backgroundColor: Colors.white,
          ),
        ],
      ),
    );
  }
}
