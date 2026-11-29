import 'package:flutter/material.dart';
import '../l10n/app_translations.dart';
import '../models/app_models.dart';
import '../services/data_service.dart';
import '../theme/app_theme.dart';
import 'return_bike_screen.dart';
import 'maintenance_screen.dart';
import 'routes_and_missions_screen.dart';
import 'subscriptions_and_movements_screen.dart';
import 'rental_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tr = LocalizationService.instance.tr;
    final isRtl = LocalizationService.instance.isRTL;
    final loc = LocalizationService.instance;
    final data = VeloSfDataService.instance;
    final mergedListenable = Listenable.merge([loc, data]);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: ListenableBuilder(
        listenable: mergedListenable,
        builder: (context, _) {
          final screens = <Widget>[
            _buildMainDashboard(context, tr, data),
            const ReturnBikeScreen(),
            const MaintenanceScreen(),
            const RoutesAndMissionsScreen(),
            const SubscriptionsAndMovementsScreen(),
          ];

          return Scaffold(
            appBar: AppBar(
              title: Row(children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: AppTheme.accentOrange, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.pedal_bike, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                Text(tr('appName'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ]),
              actions: [
                // Language Selector
                PopupMenuButton<String>(
                  icon: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.language, color: Colors.white, size: 20),
                    const SizedBox(width: 4),
                    Text(loc.code.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const Icon(Icons.arrow_drop_down, color: Colors.white),
                  ]),
                  onSelected: (code) => loc.setLocale(code),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'fr', child: Text('🇫🇷 Français (FR)')),
                    PopupMenuItem(value: 'ar', child: Text('🇹🇳 العربية (AR)')),
                    PopupMenuItem(value: 'en', child: Text('🇬🇧 English (EN)')),
                  ],
                ),
                // Role Switcher
                PopupMenuButton<UserRole>(
                  icon: const Icon(Icons.switch_account, color: Colors.white),
                  tooltip: "Changer d'acteur",
                  onSelected: (role) => data.switchRole(role),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: UserRole.admin,
                      child: Row(children: [
                        Icon(Icons.admin_panel_settings, color: data.currentRole == UserRole.admin ? AppTheme.accentOrange : Colors.grey),
                        const SizedBox(width: 8),
                        Text(tr('roleAdmin')),
                      ]),
                    ),
                    PopupMenuItem(
                      value: UserRole.technician,
                      child: Row(children: [
                        Icon(Icons.engineering, color: data.currentRole == UserRole.technician ? AppTheme.accentOrange : Colors.grey),
                        const SizedBox(width: 8),
                        Text(tr('roleTechnician')),
                      ]),
                    ),
                    PopupMenuItem(
                      value: UserRole.subscriber,
                      child: Row(children: [
                        Icon(Icons.person, color: data.currentRole == UserRole.subscriber ? AppTheme.accentOrange : Colors.grey),
                        const SizedBox(width: 8),
                        Text(tr('roleSubscriber')),
                      ]),
                    ),
                    PopupMenuItem(
                      value: UserRole.occasional,
                      child: Row(children: [
                        Icon(Icons.directions_bike, color: data.currentRole == UserRole.occasional ? AppTheme.accentOrange : Colors.grey),
                        const SizedBox(width: 8),
                        Text(tr('roleOccasional')),
                      ]),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
              ],
            ),
            body: screens[_currentIndex],
            bottomNavigationBar: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.dashboard_outlined), selectedIcon: const Icon(Icons.dashboard), label: tr('navDashboard')),
                NavigationDestination(icon: const Icon(Icons.assignment_return_outlined), selectedIcon: const Icon(Icons.assignment_return), label: tr('navReturn')),
                NavigationDestination(icon: const Icon(Icons.build_outlined), selectedIcon: const Icon(Icons.build), label: tr('navRepairs')),
                NavigationDestination(icon: const Icon(Icons.alt_route_outlined), selectedIcon: const Icon(Icons.alt_route), label: tr('navMissions')),
                NavigationDestination(icon: const Icon(Icons.people_outline), selectedIcon: const Icon(Icons.people), label: tr('navSubscriptions')),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMainDashboard(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    final activeRole = data.currentRole;
    final totalBikes = data.bikes.length;
    final availBikes = data.bikes.where((b) => b.status == BikeStatus.disponible).length;
    final brokenBikes = data.bikes.where((b) => b.status == BikeStatus.enPanne).length;
    final repairBikes = data.bikes.where((b) => b.status == BikeStatus.enReparation).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Welcome banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppTheme.primaryBlue, AppTheme.royalBlue], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: AppTheme.primaryBlue.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppTheme.accentOrange, borderRadius: BorderRadius.circular(10)),
                child: Text('Rôle actif: ${activeRole.name.toUpperCase()}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
              const Text('Sfax Métropole • 2026-2027', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
            const SizedBox(height: 12),
            Text(tr('welcome'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(tr('tagline'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
        const SizedBox(height: 20),

        // KPI Stats
        Row(children: [
          Expanded(child: _buildMetricCard(title: 'Total Vélos', value: '$totalBikes', icon: Icons.pedal_bike, color: AppTheme.primaryBlue)),
          const SizedBox(width: 12),
          Expanded(child: _buildMetricCard(title: 'Disponibles', value: '$availBikes', icon: Icons.check_circle_outline, color: AppTheme.successGreen)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _buildMetricCard(title: 'En panne', value: '$brokenBikes', icon: Icons.error_outline, color: AppTheme.accentOrange)),
          const SizedBox(width: 12),
          Expanded(child: _buildMetricCard(title: 'En atelier', value: '$repairBikes', icon: Icons.build_circle_outlined, color: AppTheme.royalBlue)),
        ]),
        const SizedBox(height: 24),

        // Sprint 2 Navigation
        const Text('Modules du Sprint 2 (Locations & Déverrouillage)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue)),
        const SizedBox(height: 14),
        _buildFeatureCard(
          title: 'Location Abonné (Sprint 2 - US 7)',
          subtitle: "US 7 : Authentification par carte d'adhésion, sélection station/vélo et déverrouillage de borne.",
          icon: Icons.vpn_key_outlined,
          color: AppTheme.primaryBlue,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RentalScreen(initialTabIndex: 0))),
        ),
        const SizedBox(height: 12),
        _buildFeatureCard(
          title: 'Pass Usager Occasionnel (Sprint 2 - US 8, 9, 10)',
          subtitle: "US 8, 9, 10 : Formulaire identité (CIN), calcul frais (4 DT/h) + caution (50 DT), attribution carte CDD & déverrouillage.",
          icon: Icons.confirmation_number_outlined,
          color: AppTheme.royalBlue,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RentalScreen(initialTabIndex: 1))),
        ),
        const SizedBox(height: 12),
        _buildFeatureCard(
          title: 'Restitution du vélo à la borne (Sprint 2 - US 11)',
          subtitle: "US 11 : Recommandation de la station libre la plus proche par GPS (Haversine) et clôture de location.",
          icon: Icons.near_me_outlined,
          color: AppTheme.accentOrange,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RentalScreen(initialTabIndex: 2))),
        ),

        const SizedBox(height: 28),
        // Sprint 3 Navigation
        const Text('Modules du Sprint 3 (Régulation & Maintenance)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue)),
        const SizedBox(height: 14),
        _buildFeatureCard(title: 'Bloc A — Fin du cycle de location', subtitle: 'US 12 & 29 : Restitution occasionnelle (remboursement caution 50 DT) & Échange vélo défectueux.', icon: Icons.assignment_return, color: AppTheme.accentOrange, onTap: () => setState(() => _currentIndex = 1)),
        const SizedBox(height: 12),
        _buildFeatureCard(title: 'Bloc B — Maintenance du parc', subtitle: 'US 13 à 17, 28 : Contrôle journalier, réclamations, planification réparations, clôture & mise hors service.', icon: Icons.handyman, color: AppTheme.primaryBlue, onTap: () => setState(() => _currentIndex = 2)),
        const SizedBox(height: 12),
        _buildFeatureCard(title: 'Bloc C — Itinéraires & Missions', subtitle: 'US 19 à 25 : Gestion itinéraires, camions, ordres de mission, taux de remplissage & transfert vélos.', icon: Icons.alt_route, color: AppTheme.royalBlue, onTap: () => setState(() => _currentIndex = 3)),
        const SizedBox(height: 12),
        _buildFeatureCard(title: 'Bloc D — Abonnements & Mouvements', subtitle: "US 18, 26, 27 : Formulaire d'inscription, validation demandes (délivrance carte) & suivi mouvements.", icon: Icons.card_membership, color: AppTheme.secondaryOrange, onTap: () => setState(() => _currentIndex = 4)),

        const SizedBox(height: 28),
        // Modules Sprint 1
        const Text('Modules du Sprint 1 (Gestion de Base)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue)),
        const SizedBox(height: 14),
        _buildFeatureCard(title: 'Gestion des vélos (Sprint 1)', subtitle: "US 2, 3, 5 : Ajouter, modifier, supprimer des vélos et affectation aux stations.", icon: Icons.directions_bike, color: AppTheme.royalBlue, onTap: () => Navigator.pushNamed(context, '/velos')),
        const SizedBox(height: 12),
        _buildFeatureCard(title: 'Gestion des fournisseurs (Sprint 1)', subtitle: "US 4, 5 : Répertoire des fournisseurs de vélos de CycloSfaxcity.", icon: Icons.business, color: AppTheme.accentOrange, onTap: () => Navigator.pushNamed(context, '/fournisseurs')),
        const SizedBox(height: 12),
        _buildFeatureCard(title: 'Consultation des stations (Sprint 1)', subtitle: "US 6 : Liste des stations et vélos disponibles en temps réel.", icon: Icons.location_on, color: AppTheme.primaryBlue, onTap: () => Navigator.pushNamed(context, '/stations')),
        const SizedBox(height: 12),
        _buildFeatureCard(title: "Authentification de l'adhérent (Sprint 1)", subtitle: "US 1 : Connexion par carte d'adhésion et code secret.", icon: Icons.lock, color: AppTheme.secondaryOrange, onTap: () => Navigator.pushNamed(context, '/login')),
      ]),
    );
  }

  Widget _buildMetricCard({required String title, required String value, required IconData icon, required Color color}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Icon(icon, color: color, size: 24),
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          ]),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.w500, fontSize: 13)),
        ]),
      ),
    );
  }

  Widget _buildFeatureCard({required String title, required String subtitle, required IconData icon, required Color color, required VoidCallback onTap}) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
              ]),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: AppTheme.textMuted),
          ]),
        ),
      ),
    );
  }
}
