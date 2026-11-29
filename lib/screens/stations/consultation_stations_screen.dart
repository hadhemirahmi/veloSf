import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/data_service.dart';
import '../../theme/app_theme.dart';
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
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<VeloSfDataService>();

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

    return AppShell(
      activeRoute: '/stations',
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ==========================================
            // 1. KPI SUMMARY CARDS (Image 1)
            // ==========================================
            LayoutBuilder(builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 950;
              final cardWidth = isDesktop ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2;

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
            // 2. FILTER & SEARCH BAR
            // ==========================================
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  // Search input
                  Expanded(
                    child: TextField(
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
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Filter Chips
                  _buildFilterPill(
                    label: "Toutes ($totalStations)",
                    isSelected: _activeFilter == 'Toutes',
                    onTap: () => setState(() => _activeFilter = 'Toutes'),
                  ),
                  const SizedBox(width: 6),
                  _buildFilterPill(
                    label: "Équilibrées ($balancedCount)",
                    dotColor: const Color(0xFF2563EB),
                    isSelected: _activeFilter == 'Équilibrées',
                    onTap: () => setState(() => _activeFilter = 'Équilibrées'),
                  ),
                  const SizedBox(width: 6),
                  _buildFilterPill(
                    label: "Sursaturées ($overSaturatedCount)",
                    dotColor: const Color(0xFFEA6A10),
                    isSelected: _activeFilter == 'Sursaturées',
                    onTap: () => setState(() => _activeFilter = 'Sursaturées'),
                  ),
                  const SizedBox(width: 6),
                  _buildFilterPill(
                    label: "Sous-alimentées ($underSuppliedCount)",
                    dotColor: const Color(0xFFDC2626),
                    isSelected: _activeFilter == 'Sous-alimentées',
                    onTap: () => setState(() => _activeFilter = 'Sous-alimentées'),
                  ),
                  const SizedBox(width: 12),

                  // View Switcher (Grille / Tableau)
                  Container(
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
                  ),
                ],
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
                if (width < 700) {
                  crossAxisCount = 1;
                } else if (width < 1100) {
                  crossAxisCount = 2;
                }

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.88,
                  ),
                  itemCount: filteredStations.length,
                  itemBuilder: (context, index) {
                    final station = filteredStations[index];
                    return _buildStationCard(context, station, data);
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
    VeloSfDataService data,
  ) {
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

          // Primary Action CTA Button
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
                child: OutlinedButton.icon(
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
      ),
    );
  }

  // --- Table View Fallback ---
  Widget _buildTableView(List<StationModel> stations, VeloSfDataService data) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.map_outlined, color: Color(0xFF1D4ED8), size: 20),
                      SizedBox(width: 8),
                      Text(
                        "Cartographie Opérationnelle Sfax & Agglomération",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Visualisation de la répartition en temps réel des vélos et camions régulateurs en circulation.",
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              // Map Legend
              Row(
                children: const [
                  _LegendDot(color: Color(0xFF1D4ED8), label: "Équilibré"),
                  SizedBox(width: 12),
                  _LegendDot(color: Color(0xFFEA6A10), label: "Sursaturé"),
                  SizedBox(width: 12),
                  _LegendDot(color: Color(0xFFDC2626), label: "Sous-alimenté"),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Interactive Map Canvas with stylized stations and live truck overlay
          Container(
            height: 280,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Stack(
              children: [
                // Stylized Grid/Road Network
                CustomPaint(
                  size: const Size(double.infinity, 280),
                  painter: _MapGridPainter(),
                ),

                // Station Pins
                const Positioned(
                  left: 60,
                  top: 70,
                  child: _MapStationPin(
                    title: "Bab Diwan (Médina)",
                    statusColor: Color(0xFFDC2626),
                    vélos: 2,
                  ),
                ),
                const Positioned(
                  left: 210,
                  top: 130,
                  child: _MapStationPin(
                    title: "Sfax Gare Centrale",
                    statusColor: Color(0xFFEA6A10),
                    vélos: 23,
                  ),
                ),
                const Positioned(
                  right: 180,
                  top: 50,
                  child: _MapStationPin(
                    title: "Sakiet Ezzit Univ.",
                    statusColor: Color(0xFFEA6A10),
                    vélos: 22,
                  ),
                ),
                const Positioned(
                  right: 90,
                  bottom: 70,
                  child: _MapStationPin(
                    title: "Marina & Port",
                    statusColor: Color(0xFF1D4ED8),
                    vélos: 9,
                  ),
                ),

                // Floating Truck Tracker Card exactly as in Image 1
                Positioned(
                  left: 20,
                  bottom: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.local_shipping, color: Color(0xFF1D4ED8), size: 22),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              "Camion Reg-02 (Médina)",
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              "En cours : Dépôt 10 vélos Bab Diwan",
                              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1D4ED8),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            elevation: 0,
                          ),
                          onPressed: () => Navigator.pushNamed(context, '/routes'),
                          child: const Text("Suivre Camion", style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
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
  final int vélos;

  const _MapStationPin({
    required this.title,
    required this.statusColor,
    required this.vélos,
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
                "$title ($vélos)",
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
