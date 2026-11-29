import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_translations.dart';
import '../../services/auth_service.dart';
import '../../widgets/velosf_logo.dart';
import '../../widgets/notification_center.dart';
import '../../widgets/android_nav_widgets.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  final TextEditingController _stationSearchController = TextEditingController();
  final GlobalKey _howItWorksKey = GlobalKey();
  final GlobalKey _pricingKey = GlobalKey();
  final GlobalKey _faqKey = GlobalKey();

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _stationSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final isWide = MediaQuery.of(context).size.width >= 900;
    final loc = LocalizationService.instance;

    return Directionality(
      textDirection: loc.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.white,
        bottomNavigationBar: isAndroidPlatform
            ? const AndroidBottomNav(activeRoute: '/client')
            : null,
        body: Column(
          children: [
            if (isAndroidPlatform)
              const AndroidMobileHeader(activeRoute: '/client'),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ==========================================
                    // 1. TOP NAVBAR (Web/Desktop uniquement)
                    // ==========================================
                    if (!isAndroidPlatform)
                      _buildPublicNavbar(context, auth, isWide),

              // ==========================================
              // 2. HERO SECTION
              // ==========================================
              _buildHeroSection(context, isWide),

              // ==========================================
              // 3. STATS BAR (4 Columns)
              // ==========================================
              _buildStatsBar(isWide),

              // ==========================================
              // 4. DEPARTURE SEARCH BAR
              // ==========================================
              _buildDepartureSearchBar(context, isWide),

              // ==========================================
              // 5. HOW IT WORKS (Comment ça marche ?)
              // ==========================================
              KeyedSubtree(key: _howItWorksKey, child: _buildHowItWorksSection(isWide)),

              // ==========================================
              // 6. DARK NAVY IMPACT BANNER
              // ==========================================
              _buildNavyImpactBanner(isWide),

              // ==========================================
              // 7. PRICING SECTION (Formules claires)
              // ==========================================
              KeyedSubtree(key: _pricingKey, child: _buildPricingSection(context, isWide)),

              // ==========================================
              // 8. FAQ ACCORDION (Tout savoir sur VÉLOSF)
              // ==========================================
              KeyedSubtree(key: _faqKey, child: _buildFaqSection(isWide)),

              // ==========================================
              // 9. COMPREHENSIVE FOOTER
              // ==========================================
                    _buildFooter(context, isWide),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- 1. Top Navbar (Responsive) ---
  Widget _buildPublicNavbar(BuildContext context, AuthService auth, bool isWide) {
    final screenW = MediaQuery.of(context).size.width;
    final isMobile = screenW < 600;

    return Container(
      height: 70,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 48 : (isMobile ? 12 : 20)),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.5)),
      ),
      child: Row(
        children: [
          // Brand Logo officiel
          InkWell(
            onTap: () => Navigator.pushNamed(context, '/'),
            child: VeloSfLogo(size: isMobile ? 26 : 34, showSubtitle: !isMobile),
          ),
          const Spacer(),

          if (isWide) ...[
            _navLink("Comment ça marche", () => _scrollTo(_howItWorksKey)),
            const SizedBox(width: 24),
            _navLink("Nos offres", () => _scrollTo(_pricingKey)),
            const SizedBox(width: 24),
            _navLink("Nos stations", () => Navigator.pushNamed(context, '/stations')),
            const SizedBox(width: 24),
            _navLink("Questions fréquentes", () => _scrollTo(_faqKey)),
            const SizedBox(width: 28),
          ],

          // Notifications
          const NotificationBellButton(),
          SizedBox(width: isMobile ? 2 : 6),

          // Connexion / Profil
          if (auth.isAuthenticated)
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 6 : 12),
              ),
              icon: const Icon(Icons.account_circle, color: Color(0xFF0F2A5C), size: 20),
              label: Text(
                isMobile ? "Espace" : (auth.currentUser?.prenom ?? "Mon Espace"),
                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F2A5C), fontSize: 12.5),
              ),
              onPressed: () => Navigator.pushNamed(context, '/stations'),
            )
          else if (!isMobile)
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/login'),
              child: const Text(
                "Se connecter",
                style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F2A5C)),
              ),
            ),
          SizedBox(width: isMobile ? 4 : 12),

          // Bouton Créer mon compte / Louer
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEA6A10),
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
            onPressed: () => Navigator.pushNamed(context, '/rental'),
            child: Text(
              isMobile ? "Louer" : "Créer mon compte",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navLink(String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Color(0xFF475569),
        ),
      ),
    );
  }

  // --- 2. Hero Section ---
  Widget _buildHeroSection(BuildContext context, bool isWide) {
    return Container(
      color: const Color(0xFFFAFCFF),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 48 : 20,
        vertical: isWide ? 48 : 28,
      ),
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 5, child: _buildHeroText(context)),
                const SizedBox(width: 48),
                Expanded(flex: 5, child: _buildHeroCard()),
              ],
            )
          : Column(
              children: [
                _buildHeroText(context),
                const SizedBox(height: 32),
                _buildHeroCard(),
              ],
            ),
    );
  }

  Widget _buildHeroText(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.circle, size: 7, color: Color(0xFFEA6A10)),
              SizedBox(width: 6),
              Text(
                "MOBILITÉ DOUCE & CONNECTÉE À SFAX",
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: Color(0xFF1D4ED8),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Headline
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.0,
              height: 1.15,
              color: Color(0xFF0F172A),
            ),
            children: [
              TextSpan(text: "Pédalez à travers "),
              TextSpan(
                text: "Sfax",
                style: TextStyle(color: Color(0xFF1D4ED8)),
              ),
              TextSpan(text: " en toute\n"),
              TextSpan(
                text: "liberté !",
                style: TextStyle(
                  color: Color(0xFFEA6A10),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Description
        const Text(
          "Le service public de vélos en libre-service de CycloSfaxcity. Une mobilité écologique, rapide et économique connectant la Médina historique, Bab Bhar, les facultés et le technopôle de Sakiet Ezzit.",
          style: TextStyle(
            fontSize: 14.5,
            color: Color(0xFF475569),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),

        // CTA Buttons
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEA6A10),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              icon: const Icon(Icons.pedal_bike, size: 18),
              label: const Text(
                "Louer un vélo maintenant",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              onPressed: () => Navigator.pushNamed(context, '/rental'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F2A5C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              icon: const Icon(Icons.card_membership, size: 18),
              label: const Text(
                "Devenir abonné annuel",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              onPressed: () => Navigator.pushNamed(context, '/subscriptions'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Sub link
        TextButton.icon(
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: const Color(0xFF1D4ED8),
          ),
          icon: const Icon(Icons.play_circle_outline, size: 16),
          label: const Text(
            "Comment ça marche ?",
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
          ),
          onPressed: () => _scrollTo(_howItWorksKey),
        ),
        const SizedBox(height: 16),

        // Feature Checkmarks
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: const [
            _FeatureCheck(text: "Borne sans contact & QR"),
            _FeatureCheck(text: "Déverrouillage en 5s"),
            _FeatureCheck(text: "30 min découverte gratuite"),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Image de fond Sfax Médina / Bab Diwan
          Image.network(
            'https://images.unsplash.com/photo-1544717305-2782549b5136?auto=format&fit=crop&w=1200&q=80',
            height: 380,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 380,
                color: const Color(0xFF1E3A8A),
                alignment: Alignment.center,
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.directions_bike, size: 64, color: Colors.white70),
                    SizedBox(height: 8),
                    Text(
                      "Bab Diwan & Sfax Métropole",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            },
          ),

          // Top floating badge (-42 t CO2)
          Positioned(
            top: 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: Row(
                children: const [
                  Text("🌱", style: TextStyle(fontSize: 14)),
                  SizedBox(width: 6),
                  Text(
                    "-42 t CO₂ épargné à Sfax",
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                ],
              ),
            ),
          ),

          // Bottom card banner inside image
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEA6A10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.pedal_bike, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          "RÉSEAU MÉTROPOLITAIN",
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: Color(0xFFEA6A10),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          "Bab Diwan & Bab Bhar",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      "14 vélos prêts",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 3. Stats Bar ---
  Widget _buildStatsBar(bool isWide) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 48 : 20, vertical: 28),
      child: LayoutBuilder(builder: (context, constraints) {
        final cardWidth = isWide ? (constraints.maxWidth - 48) / 4 : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _buildStatItem(cardWidth, "STATIONS", "8", "Interconnectées 24h/7", Icons.ac_unit_outlined, const Color(0xFF2563EB)),
            _buildStatItem(cardWidth, "FLOTTE ACTIVE", "160+", "Disponibles en temps réel", Icons.pedal_bike, const Color(0xFFEA6A10)),
            _buildStatItem(cardWidth, "USAGE", "12 450+", "Trajets effectués ce mois", Icons.moving, const Color(0xFF10B981)),
            _buildStatItem(cardWidth, "SATISFACTION", "4.8 /5", "Par les usagers citadins", Icons.star_rate, const Color(0xFFF59E0B)),
          ],
        );
      }),
    );
  }

  Widget _buildStatItem(double width, String tag, String value, String desc, IconData icon, Color color) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tag, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
              Icon(icon, size: 18, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(height: 4),
          Text(desc, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  // --- 4. Departure Search Bar (Responsive) ---
  Widget _buildDepartureSearchBar(BuildContext context, bool isWide) {
    final searchField = Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
          ),
          Expanded(
            child: TextField(
              controller: _stationSearchController,
              style: const TextStyle(fontSize: 12.5),
              decoration: const InputDecoration(
                hintText: "Une adresse, une station, un quartier...",
                hintStyle: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                border: InputBorder.none,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F2A5C),
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(7),
                  bottomRight: Radius.circular(7),
                ),
              ),
            ),
            onPressed: () => Navigator.pushNamed(context, '/stations'),
            child: Text(isWide ? "Voir les stations" : "Stations", style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );

    const headerText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Votre prochain départ est tout près.",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        Text(
          "Trouvez une station et ses vélos disponibles.",
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
      ],
    );

    return Container(
      margin: EdgeInsets.symmetric(horizontal: isWide ? 48 : 20, vertical: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: isWide
          ? Row(
              children: [
                const Expanded(flex: 4, child: headerText),
                const SizedBox(width: 16),
                Expanded(flex: 6, child: searchField),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerText,
                const SizedBox(height: 12),
                searchField,
              ],
            ),
    );
  }

  // --- 5. How It Works ---
  Widget _buildHowItWorksSection(bool isWide) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 48 : 20, vertical: 48),
      child: Column(
        children: [
          const Text(
            "SIMPLE • INTUITIF • IMMÉDIAT",
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFFEA6A10)),
          ),
          const SizedBox(height: 8),
          const Text(
            "Comment ça marche ?",
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 6),
          const Text(
            "Trois étapes rapides pour sillonner Sfax sans embouteillages ni recherche de stationnement.",
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),

          LayoutBuilder(builder: (context, constraints) {
            final cardWidth = isWide ? (constraints.maxWidth - 48) / 3 : constraints.maxWidth;

            return Wrap(
              spacing: 24,
              runSpacing: 24,
              children: [
                _buildStepCard(
                  width: cardWidth,
                  stepNumber: "01",
                  title: "Localisez & Déverrouillez",
                  desc: "Approchez votre carte adhérent VÉLOSF de la borne ou scannez le QR code via l'application sur l'une des 8 stations de la ville. Le verrou se libère instantanément.",
                  badgeColor: const Color(0xFF1D4ED8),
                  icon: Icons.qr_code,
                ),
                _buildStepCard(
                  width: cardWidth,
                  stepNumber: "02",
                  title: "Roulez en toute liberté",
                  desc: "Profitez des pistes cyclables aménagées : longez les remparts de la Médina, la Corniche de Chott El Krikna ou gagnez votre cours à la fac sans stress.",
                  badgeColor: const Color(0xFFEA6A10),
                  icon: Icons.pedal_bike,
                ),
                _buildStepCard(
                  width: cardWidth,
                  stepNumber: "03",
                  title: "Déposez & Clôturez",
                  desc: "Insérez le vélo dans n'importe quelle borne libre du réseau. Un signal sonore et visuel vert confirme la restitution sécurisée et le calcul du temps de trajet.",
                  badgeColor: const Color(0xFF0F2A5C),
                  icon: Icons.lock_outline,
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStepCard({
    required double width,
    required String stepNumber,
    required String title,
    required String desc,
    required Color badgeColor,
    required IconData icon,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: badgeColor, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(
                  stepNumber,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              Icon(icon, color: badgeColor, size: 24),
            ],
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 8),
          Text(desc, style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), height: 1.5)),
        ],
      ),
    );
  }

  // --- 6. Dark Navy Impact Banner ---
  Widget _buildNavyImpactBanner(bool isWide) {
    return Container(
      color: const Color(0xFF0F2A5C),
      padding: EdgeInsets.symmetric(horizontal: isWide ? 48 : 20, vertical: 48),
      child: isWide
          ? Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        "MOINS DE CONTRAINTES, PLUS DE VILLE",
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFFEA6A10), letterSpacing: 0.5),
                      ),
                      SizedBox(height: 10),
                      Text(
                        "Les petits trajets font les grands changements.",
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      SizedBox(height: 12),
                      Text(
                        "Pour aller travailler, retrouver des amis ou prendre l'air : choisissez une mobilité légère, à votre mesure.",
                        style: TextStyle(fontSize: 13, color: Colors.white70, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 48),
                Expanded(
                  flex: 5,
                  child: Column(
                    children: const [
                      _ImpactRow(icon: Icons.eco_outlined, title: "Un quotidien plus responsable", desc: "Une alternative douce pour vos trajets urbains."),
                      SizedBox(height: 16),
                      _ImpactRow(icon: Icons.schedule, title: "Du temps pour ce qui compte", desc: "Évitez les embouteillages et le stationnement."),
                      SizedBox(height: 16),
                      _ImpactRow(icon: Icons.verified_user_outlined, title: "Un service qui prend soin de vous", desc: "Vélos révisés et assistance à votre écoute."),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text("MOINS DE CONTRAINTES, PLUS DE VILLE", style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFFEA6A10))),
                SizedBox(height: 8),
                Text("Les petits trajets font les grands changements.", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
                SizedBox(height: 20),
                _ImpactRow(icon: Icons.eco_outlined, title: "Un quotidien plus responsable", desc: "Une alternative douce pour vos trajets urbains."),
                SizedBox(height: 12),
                _ImpactRow(icon: Icons.schedule, title: "Du temps pour ce qui compte", desc: "Évitez les embouteillages et le stationnement."),
                SizedBox(height: 12),
                _ImpactRow(icon: Icons.verified_user_outlined, title: "Un service qui prend soin de vous", desc: "Vélos révisés et assistance à votre écoute."),
              ],
            ),
    );
  }

  // --- 7. Pricing Section ---
  Widget _buildPricingSection(BuildContext context, bool isWide) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 48 : 20, vertical: 48),
      child: Column(
        children: [
          const Text(
            "TARIFICATION CITOYENNE",
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFFEA6A10)),
          ),
          const SizedBox(height: 8),
          const Text(
            "Des formules claires, adaptées à votre rythme",
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          const Text(
            "Que vous soyez touriste de passage ou habitant régulier du Grand Sfax, profitez d'une tarification juste en Dinars Tunisiens (DT).",
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                constraints: const BoxConstraints(maxWidth: 820),
                child: isWide
                    ? Row(
                        children: [
                          Expanded(child: _buildPassCard(context)),
                          const SizedBox(width: 24),
                          Expanded(child: _buildAbonnementCard(context)),
                        ],
                      )
                    : Column(
                        children: [
                          _buildPassCard(context),
                          const SizedBox(height: 20),
                          _buildAbonnementCard(context),
                        ],
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPassCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text("Usage Flexible", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
              Icon(Icons.schedule, size: 18, color: Color(0xFF64748B)),
            ],
          ),
          const SizedBox(height: 8),
          const Text("Pass Courte Durée", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 4),
          const Text("Idéal pour les visiteurs, étudiants occasionnels ou déplacements ponctuels.", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: const [
              Text("5", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
              Text(" DT", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Text(" / 24 Heures", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ],
          ),
          const Text("Option Pass 7 Jours à 15 DT", style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          const Divider(height: 28),
          const _PricingFeature(text: "Nombre de trajets illimités sur la durée choisie"),
          const _PricingFeature(text: "Caution de garantie remboursable : 50 DT"),
          const _PricingFeature(text: "30 premières minutes incluses à chaque prise de vélo"),
          const _PricingFeature(text: "0.800 DT par demi-heure supplémentaire"),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEFF6FF),
                foregroundColor: const Color(0xFF1D4ED8),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pushNamed(context, '/rental'),
              child: const Text("Prendre un Pass Découverte", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAbonnementCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFEA6A10), borderRadius: BorderRadius.circular(4)),
                child: const Text("LE PLUS POPULAIRE", style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
              const Icon(Icons.workspace_premium, size: 20, color: Color(0xFFEA6A10)),
            ],
          ),
          const SizedBox(height: 8),
          const Text("Abonnement \"Cyclo-Sfaxien\"", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          const Text("L'abonnement annuel complet pour vos trajets domicile-travail et université.", style: TextStyle(fontSize: 12, color: Colors.white70)),
          const SizedBox(height: 16),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text("45", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white)),
              Text(" DT", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              Flexible(
                child: Text(" / an (Tarif Jeune & Étudiant : 30 DT)", style: TextStyle(fontSize: 11, color: Colors.white70)),
              ),
            ],
          ),
          const Text("Moins de 4 DT par mois pour circuler partout", style: TextStyle(fontSize: 11, color: Color(0xFFEA6A10))),
          const Divider(height: 28, color: Colors.white24),
          const _PricingFeature(text: "30 premières minutes entièrement gratuites à l'infini", isDark: true),
          const _PricingFeature(text: "Pas de caution bloquée sur votre compte", isDark: true),
          const _PricingFeature(text: "Carte sans contact RFID offerte livrée à domicile", isDark: true),
          const _PricingFeature(text: "Accès prioritaire aux vélos à assistance électrique", isDark: true),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEA6A10),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pushNamed(context, '/subscriptions'),
              child: const Text("Souscrire l'Abonnement Annuel", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  // --- 8. FAQ Accordion ---
  Widget _buildFaqSection(bool isWide) {
    final questions = [
      "Comment débloquer un vélo si je n'ai pas de smartphone ?",
      "Que faire si la station d'arrivée est complètement pleine ?",
      "Comment fonctionne la caution de 50 DT pour les pass occasionnels ?",
      "Comment signaler un problème mécanique ou un pneu crevé ?",
    ];

    final answers = [
      "Vous pouvez utiliser votre Carte d'Adhésion sans contact RFID directement sur le totem d'attache de la station, ou saisir votre code secret à 4 chiffres sur l'écran tactile de la borne.",
      "L'application vous accorde automatiquement 15 minutes gratuites pour vous rendre à la borne libre la plus proche, recommandée instantanément par notre système géodésique.",
      "La caution de 50 DT est une empreinte bancaire non débitée (ou bloquée). Dès la restitution du vélo et de la carte dans une borne d'attache, elle est immédiatement débloquée.",
      "Enclenchez le vélo dans une borne et appuyez sur le bouton rouge 'Signalement' de la borne ou déclarez la panne en 2 clics sur l'application. Vous pouvez alors prendre un autre vélo immédiatement.",
    ];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 48 : 20, vertical: 48),
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          const Text("QUESTIONS FRÉQUENTES", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFFEA6A10))),
          const SizedBox(height: 8),
          const Text("Tout savoir sur VÉLOSF", style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
          const SizedBox(height: 32),

          Container(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              children: List.generate(questions.length, (i) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: ExpansionTile(
                    title: Text(questions[i], style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Text(answers[i], style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), height: 1.5)),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // --- 9. Comprehensive Footer ---
  Widget _buildFooter(BuildContext context, bool isWide) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 48 : 20, vertical: 40),
      child: Column(
        children: [
          isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _buildFooterBrand()),
                    const SizedBox(width: 32),
                    Expanded(flex: 2, child: _buildFooterStations()),
                    const SizedBox(width: 32),
                    Expanded(flex: 3, child: _buildFooterAssistance()),
                    const SizedBox(width: 32),
                    Expanded(flex: 2, child: _buildFooterApp()),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFooterBrand(),
                    const SizedBox(height: 24),
                    _buildFooterStations(),
                    const SizedBox(height: 24),
                    _buildFooterAssistance(),
                    const SizedBox(height: 24),
                    _buildFooterApp(),
                  ],
                ),
          const Divider(height: 48, color: Color(0xFFE2E8F0)),
          const Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 8,
            children: [
              Text("© 2026 CycloSfaxcity • Régie Métropolitaine des Transports de Sfax. Tous droits réservés.", style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              Text("Mentions légales • Confidentialité RGPD / INPDP • Accessibilité", style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooterBrand() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const VeloSfLogo(size: 30),
        const SizedBox(height: 8),
        const Text(
          "Réseau public de vélos en libre-service de la métropole de Sfax. Mobilité douce, durable et connectée pour les étudiants, professionnels et résidents sfaxiens.",
          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B), height: 1.5),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(6)),
          child: const Text("🌿 Données de consommation carbone – Sfax", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
        ),
      ],
    );
  }

  Widget _buildFooterStations() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text("Pôles & Stations Sfax", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        SizedBox(height: 10),
        Text("Station Bab Bhar (Centre-Ville)", style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
        SizedBox(height: 4),
        Text("Station Moulinville", style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
        SizedBox(height: 4),
        Text("Pôle Sfax El Jadida", style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
        SizedBox(height: 4),
        Text("Axe Route de Téniour (Campus)", style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
        SizedBox(height: 4),
        Text("Hub Technopôle de Sfax & ENIS", style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
        SizedBox(height: 4),
        Text("Gare SNCFT Sfax", style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
      ],
    );
  }

  Widget _buildFooterAssistance() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Assistance & Dépannage", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 10),
        Row(
          children: const [
            Icon(Icons.headset_mic_outlined, size: 16, color: Color(0xFFEA6A10)),
            SizedBox(width: 6),
            Text("Urgence & Borne 24h/7", style: TextStyle(fontSize: 11.5, color: Color(0xFFEA6A10), fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        const Text("80 10 70 70", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
        const Text("Numéro vert gratuit depuis toute la Tunisie", style: TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))),
        const SizedBox(height: 10),
        const Text("Support usagers : support@velosf.tn", style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        const Text("Centre d'intervention technique : Moulinville, Sfax", style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
      ],
    );
  }

  Widget _buildFooterApp() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Application Mobile", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        const Text("Déverrouillez en 5 secondes par scan QR aux 45 bornes sfaxiennes.", style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(6)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.play_arrow, color: Colors.white, size: 16),
              SizedBox(width: 6),
              Text("Disponible sur Google Play", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(6)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.apple, color: Colors.white, size: 16),
              SizedBox(width: 6),
              Text("Télécharger sur App Store", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }
}

// Helpers
class _FeatureCheck extends StatelessWidget {
  final String text;
  const _FeatureCheck({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle, size: 14, color: Color(0xFF10B981)),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _ImpactRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;

  const _ImpactRow({required this.icon, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFFEA6A10)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 2),
              Text(desc, style: const TextStyle(fontSize: 11.5, color: Colors.white70)),
            ],
          ),
        ),
      ],
    );
  }
}

class _PricingFeature extends StatelessWidget {
  final String text;
  final bool isDark;

  const _PricingFeature({required this.text, this.isDark = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check, size: 14, color: isDark ? const Color(0xFFEA6A10) : const Color(0xFF1D4ED8)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                color: isDark ? Colors.white70 : const Color(0xFF475569),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
