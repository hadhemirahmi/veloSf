import 'package:flutter/material.dart';
import '../../models/station_model.dart';
import '../../models/velo_model.dart';
import '../../services/station_service.dart';
import '../../widgets/app_navbar.dart';

class ConsultationStationsScreen extends StatefulWidget {
  const ConsultationStationsScreen({super.key});

  @override
  State<ConsultationStationsScreen> createState() =>
      _ConsultationStationsScreenState();
}

class _ConsultationStationsScreenState
    extends State<ConsultationStationsScreen> {
  final StationService _stationService = StationService();
  StationModel? _selectedStation;

  @override
  void initState() {
    super.initState();
    // Assurer que les stations par défaut (Centre, Gare, Port) existent
    _stationService.initialiserStationsParDefaut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const AppNavbar(activeRoute: '/stations'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titre comme sur la Figure 3.5 & 3.15
              const Text(
                'Consultation des stations',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B365D),
                ),
              ),
              const SizedBox(height: 16),

              // Tableau principal des stations
              StreamBuilder<List<StationModel>>(
                stream: _stationService.getStationsStream(),
                builder: (context, stationSnapshot) {
                  if (stationSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final stations = stationSnapshot.data ?? [];

                  if (stations.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text('Aucune station trouvée.'),
                    );
                  }

                  return StreamBuilder<Map<String, int>>(
                    stream: _stationService
                        .getNombreVelosDisponiblesParStation(),
                    builder: (context, countSnapshot) {
                      final counts = countSnapshot.data ?? {};

                      return SizedBox(
                        width: double.infinity,
                        child: DataTable(
                          showCheckboxColumn: false,
                          headingRowColor: WidgetStateProperty.all(
                            const Color(0xFFF1F5F9),
                          ),
                          columns: const [
                            DataColumn(
                              label: Text(
                                'Station',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'Adresse',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'Vélos disponibles',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                          rows: stations.map((station) {
                            final isSelected =
                                _selectedStation?.id == station.id;
                            final nbDispo = counts[station.id] ?? 0;

                            return DataRow(
                              selected: isSelected,
                              onSelectChanged: (_) {
                                setState(() {
                                  _selectedStation = station;
                                });
                              },
                              cells: [
                                DataCell(
                                  Text(
                                    station.nom,
                                    style: TextStyle(
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? const Color(0xFF2563EB)
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                                DataCell(Text(station.adresse)),
                                DataCell(
                                  Text(
                                    nbDispo.toString(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: nbDispo > 0
                                          ? Colors.green.shade700
                                          : Colors.red.shade600,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 32),

              // Section détail : Vélos disponibles pour la station sélectionnée
              if (_selectedStation != null) ...[
                Text(
                  'Station sélectionnée : ${_selectedStation!.nom} — vélos disponibles',
                  style: const TextStyle(
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 12),
                StreamBuilder<List<VeloModel>>(
                  stream: _stationService
                      .getVelosDisponiblesParStation(_selectedStation!.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(),
                      );
                    }

                    final velosDispo = snapshot.data ?? [];

                    if (velosDispo.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Aucun vélo disponible actuellement à la station ${_selectedStation!.nom}.',
                          style: const TextStyle(color: Colors.black54),
                        ),
                      );
                    }

                    return SizedBox(
                      width: double.infinity,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFFF8FAFC),
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'N° série',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Couleur',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Type',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: velosDispo.map((velo) {
                          return DataRow(
                            cells: [
                              DataCell(Text(velo.numeroSerie,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600))),
                              DataCell(Text(velo.couleur)),
                              DataCell(Text(velo.type)),
                            ],
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
