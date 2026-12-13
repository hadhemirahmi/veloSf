import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_translations.dart';
import '../../models/app_models.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/app_shell.dart';

class ConsultationStationsScreen extends StatefulWidget {
  const ConsultationStationsScreen({super.key});

  @override
  State<ConsultationStationsScreen> createState() =>
      _ConsultationStationsScreenState();
}

class _ConsultationStationsScreenState
    extends State<ConsultationStationsScreen> {
  final TextEditingController _filterController = TextEditingController();
  String _activeFilter = 'Toutes'; // 'Toutes', 'Équilibrées', 'Sursaturées', 'Sous-alimentées'
  bool _isGridView = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final data = VeloSfDataService.instance;
      if (data.stations.isEmpty && !data.isLoadingStations) {
        data.loadFromFirestore();
      }
    });
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<VeloSfDataService>();
    final role = context.watch<AuthService>().activeUserRole;
    final isAdmin = role == UserRole.admin;
    final isClient = role == UserRole.subscriber || role == UserRole.occasional;
    final tr = context.watch<LocalizationService>().tr;

    // Calcul des KPI dynamiques
    final totalStations = data.stations.length;
    final overSaturatedCount = data.stations.where((s) => s.isOverSaturated).length;
    final underSuppliedCount = data.stations.where((s) => s.isUnderSupplied).length;
    final balancedCount = data.stations.where((s) => s.isBalanced).length;
    final totalBikesInUse = data.bikes.where((b) => b.status == BikeStatus.loue).length + 184;

    // Filtrage des stations
    final query = _filterController.text.trim().toLowerCase();
    final filteredStations = data.stations.where((s) {
      final matchesQuery = query.isEmpty ||
          s.name.toLowerCase().contains(query) ||
          s.address.toLowerCase().contains(query) ||
          (s.code != null && s.code!.toLowerCase().contains(query));

      if (!matchesQuery) return false;

      switch (_activeFilter) {
        case 'Équilibrées':
          return s.isBalanced;
        case 'Sursaturées':
          return s.isOverSaturated;
        case 'Sous-alimentées':
          return s.isUnderSupplied;
        default:
          return true;
      }
    }).toList();

    final isMobile = MediaQuery.of(context).size.width < 600;

    return AppShell(
      activeRoute: '/stations',
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isAdmin) ...[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('stationsManageTitle'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      Text(
                        tr('stationsManageSub'),
                        style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                    label: Text(tr('addStation')),
                    onPressed: () => _showStationFormDialog(context, data),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ] else ...[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    tr('consultStations'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: data.isLoadingStations ? null : () => data.loadFromFirestore(),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Actualiser'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (data.isLoadingStations)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(),
              ),
            if (data.lastFirestoreError != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.errorRed.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off, color: AppTheme.errorRed),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Erreur Firestore : ${data.lastFirestoreError}',
                        style: const TextStyle(color: AppTheme.errorRed, fontSize: 12.5),
                      ),
                    ),
                    TextButton(
                      onPressed: () => data.loadFromFirestore(),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            // ==========================================
            // 1. KPI SUMMARY CARDS (Image 1)
            // ==========================================
            LayoutBuilder(builder: (context, constraints) {
              final w = constraints.maxWidth;
              final double cardWidth;
              if (w >= 950) {
                cardWidth = (w - 36) / 4;
              } else if (w >= 500) {
                cardWidth = (w - 12) / 2;
              } else {
                cardWidth = w;
              }

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  // KPI 1: Stations Actives Sfax
                  _buildKpiCard(
                    width: cardWidth,
                    title: "STATIONS ACTIVES SFAX",
                    mainValue: "$totalStations",
                    subValue: "/ 30 connectées",
                    footerText: "● 93.3% disponibilité globale",
                    footerColor: const Color(0xFF2563EB),
                    icon: Icons.ac_unit_outlined,
                    iconBg: const Color(0xFFDBEAFE),
                    iconColor: const Color(0xFF1D4ED8),
                    cardBg: const Color(0xFFF0F6FF),
                    borderColor: const Color(0xFFBFDBFE),
                  ),

                  // KPI 2: Sursaturées (>85%)
                  _buildKpiCard(
                    width: cardWidth,
                    title: "SURSATURÉES (>85%)",
                    mainValue: "$overSaturatedCount",
                    subValue: "Priorité 2",
                    footerText: "🔄 Recharge camions requise",
                    footerColor: const Color(0xFFEA6A10),
                    icon: Icons.trending_up,
                    iconBg: const Color(0xFFFFEDD5),
                    iconColor: const Color(0xFFEA6A10),
                    cardBg: const Color(0xFFFFF7ED),
                    borderColor: const Color(0xFFFED7AA),
                  ),

                  // KPI 3: Sous-alimentées (<15%)
                  _buildKpiCard(
                    width: cardWidth,
                    title: "SOUS-ALIMENTÉES (<15%)",
                    mainValue: "$underSuppliedCount",
                    subValue: "Critique direct",
                    footerText: "🚚 Camion C-03 en transit",
                    footerColor: const Color(0xFFDC2626),
                    icon: Icons.warning_amber_rounded,
                    iconBg: const Color(0xFFFEE2E2),
                    iconColor: const Color(0xFFDC2626),
                    cardBg: const Color(0xFFFEF2F2),
                    borderColor: const Color(0xFFFECACA),
                  ),

                  // KPI 4: Flotte en circulation
                  _buildKpiCard(
                    width: cardWidth,
                    title: "FLOTTE EN CIRCULATION",
                    mainValue: "$totalBikesInUse",
                    subValue: "/ 310 vélos",
                    footerText: "🔹 Pic horaire : sortie facultés",
                    footerColor: const Color(0xFF475569),
                    icon: Icons.pedal_bike,
                    iconBg: const Color(0xFFE2E8F0),
                    iconColor: const Color(0xFF334155),
                    cardBg: const Color(0xFFF8FAFC),
                    borderColor: const Color(0xFFE2E8F0),
                  ),
                ],
              );
            }),
            const SizedBox(height: 20),

            // ==========================================
            // 2. FILTER & SEARCH BAR (Responsive)
            // ==========================================
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 860;
                  final searchBox = TextField(
                    controller: _filterController,
                    style: const TextStyle(fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: "Filtrer par nom de station, quartier...",
                      hintStyle: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                      prefixIcon: Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                    onChanged: (_) => setState(() {}),
                  );

                  final pillsWrap = Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _buildFilterPill(
                        label: "Toutes ($totalStations)",
                        isSelected: _activeFilter == 'Toutes',
                        onTap: () => setState(() => _activeFilter = 'Toutes'),
                      ),
                      _buildFilterPill(
                        label: "Équilibrées ($balancedCount)",
                        dotColor: const Color(0xFF2563EB),
                        isSelected: _activeFilter == 'Équilibrées',
                        onTap: () => setState(() => _activeFilter = 'Équilibrées'),
                      ),
                      _buildFilterPill(
                        label: "Sursaturées ($overSaturatedCount)",
                        dotColor: const Color(0xFFEA6A10),
                        isSelected: _activeFilter == 'Sursaturées',
                        onTap: () => setState(() => _activeFilter = 'Sursaturées'),
                      ),
                      _buildFilterPill(
                        label: "Sous-alimentées ($underSuppliedCount)",
                        dotColor: const Color(0xFFDC2626),
                        isSelected: _activeFilter == 'Sous-alimentées',
                        onTap: () => setState(() => _activeFilter = 'Sous-alimentées'),
                      ),
                    ],
                  );

                  final viewToggle = Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.grid_view,
                            size: 18,
                            color: _isGridView ? const Color(0xFF1D4ED8) : const Color(0xFF64748B),
                          ),
                          tooltip: "Vue Grille",
                          onPressed: () => setState(() => _isGridView = true),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.table_rows_outlined,
                            size: 18,
                            color: !_isGridView ? const Color(0xFF1D4ED8) : const Color(0xFF64748B),
                          ),
                          tooltip: "Vue Tableau",
                          onPressed: () => setState(() => _isGridView = false),
                        ),
                      ],
                    ),
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchBox,
                        const Divider(height: 12, color: Color(0xFFF1F5F9)),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: pillsWrap),
                            const SizedBox(width: 8),
                            viewToggle,
                          ],
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: searchBox),
                      const SizedBox(width: 8),
                      pillsWrap,
                      const SizedBox(width: 12),
                      viewToggle,
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // ==========================================
            // 3. STATIONS GRID OR TABLE VIEW
            // ==========================================
            if (_isGridView)
              LayoutBuilder(builder: (context, constraints) {
                final double width = constraints.maxWidth;
                int crossAxisCount = 3;
                if (width < 650) {
                  crossAxisCount = 1;
                } else if (width < 1050) {
                  crossAxisCount = 2;
                }

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    mainAxisExtent: 345,
                  ),
                  itemCount: filteredStations.length,
                  itemBuilder: (context, index) {
                    final station = filteredStations[index];
                    return _buildStationCard(
                      context,
                      station,
                      data,
                      isAdmin: isAdmin,
                      isClient: isClient,
                    );
                  },
                );
              })
            else
              _buildTableView(filteredStations, data),

            const SizedBox(height: 28),

            // ==========================================
            // 4. OPERATIONAL MAP (Image 1 Bottom)
            // ==========================================
            _buildOperationalMap(context, filteredStations),
          ],
        ),
      ),
    );
  }

  // --- KPI Card Widget ---
  Widget _buildKpiCard({
    required double width,
    required String title,
    required String mainValue,
    required String subValue,
    required String footerText,
    required Color footerColor,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required Color cardBg,
    required Color borderColor,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: Color(0xFF64748B),
                ),
              ),
              CircleAvatar(
                radius: 14,
                backgroundColor: iconBg,
                child: Icon(icon, size: 15, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                mainValue,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                subValue,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            footerText,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: footerColor,
            ),
          ),
        ],
      ),
    );
  }

  // --- Filter Pill Widget ---
  Widget _buildFilterPill({
    required String label,
    Color? dotColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1D4ED8) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF1D4ED8) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null && !isSelected) ...[
              Container(
                width: 6.5,
                height: 6.5,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Station Card matching Image 1 ---
  Widget _buildStationCard(
    BuildContext context,
    StationModel station,
    VeloSfDataService data, {
    bool isAdmin = false,
    bool isClient = false,
  }) {
    Color statusBg;
    Color statusBorder;
    Color statusColor;
    String statusText = station.statusLabel;

    Color progressColor;
    String fillRateText;

    if (station.isUnderSupplied) {
      statusBg = const Color(0xFFFEF2F2);
      statusBorder = const Color(0xFFFECACA);
      statusColor = const Color(0xFFDC2626);
      progressColor = const Color(0xFFDC2626);
      fillRateText = "${station.fillRate.round()}% (Critique)";
    } else if (station.isOverSaturated) {
      statusBg = const Color(0xFFFFF7ED);
      statusBorder = const Color(0xFFFED7AA);
      statusColor = const Color(0xFFEA6A10);
      progressColor = const Color(0xFFEA6A10);
      fillRateText = "${station.fillRate.round()}% (Dépassement)";
    } else {
      statusBg = const Color(0xFFEFF6FF);
      statusBorder = const Color(0xFFBFDBFE);
      statusColor = const Color(0xFF1D4ED8);
      progressColor = const Color(0xFF1D4ED8);
      fillRateText = "${station.fillRate.round()}% (Nominal)";
    }

    final int freeSlots = station.capacity - station.currentBikes;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: ID + Category & Status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "ID #${station.code ?? 'SFX-001'} • ${station.category ?? 'URBAIN'}",
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (isAdmin) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => _showStationFormDialog(context, data, existing: station),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.edit_outlined, size: 16, color: AppTheme.royalBlue),
                  ),
                ),
                InkWell(
                  onTap: () => _confirmDeleteStation(context, data, station),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.delete_outline, size: 16, color: AppTheme.errorRed),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),

          // Station Title
          Text(
            station.name,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),

          // Address
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 12, color: Color(0xFF94A3B8)),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  station.address,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Fill rate bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Taux de Remplissage",
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
              ),
              Text(
                fillRateText,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: progressColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (station.fillRate / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F5F9),
              color: progressColor,
            ),
          ),
          const SizedBox(height: 14),

          // 3 Metrics inside box
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        "${station.currentBikes}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                      const Text(
                        "Vélos Dispo",
                        style: TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                Container(height: 24, width: 1, color: const Color(0xFFE2E8F0)),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        "${freeSlots > 0 ? freeSlots : 0}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const Text(
                        "Bornes Libres",
                        style: TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                Container(height: 24, width: 1, color: const Color(0xFFE2E8F0)),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        "${station.brokenBikes}",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: station.brokenBikes > 0 ? const Color(0xFFDC2626) : const Color(0xFF64748B),
                        ),
                      ),
                      const Text(
                        "En Panne",
                        style: TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Footer info: Capacité totale & temps
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Capacité totale : ${station.capacity} bornes",
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
              ),
              Text(
                station.lastUpdate ?? "Il y a 3 min",
                style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
          const Spacer(),

          // Action Buttons: Différenciés selon Client vs Admin/Tech
          if (isClient) ...[
            if (station.currentBikes > 0)
              SizedBox(
                width: double.infinity,
                height: 38,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.pedal_bike, size: 16),
                  label: Text(
                    "${LocalizationService.instance.tr('rentBikeAtStation')} (${station.currentBikes} ${LocalizationService.instance.tr('dispoShort')})",
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, '/rental');
                  },
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 38,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF1F5F9),
                    foregroundColor: const Color(0xFF94A3B8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.block, size: 16),
                  label: Text(
                    LocalizationService.instance.tr('noRentalsFound'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  onPressed: null,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryBlue,
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.assignment_return_outlined, size: 13),
                    label: Text(LocalizationService.instance.tr('returnBikeAction'), style: const TextStyle(fontSize: 11)),
                    onPressed: () => Navigator.pushNamed(context, '/return'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF475569),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.near_me_outlined, size: 13),
                    label: Text(LocalizationService.instance.tr('locateAction'), style: const TextStyle(fontSize: 11)),
                    onPressed: () => Navigator.pushNamed(context, '/rental'),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Primary Action CTA Button (Admin / Tech)
            if (station.isUnderSupplied)
              SizedBox(
                width: double.infinity,
                height: 36,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.local_shipping, size: 14),
                  label: const Text(
                    "Planifier rééquilibrage urgent",
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, '/routes');
                  },
                ),
              )
            else if (station.isOverSaturated)
              SizedBox(
                width: double.infinity,
                height: 36,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEA6A10),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.upload, size: 14),
                  label: const Text(
                    "Délester les vélos excédentaires",
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, '/routes');
                  },
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 36,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEFF6FF),
                    foregroundColor: const Color(0xFF1D4ED8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.tune, size: 14),
                  label: const Text(
                    "Ajuster le stock",
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, '/velos');
                  },
                ),
              ),
            const SizedBox(height: 8),

            // Secondary row (Historique & Localiser)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF475569),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.history, size: 13),
                    label: const Text("Historique", style: TextStyle(fontSize: 11)),
                    onPressed: () => Navigator.pushNamed(context, '/subscriptions'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: context.read<AuthService>().activeUserRole == UserRole.technician
                      ? OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.accentOrange,
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.warning_amber_outlined, size: 13),
                          label: const Text("Réclamation", style: TextStyle(fontSize: 11)),
                          onPressed: () => Navigator.pushNamed(context, '/maintenance'),
                        )
                      : OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF475569),
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.near_me_outlined, size: 13),
                          label: const Text("Localiser", style: TextStyle(fontSize: 11)),
                          onPressed: () => Navigator.pushNamed(context, '/rental'),
                        ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // --- Table View Fallback (Responsive) ---
  Widget _buildTableView(List<StationModel> stations, VeloSfDataService data) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text("Code & Nom")),
            DataColumn(label: Text("Adresse")),
            DataColumn(label: Text("Remplissage")),
            DataColumn(label: Text("Vélos")),
            DataColumn(label: Text("Bornes Libres")),
            DataColumn(label: Text("Statut")),
            DataColumn(label: Text("Actions")),
          ],
          rows: stations.map((s) {
            return DataRow(cells: [
              DataCell(Text("${s.code ?? s.id} - ${s.name}", style: const TextStyle(fontWeight: FontWeight.bold))),
              DataCell(Text(s.address)),
              DataCell(Text("${s.fillRate.round()}%")),
              DataCell(Text("${s.currentBikes} / ${s.capacity}")),
              DataCell(Text("${s.availableSlots}")),
              DataCell(Text(s.statusLabel)),
              DataCell(
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D4ED8)),
                  child: const Text("Gérer", style: TextStyle(color: Colors.white, fontSize: 11)),
                  onPressed: () => Navigator.pushNamed(context, '/velos'),
                ),
              ),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  // --- Operational Map Component (Bottom of Image 1) ---
  Widget _buildOperationalMap(BuildContext context, List<StationModel> stations) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.map_outlined, color: Color(0xFF1D4ED8), size: 20),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          "Cartographie Opérationnelle Sfax & Agglomération",
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Visualisation de la répartition en temps réel des vélos et camions régulateurs.",
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              // Map Legend
              const Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _LegendDot(color: Color(0xFF1D4ED8), label: "Équilibré"),
                  _LegendDot(color: Color(0xFFEA6A10), label: "Sursaturé"),
                  _LegendDot(color: Color(0xFFDC2626), label: "Sous-alimenté"),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Interactive Map Canvas with proportional stations and responsive truck overlay
          Container(
            height: 290,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: LayoutBuilder(
              builder: (context, mapConstraints) {
                final mapW = mapConstraints.maxWidth;
                final isSmallMap = mapW < 500;

                return Stack(
                  children: [
                    // Stylized Grid/Road Network
                    CustomPaint(
                      size: Size(mapW, 290),
                      painter: _MapGridPainter(),
                    ),

                    // Station Pins (proportional positions)
                    Positioned(
                      left: mapW * 0.06,
                      top: 32,
                      child: const _MapStationPin(
                        title: "Bab Diwan",
                        statusColor: Color(0xFFDC2626),
                        velos: 2,
                      ),
                    ),
                    Positioned(
                      left: mapW * 0.35,
                      top: 105,
                      child: const _MapStationPin(
                        title: "Gare Centrale",
                        statusColor: Color(0xFFEA6A10),
                        velos: 23,
                      ),
                    ),
                    Positioned(
                      right: mapW * 0.08,
                      top: 28,
                      child: const _MapStationPin(
                        title: "Sakiet Ezzit",
                        statusColor: Color(0xFFEA6A10),
                        velos: 22,
                      ),
                    ),
                    Positioned(
                      right: mapW * 0.06,
                      bottom: isSmallMap ? 90 : 50,
                      child: const _MapStationPin(
                        title: "Marina & Port",
                        statusColor: Color(0xFF1D4ED8),
                        velos: 9,
                      ),
                    ),

                    // Floating Truck Tracker Card
                    Positioned(
                      left: 14,
                      right: isSmallMap ? 14 : null,
                      bottom: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisSize: isSmallMap ? MainAxisSize.max : MainAxisSize.min,
                          children: [
                            const Icon(Icons.local_shipping, color: Color(0xFF1D4ED8), size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: isSmallMap ? 1 : 0,
                              child: const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "Camion Reg-02 (Médina)",
                                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    "En cours : Dépôt 10 vélos Bab Diwan",
                                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1D4ED8),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                elevation: 0,
                              ),
                              onPressed: () => Navigator.pushNamed(context, '/routes'),
                              child: const Text("Suivre", style: TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showStationFormDialog(
    BuildContext context,
    VeloSfDataService data, {
    StationModel? existing,
  }) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final capCtrl = TextEditingController(text: (existing?.capacity ?? 20).toString());
    final bikesCtrl = TextEditingController(text: (existing?.currentBikes ?? 5).toString());
    final catCtrl = TextEditingController(text: existing?.category ?? 'CENTRE VILLE');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(existing == null ? 'Ajouter une station' : 'Modifier la station'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nom de la station *'),
                  validator: (v) => Validators.validateRequired(v, 'Le nom'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: addrCtrl,
                  decoration: const InputDecoration(labelText: 'Adresse *'),
                  validator: (v) => Validators.validateRequired(v, 'L\'adresse'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: capCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Capacité *'),
                        validator: (v) => Validators.validatePositiveNumber(v, 'Capacité'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: bikesCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Vélos *'),
                        validator: (v) => Validators.validateRequired(v, 'Vélos'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Zone / Catégorie'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final cap = int.tryParse(capCtrl.text.trim()) ?? 20;
              final bikes = int.tryParse(bikesCtrl.text.trim()) ?? 0;
              if (existing == null) {
                data.addStation(
                  name: nameCtrl.text,
                  address: addrCtrl.text,
                  capacity: cap,
                  currentBikes: bikes,
                  category: catCtrl.text,
                );
              } else {
                data.updateStation(
                  id: existing.id,
                  name: nameCtrl.text,
                  address: addrCtrl.text,
                  capacity: cap,
                  currentBikes: bikes,
                  category: catCtrl.text,
                );
              }
              Navigator.pop(ctx);
            },
            child: Text(existing == null ? 'Ajouter' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteStation(
    BuildContext context,
    VeloSfDataService data,
    StationModel station,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la station'),
        content: Text('Voulez-vous vraiment supprimer "${station.name}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () {
              data.deleteStation(station.id);
              Navigator.pop(ctx);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
      ],
    );
  }
}

class _MapStationPin extends StatelessWidget {
  final String title;
  final Color statusColor;
  final int velos;

  const _MapStationPin({
    required this.title,
    required this.statusColor,
    required this.velos,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
            border: Border.all(color: statusColor, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.pedal_bike, size: 12, color: statusColor),
              const SizedBox(width: 4),
              Text(
                "$title ($velos)",
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        Icon(Icons.arrow_drop_down, color: statusColor, size: 18),
      ],
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.0;

    for (double i = 0; i < size.width; i += 40) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += 40) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }

    // Stylized Coastline (Sfax Port / Gulf of Gabes)
    final coastPaint = Paint()
      ..color = const Color(0xFFBFDBFE).withValues(alpha: 0.5)
      ..strokeWidth = 3.0;
    canvas.drawLine(Offset(size.width * 0.7, 0), Offset(size.width * 0.9, size.height), coastPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
