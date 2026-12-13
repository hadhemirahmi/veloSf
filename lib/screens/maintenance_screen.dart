import 'package:flutter/material.dart';
import '../l10n/app_translations.dart';
import '../models/app_models.dart';
import '../services/data_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_shell.dart';
import 'reparations/planifier_reparation_screen.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  String? _selectedInspectionBike;
  String? _selectedInspectionTechId;
  final _diagnosticController = TextEditingController(text: 'Plaquettes de frein usées, tension câble faible');
  String _severity = 'Critique';

  String? _selectedRepairTechId;
  final _repairDescController = TextEditingController();
  final _workshopController = TextEditingController(text: 'Atelier Central Médina (Beb Diwan)');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _diagnosticController.dispose();
    _repairDescController.dispose();
    _workshopController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = LocalizationService.instance.tr;
    final data = VeloSfDataService.instance;

    return AppShell(
      activeRoute: '/maintenance',
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: MediaQuery.of(context).size.width < 600,
              indicatorColor: AppTheme.accentOrange,
              indicatorWeight: 3,
              labelColor: AppTheme.primaryBlue,
              unselectedLabelColor: const Color(0xFF64748B),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              tabs: [
                Tab(icon: const Icon(Icons.checklist), text: tr('dailyInspection')),
                Tab(icon: const Icon(Icons.warning_amber), text: tr('navComplaints')),
                Tab(icon: const Icon(Icons.build), text: tr('navRepairs')),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: data,
              builder: (context, _) {
                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDailyInspectionTab(context, tr, data),
                    _buildComplaintsTab(context, tr, data),
                    _buildRepairsTab(context, tr, data),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyInspectionTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    final bikeIds = data.bikes.map((b) => b.id).toSet();
    final selectedBikeId = (_selectedInspectionBike != null && bikeIds.contains(_selectedInspectionBike))
        ? _selectedInspectionBike
        : (data.bikes.isNotEmpty ? data.bikes.first.id : null);
    final selectedTech = data.technicians.isEmpty
        ? null
        : data.technicians.firstWhere(
            (t) => t.idTechnicien == _selectedInspectionTechId,
            orElse: () => data.technicians.first,
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: AppTheme.primaryBlue,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppTheme.accentOrange, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.verified_outlined, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('dailyInspection'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(tr('dailyInspectionSubtitle'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sélectionner le vélo à contrôler', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey(selectedBikeId),
                    initialValue: selectedBikeId,
                    items: data.bikes.map((b) => DropdownMenuItem(value: b.id, child: Text('${b.serialNumber} - ${b.type} (${b.color}) [${b.status.name}]'))).toList(),
                    onChanged: (val) { if (val != null) setState(() => _selectedInspectionBike = val); },
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.pedal_bike)),
                  ),
                  const SizedBox(height: 16),
                  Text(tr('assignedTechnician'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  if (data.technicians.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.redTint,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.errorRed.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.error_outline, color: AppTheme.errorRed, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Aucun technicien trouvé dans la base de données. Ajoutez un Technicien dans Utilisateurs & Rôles.',
                              style: TextStyle(fontSize: 12.5, color: AppTheme.errorRed, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedTech?.idTechnicien,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.engineering_outlined),
                      ),
                      items: data.technicians
                          .map((t) => DropdownMenuItem(
                                value: t.idTechnicien,
                                child: Text('${t.fullName} — ${t.specialite}', overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedInspectionTechId = val);
                        }
                      },
                    ),
                  const SizedBox(height: 16),
                  Text(tr('severity'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _severity,
                    items: ['Critique', 'Avertissement', 'Mineur'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (val) { if (val != null) setState(() => _severity = val); },
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.priority_high)),
                  ),
                  const SizedBox(height: 16),
                  Text(tr('diagnostic'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextField(controller: _diagnosticController, maxLines: 3, decoration: const InputDecoration(prefixIcon: Icon(Icons.medical_services_outlined))),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange, padding: const EdgeInsets.symmetric(vertical: 16)),
                      onPressed: selectedTech == null
                          ? null
                          : () {
                              final diagErr = Validators.validateRequired(_diagnosticController.text, "Le diagnostic");
                              if (diagErr != null) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(diagErr)));
                                return;
                              }

                              if (selectedBikeId == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Veuillez sélectionner un vélo.')),
                                );
                                return;
                              }

                              data.createDailyInspectionComplaint(
                                bikeId: selectedBikeId,
                                technicianId: selectedTech.idTechnicien,
                                technicianName: selectedTech.fullName,
                                diagnostic: _diagnosticController.text.trim(),
                                severity: _severity,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: AppTheme.successGreen, content: Text('Réclamation créée et vélo marqué "en panne" !')));
                            },
                      icon: const Icon(Icons.add_alert),
                      label: Text(tr('createComplaint'), style: const TextStyle(fontSize: 16)),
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

  Widget _buildComplaintsTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    if (data.complaints.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Aucune réclamation enregistrée dans la base.', style: TextStyle(color: AppTheme.textMuted)),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: data.complaints.length,
      itemBuilder: (context, index) {
        final comp = data.complaints[index];
        final bike = data.bikes.where((b) => b.id == comp.bikeId).firstOrNull;
        final bikeLabel = bike != null ? bike.serialNumber : (comp.bikeId.isNotEmpty ? comp.bikeId : 'Inconnu');

        Color badgeColor;
        if (comp.severity == 'Critique') {
          badgeColor = AppTheme.errorRed;
        } else if (comp.severity == 'Avertissement') {
          badgeColor = AppTheme.warningAmber;
        } else {
          badgeColor = AppTheme.primaryBlue;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: AppTheme.primaryBlue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(comp.id, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryBlue)),
                      ),
                      const SizedBox(width: 8),
                      Text('Vélo #$bikeLabel', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ]),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                      child: Text(comp.severity, style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(comp.diagnostic, style: const TextStyle(fontSize: 14, color: AppTheme.textDark)),
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.person_outline, size: 16, color: AppTheme.textMuted),
                  const SizedBox(width: 4),
                  Text('Déclaré par: ${comp.technicianName}', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: comp.status == ComplaintStatus.traitee ? AppTheme.successGreen.withValues(alpha: 0.15) : AppTheme.secondaryOrange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(comp.status.name.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: comp.status == ComplaintStatus.traitee ? AppTheme.successGreen : AppTheme.secondaryOrange)),
                  ),
                ]),
                if (comp.status == ComplaintStatus.ouverte && !data.hasRepairForComplaint(comp.id)) ...[
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryBlue,
                          side: const BorderSide(color: AppTheme.primaryBlue),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        onPressed: () => _showPlanRepairDialog(context, comp, data),
                        icon: const Icon(Icons.edit_note, size: 18),
                        label: const Text('Rapide'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentOrange,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PlanifierReparationScreen(
                              interventionId: comp.id,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.calendar_month, size: 18),
                        label: Text(tr('scheduleRepair')),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPlanRepairDialog(BuildContext context, ComplaintModel comp, VeloSfDataService data) {
    _repairDescController.text = comp.diagnostic;
    if (data.technicians.isNotEmpty &&
        (_selectedRepairTechId == null || !data.technicians.any((t) => t.idTechnicien == _selectedRepairTechId))) {
      _selectedRepairTechId = data.technicians.first.idTechnicien;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final selectedTech = data.technicians.isEmpty
              ? null
              : data.technicians.firstWhere(
                  (t) => t.idTechnicien == _selectedRepairTechId,
                  orElse: () => data.technicians.first,
                );
          return AlertDialog(
            title: Text(LocalizationService.instance.tr('scheduleRepair')),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Réclamation : ${comp.numReclamation}'),
                const SizedBox(height: 12),
                const Text('Technicien assigné', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                if (data.technicians.isEmpty)
                  const Text(
                    'Aucun technicien disponible dans la base de données.',
                    style: TextStyle(color: AppTheme.errorRed, fontSize: 12.5, fontWeight: FontWeight.w600),
                  )
                else
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: selectedTech?.idTechnicien,
                    items: data.technicians
                        .map((t) => DropdownMenuItem(
                              value: t.idTechnicien,
                              child: Text('${t.fullName} — ${t.specialite}', overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => _selectedRepairTechId = val);
                      }
                    },
                  ),
                const SizedBox(height: 12),
                const Text('Description de la réparation', style: TextStyle(fontWeight: FontWeight.w600)),
                TextField(controller: _repairDescController, maxLines: 2),
                const SizedBox(height: 12),
                const Text('Atelier de destination', style: TextStyle(fontWeight: FontWeight.w600)),
                TextField(controller: _workshopController),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(LocalizationService.instance.tr('cancel'))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange),
                onPressed: selectedTech == null
                    ? null
                    : () {
                        final shopErr = Validators.validateRequired(_workshopController.text, "L'atelier");
                        if (shopErr != null) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(shopErr)));
                          return;
                        }

                        final created = data.scheduleRepair(
                          complaintId: comp.id,
                          technicianId: selectedTech.idTechnicien,
                          technicianName: selectedTech.fullName,
                          scheduledDate: DateTime.now().add(const Duration(days: 1)),
                          description: _repairDescController.text.trim(),
                          workshop: _workshopController.text.trim(),
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: created ? AppTheme.successGreen : AppTheme.errorRed,
                            content: Text(
                              created
                                  ? 'Intervention de réparation planifiée avec succès !'
                                  : 'Une réparation existe déjà pour cette réclamation (0..1).',
                            ),
                          ),
                        );
                      },
                child: Text(LocalizationService.instance.tr('confirm')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRepairsTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    if (data.repairs.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Aucune réparation en cours.', style: TextStyle(color: AppTheme.textMuted)),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: data.repairs.length,
      itemBuilder: (context, index) {
        final rep = data.repairs[index];
        final bike = data.bikes.where((b) => b.id == rep.bikeId).firstOrNull;
        final bikeLabel = bike != null ? bike.serialNumber : (rep.bikeId.isNotEmpty ? rep.bikeId : 'Inconnu');

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(
                    child: Text('${rep.id} - Vélo #$bikeLabel', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: rep.status == RepairStatus.terminee ? AppTheme.successGreen.withValues(alpha: 0.15) : AppTheme.royalBlue.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(rep.status.name.toUpperCase(), style: TextStyle(color: rep.status == RepairStatus.terminee ? AppTheme.successGreen : AppTheme.royalBlue, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ]),
                const SizedBox(height: 8),
                if (rep.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('Description : ${rep.description}', style: const TextStyle(color: AppTheme.textDark)),
                  ),
                Text('Atelier: ${rep.workshop}', style: const TextStyle(color: AppTheme.textMuted)),
                Text('Mécanicien: ${rep.technicianName}', style: const TextStyle(color: AppTheme.textMuted)),
                const Divider(height: 20),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  if (rep.status == RepairStatus.planifiee)
                    OutlinedButton.icon(onPressed: () => data.pickupBikeForRepair(rep.id), icon: const Icon(Icons.local_shipping, size: 16), label: Text(tr('pickupBike'))),
                  if (rep.status == RepairStatus.enCours)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen),
                      onPressed: () {
                        final targetStationId = data.stations.isNotEmpty
                            ? data.stations.first.id
                            : (bike?.stationId ?? '');
                        data.closeRepair(rep.id, targetStationId);
                      },
                      icon: const Icon(Icons.check, size: 16),
                      label: Text(tr('closeRepair')),
                    ),
                  if (bike != null)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: AppTheme.errorRed),
                      onPressed: () => _showDecommissionDialog(context, bike, data),
                      icon: const Icon(Icons.delete_forever, size: 16),
                      label: Text(tr('decommissionBike')),
                    ),
                ]),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDecommissionDialog(BuildContext context, BikeModel bike, VeloSfDataService data) {
    String reason = 'Amorti / Vétuste';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(LocalizationService.instance.tr('decommissionBike')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Vélo: #${bike.serialNumber} (${bike.type})'),
          const SizedBox(height: 12),
          const Text('Motif de mise hors service:'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: reason,
            items: ['Amorti / Vétuste', 'Accidenté / Irréparable'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
            onChanged: (val) { if (val != null) reason = val; },
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(LocalizationService.instance.tr('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () {
              data.decommissionBike(bike.id, reason);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: AppTheme.errorRed, content: Text('Vélo retiré définitivement du parc.')));
            },
            child: Text(LocalizationService.instance.tr('confirm')),
          ),
        ],
      ),
    );
  }
}
