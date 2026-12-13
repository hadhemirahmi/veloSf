import 'package:flutter/material.dart';
import '../l10n/app_translations.dart';
import '../models/app_models.dart';
import '../services/data_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_shell.dart';

class RoutesAndMissionsScreen extends StatefulWidget {
  const RoutesAndMissionsScreen({super.key});

  @override
  State<RoutesAndMissionsScreen> createState() => _RoutesAndMissionsScreenState();
}

class _RoutesAndMissionsScreenState extends State<RoutesAndMissionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _routeNameController = TextEditingController(text: 'Boucle Axe Médina - Gare Centrale');
  String _sourceStation = 'ST-01';
  String _destStation = 'ST-04';
  String _assignedTruck = 'TR-01';
  final _distanceController = TextEditingController(text: '6.5');
  final _timeController = TextEditingController(text: '22');

  String? _missionRoute;
  String? _missionTruck;
  String? _missionTechId;
  String _missionType = 'Rééquilibrage des stations';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _routeNameController.dispose();
    _distanceController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = LocalizationService.instance.tr;
    final data = VeloSfDataService.instance;

    return AppShell(
      activeRoute: '/routes',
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
                Tab(icon: const Icon(Icons.assignment), text: tr('navMissions')),
                Tab(icon: const Icon(Icons.alt_route), text: tr('navRoutes')),
                Tab(icon: const Icon(Icons.pie_chart), text: tr('stationFillRate')),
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
                    _buildMissionsTab(context, tr, data),
                    _buildRoutesTab(context, tr, data),
                    _buildStationsFillRateTab(context, tr, data),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMissionsTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(tr('missionsTitle'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue)),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange),
                onPressed: () => _showCreateMissionDialog(context, tr, data),
                icon: const Icon(Icons.add, size: 18),
                label: Text(tr('createMission')),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (data.missions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text('Aucun ordre de mission enregistré.', style: TextStyle(color: AppTheme.textMuted)),
              ),
            )
          else
            ...data.missions.map((mission) {
              final route = data.routes.where((r) => r.id == mission.routeId).firstOrNull;
              final truck = data.trucks.where((t) => t.id == mission.truckId).firstOrNull;
              final srcMatches = data.stations.where((s) => s.id == (route?.sourceStationId ?? ''));
              final dstMatches = data.stations.where((s) => s.id == (route?.destStationId ?? ''));
              final srcName = srcMatches.isNotEmpty ? srcMatches.first.name : (route?.sourceStationId ?? 'Station départ');
              final dstName = dstMatches.isNotEmpty ? dstMatches.first.name : (route?.destStationId ?? 'Station arrivée');
              final truckLabel = truck != null ? '${truck.modelName} (${truck.plateNumber})' : 'Camion non assigné';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(child: Text('${mission.id} • ${mission.type}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: mission.status == MissionStatus.terminee ? AppTheme.successGreen.withValues(alpha: 0.15) : AppTheme.secondaryOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(mission.status.name.toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: mission.status == MissionStatus.terminee ? AppTheme.successGreen : AppTheme.secondaryOrange)),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      const Icon(Icons.alt_route, size: 18, color: AppTheme.primaryBlue),
                      const SizedBox(width: 8),
                      Expanded(child: Text('$srcName ➔ $dstName', style: const TextStyle(fontWeight: FontWeight.w600))),
                    ]),
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.local_shipping_outlined, size: 18, color: AppTheme.textMuted),
                      const SizedBox(width: 8),
                      Expanded(child: Text(truckLabel, style: const TextStyle(color: AppTheme.textMuted))),
                    ]),
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.person_outline, size: 18, color: AppTheme.textMuted),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Technicien: ${mission.technicianName}', style: const TextStyle(color: AppTheme.textMuted))),
                    ]),
                    const Divider(height: 20),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(child: Text('Vélos transférés: ${mission.bikesMoved}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.royalBlue))),
                      if (mission.status == MissionStatus.affectee)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue),
                          onPressed: () => data.startMission(mission.id),
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: Text(tr('startMission')),
                        )
                      else if (mission.status == MissionStatus.enCours)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen),
                          onPressed: () => _showCompleteMissionDialog(context, mission, data),
                          icon: const Icon(Icons.check, size: 18),
                          label: Text(tr('completeMission')),
                        ),
                    ]),
                  ]),
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showCreateMissionDialog(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    // Resolve safe defaults from live data
    if (_missionRoute == null || !data.routes.any((r) => r.id == _missionRoute)) {
      _missionRoute = data.routes.isNotEmpty ? data.routes.first.id : null;
    }
    if (_missionTruck == null || !data.trucks.any((t) => t.id == _missionTruck)) {
      _missionTruck = data.trucks.isNotEmpty ? data.trucks.first.id : null;
    }
    if (data.technicians.isNotEmpty &&
        (_missionTechId == null || !data.technicians.any((t) => t.idTechnicien == _missionTechId))) {
      _missionTechId = data.technicians.first.idTechnicien;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final selectedTech = data.technicians.isEmpty
              ? null
              : data.technicians.firstWhere(
                  (t) => t.idTechnicien == _missionTechId,
                  orElse: () => data.technicians.first,
                );
          return AlertDialog(
            title: Text(tr('createMission')),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Choisir l'itinéraire"),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _missionRoute,
                  items: data.routes.map((r) => DropdownMenuItem(value: r.id, child: Text('${r.numItineraire} - ${r.name}', overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (val) { if (val != null) setDialogState(() => _missionRoute = val); },
                ),
                const SizedBox(height: 12),
                const Text('Camion affecté'),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _missionTruck,
                  items: data.trucks.map((t) => DropdownMenuItem(value: t.id, child: Text('${t.matricule} • ${t.modelName} (${t.capacite} pl.)', overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (val) { if (val != null) setDialogState(() => _missionTruck = val); },
                ),
                const SizedBox(height: 12),
                const Text('Technicien assigné'),
                const SizedBox(height: 6),
                if (data.technicians.isEmpty)
                  const Text(
                    'Aucun technicien trouvé dans la base de données.',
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
                        setDialogState(() => _missionTechId = val);
                      }
                    },
                  ),
                const SizedBox(height: 12),
                const Text('Type de mission'),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _missionType,
                  items: ['Rééquilibrage des stations', 'Rapatriement pour réparation'].map((t) => DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (val) { if (val != null) setDialogState(() => _missionType = val); },
                ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('cancel'))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange),
                onPressed: selectedTech == null
                    ? null
                    : () {
                        if (_missionRoute == null || _missionTruck == null) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez sélectionner un itinéraire et un camion.')));
                          return;
                        }
                        data.assignMission(
                          routeId: _missionRoute!,
                          truckId: _missionTruck!,
                          technicianId: selectedTech.idTechnicien,
                          technicianName: selectedTech.fullName,
                          type: _missionType,
                        );
                        Navigator.pop(ctx);
                      },
                child: Text(tr('confirm')),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showCompleteMissionDialog(BuildContext context, MissionModel mission, VeloSfDataService data) {
    int count = 6;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(LocalizationService.instance.tr('moveBikes')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Combien de vélos ont été déplacés ?'),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(onPressed: count > 1 ? () => setDialogState(() => count--) : null, icon: const Icon(Icons.remove_circle_outline)),
              Text('$count', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              IconButton(onPressed: () => setDialogState(() => count++), icon: const Icon(Icons.add_circle_outline)),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(LocalizationService.instance.tr('cancel'))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen),
              onPressed: () {
                data.completeMissionAndMoveBikes(missionId: mission.id, countToMove: count);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: AppTheme.successGreen, content: Text('Mission clôturée : $count vélos transférés !')));
              },
              child: Text(LocalizationService.instance.tr('confirm')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoutesTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(tr('routesTitle'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue)),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue),
              onPressed: () => _showAddRouteDialog(context, tr, data),
              icon: const Icon(Icons.add, size: 18),
              label: Text(tr('createRoute')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (data.routes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                "Aucun itinéraire enregistré dans la base.\nCliquez sur 'Créer un itinéraire' pour en ajouter un.",
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
          )
        else
          ...data.routes.map((route) {
            final truck = data.trucks.where((t) => t.id == route.truckId).firstOrNull;
            final truckName = truck != null ? truck.modelName : 'Camion non assigné';

            final etapesSummary = route.etapes.map((e) {
              final stName = data.stations.where((s) => s.id == e.stationId).map((s) => s.name).firstOrNull ?? e.stationId;
              return '${e.ordre}. $stName (-${e.nbVelosAPrelever}/+${e.nbVelosADeposer})';
            }).join(' ➔ ');
            final dateEditStr = '${route.dateEdition.day.toString().padLeft(2, '0')}/${route.dateEdition.month.toString().padLeft(2, '0')}/${route.dateEdition.year}';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.1), child: const Icon(Icons.route, color: AppTheme.primaryBlue)),
                title: Text('${route.numItineraire} • ${route.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Édition : $dateEditStr • ${route.etapes.length} étapes\n$etapesSummary\nCamion: $truckName • ${route.distanceKm} km (~${route.estimatedMinutes} min)'),
                isThreeLine: true,
                trailing: IconButton(icon: const Icon(Icons.delete_outline, color: AppTheme.errorRed), onPressed: () => data.deleteRoute(route.id)),
              ),
            );
          }),
      ]),
    );
  }

  void _showAddRouteDialog(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    final safeSource = data.stations.any((s) => s.id == _sourceStation)
        ? _sourceStation
        : (data.stations.isNotEmpty ? data.stations.first.id : null);
    final safeDest = data.stations.any((s) => s.id == _destStation)
        ? _destStation
        : (data.stations.length > 1 ? data.stations[1].id : safeSource);
    final safeTruck = data.trucks.any((t) => t.id == _assignedTruck)
        ? _assignedTruck
        : (data.trucks.isNotEmpty ? data.trucks.first.id : null);
    if (safeSource != null) _sourceStation = safeSource;
    if (safeDest != null) _destStation = safeDest;
    if (safeTruck != null) _assignedTruck = safeTruck;

    final List<EtapeModel> draftEtapes = [
      if (safeSource != null) EtapeModel(ordre: 1, stationId: safeSource, nbVelosAPrelever: 5, nbVelosADeposer: 0),
      if (safeDest != null) EtapeModel(ordre: 2, stationId: safeDest, nbVelosAPrelever: 0, nbVelosADeposer: 5),
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('${tr('createRoute')} (2..* Étapes)'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: _routeNameController, decoration: const InputDecoration(labelText: "Nom de l'itinéraire")),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: safeTruck,
                decoration: InputDecoration(labelText: tr('truckAssigned')),
                items: data.trucks.map((t) => DropdownMenuItem(value: t.id, child: Text('${t.matricule} • ${t.modelName}', overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (val) { if (val != null) setDialogState(() => _assignedTruck = val); },
              ),
              const SizedBox(height: 12),
              TextField(controller: _distanceController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Distance (km)')),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Étapes (${draftEtapes.length} min 2)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  TextButton.icon(
                    onPressed: data.stations.isEmpty
                        ? null
                        : () {
                            setDialogState(() {
                              draftEtapes.add(
                                EtapeModel(
                                  ordre: draftEtapes.length + 1,
                                  stationId: data.stations.first.id,
                                  nbVelosAPrelever: 0,
                                  nbVelosADeposer: 2,
                                ),
                              );
                            });
                          },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Ajouter étape'),
                  ),
                ],
              ),
              ...List.generate(draftEtapes.length, (i) {
                final e = draftEtapes[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Étape ${i + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          const Spacer(),
                          if (draftEtapes.length > 2)
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.close, size: 16, color: AppTheme.errorRed),
                              onPressed: () {
                                setDialogState(() {
                                  draftEtapes.removeAt(i);
                                  for (int j = 0; j < draftEtapes.length; j++) {
                                    draftEtapes[j] = EtapeModel(
                                      ordre: j + 1,
                                      stationId: draftEtapes[j].stationId,
                                      nbVelosAPrelever: draftEtapes[j].nbVelosAPrelever,
                                      nbVelosADeposer: draftEtapes[j].nbVelosADeposer,
                                    );
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: data.stations.any((s) => s.id == e.stationId) ? e.stationId : (data.stations.isNotEmpty ? data.stations.first.id : null),
                        items: data.stations.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              draftEtapes[i] = EtapeModel(
                                ordre: i + 1,
                                stationId: val,
                                nbVelosAPrelever: e.nbVelosAPrelever,
                                nbVelosADeposer: e.nbVelosADeposer,
                              );
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              initialValue: '${e.nbVelosAPrelever}',
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'À prélever', isDense: true),
                              onChanged: (val) {
                                final n = int.tryParse(val) ?? 0;
                                draftEtapes[i] = EtapeModel(
                                  ordre: i + 1,
                                  stationId: draftEtapes[i].stationId,
                                  nbVelosAPrelever: n < 0 ? 0 : n,
                                  nbVelosADeposer: draftEtapes[i].nbVelosADeposer,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              initialValue: '${e.nbVelosADeposer}',
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'À déposer', isDense: true),
                              onChanged: (val) {
                                final n = int.tryParse(val) ?? 0;
                                draftEtapes[i] = EtapeModel(
                                  ordre: i + 1,
                                  stationId: draftEtapes[i].stationId,
                                  nbVelosAPrelever: draftEtapes[i].nbVelosAPrelever,
                                  nbVelosADeposer: n < 0 ? 0 : n,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('cancel'))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange),
              onPressed: () {
                final nameErr = Validators.validateRequired(_routeNameController.text, "Le nom de l'itinéraire");
                if (nameErr != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(nameErr)));
                  return;
                }
                final distErr = Validators.validatePositiveNumber(_distanceController.text, "La distance");
                if (distErr != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(distErr)));
                  return;
                }
                if (draftEtapes.length < 2) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Un itinéraire doit comprendre au moins 2 étapes.')));
                  return;
                }

                data.addRoute(
                  name: _routeNameController.text.trim(),
                  sourceStationId: draftEtapes.first.stationId,
                  destStationId: draftEtapes.last.stationId,
                  etapes: draftEtapes,
                  dateEdition: DateTime.now(),
                  truckId: _assignedTruck,
                  distanceKm: double.tryParse(_distanceController.text.trim().replaceAll(',', '.')) ?? 5.0,
                  estimatedMinutes: int.tryParse(_timeController.text.trim()) ?? 20,
                );
                Navigator.pop(ctx);
              },
              child: Text(tr('confirm')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStationsFillRateTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: data.stations.length,
      itemBuilder: (context, index) {
        final station = data.stations[index];
        final rate = station.fillRate;

        Color rateColor;
        String statusLabel;
        if (station.isCriticalFull) {
          rateColor = AppTheme.errorRed;
          statusLabel = tr('stationFull');
        } else if (station.isCriticalEmpty) {
          rateColor = AppTheme.secondaryOrange;
          statusLabel = tr('stationEmpty');
        } else {
          rateColor = AppTheme.successGreen;
          statusLabel = tr('stationBalanced');
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Text(station.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: rateColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                  child: Text(statusLabel, style: TextStyle(color: rateColor, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ]),
              const SizedBox(height: 4),
              Text(station.address, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: rate / 100, minHeight: 10, backgroundColor: Colors.grey.shade200, color: rateColor),
                  ),
                ),
                const SizedBox(width: 14),
                Text('${rate.toStringAsFixed(0)}%', style: TextStyle(fontWeight: FontWeight.bold, color: rateColor)),
              ]),
              const SizedBox(height: 8),
              Text('${station.currentBikes} vélos sur ${station.capacity} bornes (${station.capacity - station.currentBikes} places libres)', style: const TextStyle(fontSize: 13, color: AppTheme.textDark)),
            ]),
          ),
        );
      },
    );
  }
}
