import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_translations.dart';
import '../../models/app_models.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';

class ClientHomeScreen extends StatelessWidget {
  const ClientHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final data = context.watch<VeloSfDataService>();
    final tr = context.watch<LocalizationService>().tr;

    final user = auth.currentUser;
    final isOccasional = auth.activeUserRole == UserRole.occasional;
    final fullName = user != null
        ? '${user.prenom} ${user.nom}'.trim()
        : 'Usager VÉLOSF';
    final cardNum = user?.numeroCarte ?? '—';

    final totalStations = data.stations.length;
    final availableBikes = data.stations.fold<int>(0, (sum, s) => sum + s.currentBikes);
    final availableSlots = data.stations.fold<int>(0, (sum, s) => sum + s.availableSlots);

    return AppShell(
      activeRoute: '/client',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bannière d'accueil Utilisateur (Abonné / Occasionnel)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.primaryBlue, Color(0xFF1D4ED8)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Bonjour, $fullName',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOccasional
                              ? const Color(0xFF10B981)
                              : AppTheme.accentOrange,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isOccasional ? tr('roleOccasional') : tr('roleSubscriber'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Carte : $cardNum • CycloSfaxcity',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentOrange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pushReplacementNamed(context, '/rental'),
                        icon: const Icon(Icons.pedal_bike, size: 18),
                        label: Text(isOccasional ? 'Carte courte durée / Louer' : tr('rentReturn')),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        onPressed: () => Navigator.pushReplacementNamed(context, '/stations'),
                        icon: const Icon(Icons.location_on_outlined, size: 18),
                        label: Text(tr('consultStations')),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Indicateurs réseau en temps réel
            LayoutBuilder(
              builder: (context, constraints) {
                final cardW = constraints.maxWidth >= 600
                    ? (constraints.maxWidth - 24) / 3
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _UserKpiCard(
                      width: cardW,
                      label: 'Stations en ligne',
                      value: '$totalStations',
                      icon: Icons.storefront_outlined,
                      color: AppTheme.primaryBlue,
                    ),
                    _UserKpiCard(
                      width: cardW,
                      label: 'Vélos disponibles',
                      value: '$availableBikes',
                      icon: Icons.directions_bike,
                      color: AppTheme.successGreen,
                    ),
                    _UserKpiCard(
                      width: cardW,
                      label: 'Bornes libres (dépôt)',
                      value: '$availableSlots',
                      icon: Icons.local_parking_outlined,
                      color: AppTheme.accentOrange,
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),
            Text(
              'Services Utilisateur',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(height: 12),

            // Cas d'utilisation du diagramme (UseCaseDiagram1)
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 700;
                final cardW = isWide
                    ? (constraints.maxWidth - 16) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 16,
                  runSpacing: 14,
                  children: [
                    _UserServiceCard(
                      width: cardW,
                      badge: isOccasional ? 'OCCASIONNEL' : 'ABONNÉ',
                      title: 'Louer un vélo',
                      description: isOccasional
                          ? 'Demander une carte courte durée (caution 50 DT) et louer un vélo en station.'
                          : 'Déverrouiller un vélo disponible avec votre carte d\'adhésion et code secret.',
                      icon: Icons.pedal_bike,
                      color: AppTheme.primaryBlue,
                      onTap: () => Navigator.pushReplacementNamed(context, '/rental'),
                    ),
                    _UserServiceCard(
                      width: cardW,
                      badge: 'DÉPÔT & RESTITUTION',
                      title: 'Déposer / Restituer un vélo',
                      description: 'Restituer un vélo en station, signaler un vélo défectueux ou récupérer la caution.',
                      icon: Icons.assignment_return_outlined,
                      color: AppTheme.accentOrange,
                      onTap: () => Navigator.pushReplacementNamed(context, '/return'),
                    ),
                    _UserServiceCard(
                      width: cardW,
                      badge: 'TEMPS RÉEL',
                      title: 'Consulter stations & vélos disponibles',
                      description: 'Voir le nombre de vélos et de bornes libres dans chaque station de Sfax.',
                      icon: Icons.location_on_outlined,
                      color: AppTheme.royalBlue,
                      onTap: () => Navigator.pushReplacementNamed(context, '/stations'),
                    ),
                    _UserServiceCard(
                      width: cardW,
                      badge: 'ADHÉSION',
                      title: 'Demande d\'abonnement',
                      description: 'Souscrire à un abonnement mensuel ou annuel et suivre vos trajets.',
                      icon: Icons.card_membership_outlined,
                      color: AppTheme.successGreen,
                      onTap: () => Navigator.pushReplacementNamed(context, '/subscriptions'),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            // Formules tarifaires
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tarifs VÉLOSF Sfax',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _PriceChip(label: 'Pass Courte Durée', price: '4 DT + 50 DT caution'),
                      _PriceChip(label: 'Abonnement Mensuel', price: '35 DT / mois'),
                      _PriceChip(label: 'Abonnement Annuel', price: '320 DT / an'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserKpiCard extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _UserKpiCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserServiceCard extends StatelessWidget {
  final double width;
  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _UserServiceCard({
    required this.width,
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badge,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: color,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceChip extends StatelessWidget {
  final String label;
  final String price;

  const _PriceChip({required this.label, required this.price});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted)),
          Text(
            price,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }
}
