import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_translations.dart';
import '../../models/app_models.dart';
import '../../services/data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<VeloSfDataService>();
    final tr = context.watch<LocalizationService>().tr;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final totalStations = data.stations.length;
    final totalBikes = data.bikes.length;
    final availableBikes = data.bikes.where((b) => b.status == BikeStatus.disponible).length;
    final activeRentals = data.locations.where((l) => l.isEnCours).length;
    final brokenBikes = data.bikes.where((b) => b.status == BikeStatus.enPanne).length;
    final openComplaints = data.complaints.where((c) => c.status == ComplaintStatus.ouverte).length;
    final pendingSubs = data.subscriptions.where((s) => s.status == SubscriptionStatus.enAttente).length;

    return AppShell(
      activeRoute: '/admin',
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 14.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // En-tête de pilotage
            Text(
              tr('adminTitle'),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr('adminSubtitle'),
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // 4 KPI Cards conformes au design système
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final double cardWidth = w >= 950
                    ? (w - 36) / 4
                    : (w >= 500 ? (w - 12) / 2 : w);

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _AdminKpiCard(
                      width: cardWidth,
                      title: tr('connectedStations'),
                      value: '$totalStations',
                      subtitle: 'Métropole de Sfax',
                      icon: Icons.storefront_outlined,
                      accentColor: AppTheme.royalBlue,
                      bgTint: AppTheme.blueTint,
                      borderColor: const Color(0xFFBFDBFE),
                    ),
                    _AdminKpiCard(
                      width: cardWidth,
                      title: tr('activeFleet'),
                      value: '$availableBikes / $totalBikes',
                      subtitle: '$activeRentals locations en cours',
                      icon: Icons.pedal_bike,
                      accentColor: AppTheme.accentOrange,
                      bgTint: AppTheme.orangeTint,
                      borderColor: const Color(0xFFFED7AA),
                    ),
                    _AdminKpiCard(
                      width: cardWidth,
                      title: tr('maintenancePannes'),
                      value: '$brokenBikes',
                      subtitle: '$openComplaints réclamations ouvertes',
                      icon: Icons.handyman_outlined,
                      accentColor: AppTheme.errorRed,
                      bgTint: AppTheme.redTint,
                      borderColor: const Color(0xFFFECACA),
                    ),
                    _AdminKpiCard(
                      width: cardWidth,
                      title: tr('pendingSubs'),
                      value: '$pendingSubs',
                      subtitle: '${data.subscriptions.length} demandes totales',
                      icon: Icons.card_membership_outlined,
                      accentColor: AppTheme.successGreen,
                      bgTint: const Color(0xFFECFDF5),
                      borderColor: const Color(0xFFA7F3D0),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            if (pendingSubs > 0) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.orangeTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.accentOrange.withValues(alpha: 0.45)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.how_to_reg_outlined, color: AppTheme.accentOrange),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            '$pendingSubs demande(s) d\'abonnement (courte ou longue durée) en attente de validation.',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentOrange,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pushNamed(context, '/subscriptions'),
                      child: const Text('Valider maintenant'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Modules Opérationnels
            Text(
              tr('manageModules'),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 14),

            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final double cardWidth = w >= 1000
                    ? (w - 32) / 3
                    : (w >= 620 ? (w - 16) / 2 : w);

                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'STATIONS',
                      title: 'Gérer les Stations',
                      description:
                          'Ajouter, modifier ou supprimer les stations, taux de remplissage et cartographie Sfax.',
                      icon: Icons.location_on_outlined,
                      color: AppTheme.royalBlue,
                      route: '/stations',
                    ),
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'INSCRIPTIONS',
                      title: "Gérer Demandes d'Inscription",
                      description:
                          'Valider ou refuser les demandes d’adhésion, générer les cartes et consulter les trajets.',
                      icon: Icons.how_to_reg_outlined,
                      color: AppTheme.successGreen,
                      route: '/subscriptions',
                    ),
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'FLOTTE',
                      title: 'Gestion du Parc de Vélos',
                      description:
                          'Ajouter, modifier, supprimer, affecter aux stations et déclarer hors service.',
                      icon: Icons.directions_bike,
                      color: AppTheme.primaryBlue,
                      route: '/velos',
                    ),
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'PARTENAIRES',
                      title: 'Gestion des Fournisseurs',
                      description:
                          'Répertoire complet des fournisseurs et liaison aux nouveaux vélos du parc.',
                      icon: Icons.business_outlined,
                      color: AppTheme.accentOrange,
                      route: '/fournisseurs',
                    ),
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'LOCATIONS',
                      title: 'Locations & Dépôt',
                      description:
                          'Location abonné, pass occasionnel et dépôt en station.',
                      icon: Icons.vpn_key_outlined,
                      color: AppTheme.royalBlue,
                      route: '/rental',
                    ),
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'RESTITUTION',
                      title: 'Restitution & Vélo Défectueux',
                      description:
                          'Remboursement caution et échange immédiat de vélo défectueux.',
                      icon: Icons.assignment_return_outlined,
                      color: AppTheme.accentOrange,
                      route: '/return',
                    ),
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'ATELIER',
                      title: 'Maintenance & Réparations',
                      description:
                          'Contrôle journalier, réclamations techniques, planification et clôture en atelier.',
                      icon: Icons.handyman_outlined,
                      color: AppTheme.errorRed,
                      route: '/maintenance',
                    ),
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'LOGISTIQUE',
                      title: 'Itinéraires & Missions',
                      description:
                          'Gestion des itinéraires, camions régulateurs et ordres de mission de transfert.',
                      icon: Icons.alt_route_outlined,
                      color: AppTheme.primaryBlue,
                      route: '/routes',
                    ),
                    _AdminModuleCard(
                      width: cardWidth,
                      badge: 'FIREBASE',
                      title: 'Utilisateurs & Rôles',
                      description:
                          'Comptes Firebase et attribution des rôles par le Responsable unique.',
                      icon: Icons.manage_accounts_outlined,
                      color: AppTheme.royalBlue,
                      route: '/users',
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminKpiCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color bgTint;
  final Color borderColor;

  const _AdminKpiCard({
    required this.width,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.bgTint,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                    color: AppTheme.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              CircleAvatar(
                radius: 14,
                backgroundColor: accentColor.withValues(alpha: 0.15),
                child: Icon(icon, size: 15, color: accentColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminModuleCard extends StatelessWidget {
  final double width;
  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String route;

  const _AdminModuleCard({
    required this.width,
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted, height: 1.4),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, route),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: const Text('Accéder au module', style: TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}
