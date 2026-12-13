import 'package:flutter/material.dart';
import '../l10n/app_translations.dart';
import '../models/app_models.dart';
import '../services/data_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_shell.dart';

class ReturnBikeScreen extends StatefulWidget {
  const ReturnBikeScreen({super.key});

  @override
  State<ReturnBikeScreen> createState() => _ReturnBikeScreenState();
}

class _ReturnBikeScreenState extends State<ReturnBikeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _cardIdController = TextEditingController(text: 'OCC-892');
  String? _selectedStationForOccasional;
  String? _selectedBikeForOccasional;

  String? _selectedDefectiveBike;
  String? _selectedReplacementBike;
  final _diagnosticController = TextEditingController(
    text: 'Chaîne qui saute et bruit de frottement frein arrière.',
  );

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final data = VeloSfDataService.instance;
    final stations = data.stations;
    _selectedStationForOccasional = stations.isNotEmpty ? stations.first.id : null;
    final bikes = data.bikes;
    _selectedBikeForOccasional = bikes.isNotEmpty ? bikes.first.serialNumber : null;
    _selectedDefectiveBike = bikes.isNotEmpty ? bikes.first.serialNumber : null;
    final availableBike = bikes.where((b) => b.status == BikeStatus.disponible);
    _selectedReplacementBike = availableBike.isNotEmpty ? availableBike.first.serialNumber : null;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _cardIdController.dispose();
    _diagnosticController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = LocalizationService.instance.tr;
    final data = VeloSfDataService.instance;

    return AppShell(
      activeRoute: '/return',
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
                Tab(icon: const Icon(Icons.credit_card), text: tr('returnOccasionalTitle')),
                Tab(icon: const Icon(Icons.report_problem), text: tr('returnDefectiveTitle')),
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
                    _buildOccasionalReturnTab(context, tr, data),
                    _buildDefectiveBikeExchangeTab(context, tr, data),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOccasionalReturnTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    final seenStations = <String>{};
    final uniqueStations = data.stations.where((s) => seenStations.add(s.id)).toList();
    final safeStation = uniqueStations.any((s) => s.id == _selectedStationForOccasional)
        ? _selectedStationForOccasional
        : (uniqueStations.isNotEmpty ? uniqueStations.first.id : null);

    final seenOcc = <String>{};
    final uniqueBikesOcc = data.bikes.where((b) => seenOcc.add(b.serialNumber)).toList();
    final safeBike = uniqueBikesOcc.any((b) => b.serialNumber == _selectedBikeForOccasional)
        ? _selectedBikeForOccasional
        : (uniqueBikesOcc.isNotEmpty ? uniqueBikesOcc.first.serialNumber : null);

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
                    child: const Icon(Icons.money_off, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('depositRefund'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(tr('depositRefundDesc'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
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
                  const Text('Numéro de Carte Courte Durée', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextField(controller: _cardIdController, decoration: const InputDecoration(prefixIcon: Icon(Icons.badge))),
                  const SizedBox(height: 20),
                  const Text('Vélo utilisé', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    key: ValueKey('occ-bike-$safeBike'),
                    initialValue: safeBike,
                    items: uniqueBikesOcc
                        .map((b) => DropdownMenuItem(
                              key: ValueKey('occ-item-${b.serialNumber}'),
                              value: b.serialNumber,
                              child: Text('${b.serialNumber} (${b.type} - ${b.color})'),
                            ))
                        .toList(),
                    onChanged: (val) { if (val != null) setState(() => _selectedBikeForOccasional = val); },
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.pedal_bike)),
                  ),
                  const SizedBox(height: 20),
                  Text(tr('returnStation'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    key: ValueKey('occ-station-$safeStation'),
                    initialValue: safeStation,
                    items: uniqueStations
                        .map((s) => DropdownMenuItem(
                              key: ValueKey('occ-st-${s.id}'),
                              value: s.id,
                              child: Text('${s.name} (${s.currentBikes}/${s.capacity})'),
                            ))
                        .toList(),
                    onChanged: (val) { if (val != null) setState(() => _selectedStationForOccasional = val); },
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.location_on)),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange, padding: const EdgeInsets.symmetric(vertical: 16)),
                      onPressed: (safeStation == null || safeBike == null) ? null : () {
                        final cardErr = Validators.validateRequired(_cardIdController.text, "Le numéro de carte");
                        if (cardErr != null) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(cardErr)));
                          return;
                        }

                        data.returnOccasionalBike(
                          bikeSerialNumber: safeBike,
                          targetStationId: safeStation,
                          cardId: _cardIdController.text.trim(),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: AppTheme.successGreen, content: Text('Vélo restitué avec succès. Caution de 50 DT restituée !')));
                      },
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(tr('refundConfirm'), style: const TextStyle(fontSize: 16)),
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

  Widget _buildDefectiveBikeExchangeTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    final seenAll = <String>{};
    final uniqueBikes = data.bikes.where((b) => seenAll.add(b.serialNumber)).toList();
    final safeDefective = uniqueBikes.any((b) => b.serialNumber == _selectedDefectiveBike)
        ? _selectedDefectiveBike
        : (uniqueBikes.isNotEmpty ? uniqueBikes.first.serialNumber : null);

    final availableBikes = uniqueBikes.where((b) => b.status == BikeStatus.disponible).toList();
    final safeReplacement = availableBikes.any((b) => b.serialNumber == _selectedReplacementBike)
        ? _selectedReplacementBike
        : (availableBikes.isNotEmpty ? availableBikes.first.serialNumber : null);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: Colors.amber.shade50,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: AppTheme.warningAmber.withValues(alpha: 0.5))),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.info, color: AppTheme.warningAmber, size: 28),
                  const SizedBox(width: 14),
                  Expanded(child: Text(tr('defectNotice'), style: const TextStyle(color: AppTheme.textDark, fontSize: 13, fontWeight: FontWeight.w500))),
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
                  const Text('Vélo en cours (défectueux)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    key: ValueKey('defective-$safeDefective'),
                    initialValue: safeDefective,
                    items: uniqueBikes
                        .map((b) => DropdownMenuItem(
                              key: ValueKey('def-item-${b.serialNumber}'),
                              value: b.serialNumber,
                              child: Text('${b.serialNumber} - ${b.type} (${b.color})'),
                            ))
                        .toList(),
                    onChanged: (val) { if (val != null) setState(() => _selectedDefectiveBike = val); },
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.error_outline)),
                  ),
                  const SizedBox(height: 20),
                  Text(tr('defectDescription'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextField(controller: _diagnosticController, maxLines: 2, decoration: const InputDecoration(hintText: 'Précisez la panne constatée...', prefixIcon: Icon(Icons.description))),
                  const SizedBox(height: 20),
                  Text(tr('chooseReplacement'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    key: ValueKey('replacement-$safeReplacement'),
                    initialValue: safeReplacement,
                    items: availableBikes
                        .map((b) => DropdownMenuItem(
                              key: ValueKey('rep-item-${b.serialNumber}'),
                              value: b.serialNumber,
                              child: Text('${b.serialNumber} (${b.type} - ${b.color})'),
                            ))
                        .toList(),
                    onChanged: (val) { if (val != null) setState(() => _selectedReplacementBike = val); },
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.sync)),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 16)),
                      onPressed: () {
                        final diagErr = Validators.validateRequired(_diagnosticController.text, "La description de la panne");
                        if (diagErr != null) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(diagErr)));
                          return;
                        }
                        if (safeDefective == null || safeReplacement == null) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez sélectionner les vélos.')));
                          return;
                        }

                        final stationId = data.stations.isNotEmpty ? data.stations.first.id : '';
                        data.returnDefectiveBikeAndExchange(
                          defectiveBikeSerial: safeDefective,
                          replacementBikeSerial: safeReplacement,
                          stationId: stationId,
                          diagnostic: _diagnosticController.text.trim(),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: AppTheme.successGreen, content: Text(tr('defectReported'))));
                      },
                      icon: const Icon(Icons.lock_open),
                      label: const Text('Restituer et Déverrouiller le nouveau vélo', style: TextStyle(fontSize: 15)),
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
}
