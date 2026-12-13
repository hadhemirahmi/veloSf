import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_models.dart';
import '../services/data_service.dart';
import '../services/auth_service.dart';
import '../services/jwt_service.dart';
import '../theme/app_theme.dart';
import '../l10n/app_translations.dart';
import '../utils/validators.dart';
import '../widgets/app_shell.dart';

class RentalScreen extends StatefulWidget {
  final int? initialTabIndex;
  const RentalScreen({super.key, this.initialTabIndex});

  @override
  State<RentalScreen> createState() => _RentalScreenState();
}

class _RentalScreenState extends State<RentalScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    final role = context.read<AuthService>().activeUserRole;
    final defaultIndex = widget.initialTabIndex ?? (role == UserRole.occasional ? 1 : 0);
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: defaultIndex.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      activeRoute: '/rental',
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
              indicatorWeight: 3.5,
              labelColor: AppTheme.primaryBlue,
              unselectedLabelColor: const Color(0xFF64748B),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              tabs: [
                Tab(
                  icon: const Icon(Icons.badge_outlined),
                  text: LocalizationService.instance.tr('rentalSubscriberTab'),
                ),
                Tab(
                  icon: const Icon(Icons.confirmation_number_outlined),
                  text: LocalizationService.instance.tr('rentalOccasionalTab'),
                ),
                Tab(
                  icon: const Icon(Icons.near_me_outlined),
                  text: LocalizationService.instance.tr('rentalDepositTab'),
                ),
                Tab(
                  icon: const Icon(Icons.history),
                  text: context.watch<LocalizationService>().tr('rentalHistoryTab'),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _AbonneRentalTab(),
                _OccasionnelRentalTab(),
                _DepotVeloTab(),
                _HistoriqueLocationsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 1 : LOCATION ABONNÉ (US 7)
// ============================================================================
class _AbonneRentalTab extends StatefulWidget {
  const _AbonneRentalTab();

  @override
  State<_AbonneRentalTab> createState() => _AbonneRentalTabState();
}

class _AbonneRentalTabState extends State<_AbonneRentalTab> {
  final _formKey = GlobalKey<FormState>();
  final _carteController = TextEditingController();
  final _pinController = TextEditingController();
  final _durationController = TextEditingController(text: "2");

  String? _selectedStationId;
  String? _selectedBikeSerial;
  bool _isUnlocked = false;
  LocationModel? _activeLocation;
  String? _jwtRole;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initAuthData();
    });
  }

  void _initAuthData() {
    final auth = context.read<AuthService>();
    final payload = JwtService.instance.getActivePayload();
    if (payload != null) {
      _jwtRole = payload.role;
      if (payload.cardNumber != null && payload.cardNumber!.isNotEmpty) {
        _carteController.text = payload.cardNumber!;
      }
    } else if (auth.currentUser != null && auth.currentUser!.numeroCarte.isNotEmpty) {
      _carteController.text = auth.currentUser!.numeroCarte;
    } else {
      _carteController.text = "VS-2026-0481"; // Valeur d'exemple ISET Sfax
    }
    _pinController.text = "1234";

    final data = context.read<VeloSfDataService>();
    if (data.stations.isEmpty && !data.isLoadingStations) {
      data.loadFromFirestore();
    }
    if (data.stations.isNotEmpty) {
      _selectedStationId = data.stations.first.id;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _carteController.dispose();
    _pinController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _handleRental() async {
    if (!_formKey.currentState!.validate()) return;
    final data = context.read<VeloSfDataService>();
    final stationId = _selectedStationId ?? (data.stations.isNotEmpty ? data.stations.first.id : null);
    if (stationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez sélectionner une station de départ")),
      );
      return;
    }
    if (_selectedBikeSerial == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez choisir un vélo disponible dans la liste")),
      );
      return;
    }

    final duration = int.tryParse(_durationController.text.trim()) ?? 2;

    final location = await data.louerVeloAbonne(
      veloSerialNumber: _selectedBikeSerial!,
      stationDepartId: stationId,
      userIdentifier: _carteController.text.trim(),
      dureeHeures: duration,
    );

    if (location != null) {
      setState(() {
        _isUnlocked = true;
        _activeLocation = location;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.successGreen,
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Vélo ${_selectedBikeSerial!} déverrouillé avec succès ! Borne libérée.",
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<VeloSfDataService>();
    final role = context.watch<AuthService>().activeUserRole;
    final canUseSubscriberRental = role == UserRole.subscriber || role == UserRole.admin;
    final tr = context.watch<LocalizationService>().tr;
    final safeStationId = data.stations.any((s) => s.id == _selectedStationId)
        ? _selectedStationId
        : (data.stations.isNotEmpty ? data.stations.first.id : null);
    final availableBikes = data.getAvailableBikesForStation(safeStationId);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header card
            _buildInfoCard(
              title: tr('rentalAbonneTitle'),
              subtitle: tr('rentalAbonneSub'),
              icon: Icons.lock_open_rounded,
              color: AppTheme.primaryBlue,
            ),
            const SizedBox(height: 16),
            if (!canUseSubscriberRental) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.orangeTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accentOrange),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lock_outline, color: AppTheme.accentOrange),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Réservé aux Utilisateurs Abonnés (Abonnement longue durée)',
                            style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Un utilisateur devient Abonné uniquement après avoir passé un abonnement longue durée (Mensuel ou Annuel). Utilisez l\'onglet Occasionnel ou souscrivez un abonnement.',
                      style: TextStyle(fontSize: 12.5, color: AppTheme.textDark),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryBlue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pushReplacementNamed(context, '/subscriptions'),
                      icon: const Icon(Icons.card_membership_outlined, size: 18),
                      label: const Text('Passer un abonnement longue durée'),
                    ),
                  ],
                ),
              ),
            ],

            // Token JWT Status banner
            if (JwtService.instance.getActiveToken() != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user, color: Colors.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Session Authentifiée par Jeton JWT Sécurisé",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            "Rôle : ${_jwtRole ?? 'Client Abonné'} | Jeton actif vérifié",
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Rental form
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('subscriberIds'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _carteController,
                      decoration: InputDecoration(
                        labelText: tr('cardNumber'),
                        prefixIcon: const Icon(Icons.credit_card),
                        hintText: "ex: VS-2026-0481",
                        border: const OutlineInputBorder(),
                      ),
                      validator: Validators.validateCardNumber,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: tr('pinCode'),
                        prefixIcon: const Icon(Icons.password),
                        hintText: "••••",
                        border: const OutlineInputBorder(),
                      ),
                      validator: Validators.validatePin,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: tr('estimatedDuration'),
                        prefixIcon: const Icon(Icons.timer_outlined),
                        suffixText: tr('hoursUnit'),
                        border: const OutlineInputBorder(),
                      ),
                      validator: Validators.validateRentalDuration,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    Text(
                      tr('stationBikeChoice'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: safeStationId,
                      decoration: InputDecoration(
                        labelText: tr('departStation'),
                        prefixIcon: const Icon(Icons.storefront_outlined),
                        border: const OutlineInputBorder(),
                      ),
                      items: data.stations.map((s) {
                        return DropdownMenuItem<String>(
                          value: s.id,
                          child: Text(
                            "${s.name} (${s.currentBikes} dispo)",
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedStationId = val;
                          _selectedBikeSerial = null;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    Text(
                      "${tr('availableBikesAtStation')} (${availableBikes.length}) :",
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    if (availableBikes.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: Colors.amber),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tr('noBikeAvailable'),
                                style: const TextStyle(fontSize: 12, color: Colors.black87),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: availableBikes.map((b) {
                          final isSelected = _selectedBikeSerial == b.serialNumber;
                          return ChoiceChip(
                            label: Text("${b.serialNumber} (${b.type})"),
                            selected: isSelected,
                            selectedColor: AppTheme.accentOrange,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            avatar: Icon(
                              Icons.pedal_bike,
                              size: 18,
                              color: isSelected ? Colors.white : AppTheme.primaryBlue,
                            ),
                            onSelected: (selected) {
                              setState(() {
                                _selectedBikeSerial = selected ? b.serialNumber : null;
                              });
                            },
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 20),

                    // Submit button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentOrange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.lock_open),
                        label: Text(
                          tr('unlockAndRent'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        onPressed: canUseSubscriberRental ? _handleRental : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_isUnlocked && _activeLocation != null) ...[
              const SizedBox(height: 16),
              _buildSuccessBadge(
                title: _activeLocation!.isEnCours
                    ? "Location Active Confirmée"
                    : "Location Terminée (Vélo restitué)",
                details: [
                  "Vélo : ${_activeLocation!.veloSerialNumber}",
                  "Station : ${data.stations.where((s) => s.id == _activeLocation!.stationDepartId).map((s) => s.name).firstOrNull ?? _activeLocation!.stationDepartId}",
                  "Heure de début : ${_formatTime(_activeLocation!.dateHeureDebut)}",
                  if (_activeLocation!.dateHeureFin != null)
                    "Heure de fin : ${_formatTime(_activeLocation!.dateHeureFin!)}",
                  _activeLocation!.isEnCours
                      ? "Statut : EN COURS (Frais inclus dans l'abonnement annuel)"
                      : "Statut : TERMINÉE",
                ],
              ),
              if (_activeLocation!.isEnCours) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: Text(
                      tr('returnBikeBtn'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () => _showReturnBikeDialog(context, _activeLocation!, data),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// TAB 2 : USAGER OCCASIONNEL (US 8, 9, 10)
// ============================================================================
class _OccasionnelRentalTab extends StatefulWidget {
  const _OccasionnelRentalTab();

  @override
  State<_OccasionnelRentalTab> createState() => _OccasionnelRentalTabState();
}

class _OccasionnelRentalTabState extends State<_OccasionnelRentalTab> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _cinController = TextEditingController();
  final _phoneController = TextEditingController();
  final _durationController = TextEditingController(text: "3");

  String? _stationDepartId;
  String? _stationDestId;
  String? _selectedBikeSerial;
  String _modePaiement = "Carte Bancaire";

  bool _isProcessing = false;
  LocationModel? _completedRental;

  // Pricing constants (Spécification VELOSF Sprint 2)
  static const double _tauxHoraire = 4.0; // 4 DT par heure
  static const double _cautionGarantie = 50.0; // 50 DT de garantie

  double get _fraisExploitation {
    final h = int.tryParse(_durationController.text.trim()) ?? 1;
    return h * _tauxHoraire;
  }

  double get _montantTotal => _fraisExploitation + _cautionGarantie;

  @override
  void initState() {
    super.initState();
    final data = context.read<VeloSfDataService>();
    if (data.stations.isNotEmpty) {
      _stationDepartId = data.stations.first.id;
      _stationDestId = data.stations.length >= 2 ? data.stations[1].id : data.stations.first.id;
    }
    _nomController.text = "Ben Salem";
    _prenomController.text = "Mohamed";
    _cinController.text = "09876543";
    _phoneController.text = "98234567";
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _cinController.dispose();
    _phoneController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _handlePaymentAndUnlock() async {
    if (!_formKey.currentState!.validate()) return;
    final data = context.read<VeloSfDataService>();
    final departId = _stationDepartId ?? (data.stations.isNotEmpty ? data.stations.first.id : null);
    final destId = _stationDestId ??
        (data.stations.length >= 2
            ? data.stations[1].id
            : (data.stations.isNotEmpty ? data.stations.first.id : null));
    if (departId == null || destId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez sélectionner les stations de départ et d'arrivée")),
      );
      return;
    }
    if (_selectedBikeSerial == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez sélectionner un vélo disponible")),
      );
      return;
    }

    setState(() => _isProcessing = true);

    // Simulation de traitement sécurisé de transaction bancaire
    await Future.delayed(const Duration(milliseconds: 600));

    if (!mounted) return;
    final duration = int.tryParse(_durationController.text.trim()) ?? 1;

    final location = await data.louerVeloOccasionnel(
      nom: _nomController.text.trim(),
      prenom: _prenomController.text.trim(),
      pieceIdentite: _cinController.text.trim(),
      telephone: _phoneController.text.trim(),
      stationDepartId: departId,
      stationDestinationId: destId,
      dureeHeures: duration,
      veloSerialNumber: _selectedBikeSerial!,
      modePaiement: _modePaiement,
    );

    setState(() {
      _isProcessing = false;
      _completedRental = location;
    });

    if (mounted && location != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text(
            "Paiement validé (${_montantTotal.toStringAsFixed(1)} DT) ! Carte attribuée : ${location.carteCourteDuree}",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<VeloSfDataService>();
    final role = context.watch<AuthService>().activeUserRole;
    final canUseOccasionalPass = role == UserRole.occasional || role == UserRole.admin;
    final tr = context.watch<LocalizationService>().tr;
    final safeStationDepart = data.stations.any((s) => s.id == _stationDepartId)
        ? _stationDepartId
        : (data.stations.isNotEmpty ? data.stations.first.id : null);
    final availableBikes = data.getAvailableBikesForStation(safeStationDepart);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInfoCard(
              title: tr('rentalOccTitle'),
              subtitle: tr('rentalOccSub'),
              icon: Icons.credit_score_outlined,
              color: AppTheme.royalBlue,
            ),
            const SizedBox(height: 16),
            if (!canUseOccasionalPass) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.blueTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.royalBlue),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline, color: AppTheme.royalBlue),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Réservé aux Utilisateurs Occasionnels (Pass Courte Durée)',
                            style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Vous avez un abonnement longue durée (Abonné). Utilisez l\'onglet « Abonné » sans caution de 50 DT, ou passez un abonnement courte durée dans Abonnements pour devenir Utilisateur Occasionnel.',
                      style: TextStyle(fontSize: 12.5, color: AppTheme.textDark),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.royalBlue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pushReplacementNamed(context, '/subscriptions'),
                      icon: const Icon(Icons.schedule, size: 18),
                      label: const Text('Passer un abonnement courte durée'),
                    ),
                  ],
                ),
              ),
            ],

            // Formulaire Identité (US 8)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.person_pin, color: AppTheme.primaryBlue),
                        SizedBox(width: 8),
                        Text(
                          "1. Informations d'Identité (US 8)",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _nomController,
                            decoration: const InputDecoration(
                              labelText: "Nom *",
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => Validators.validateRequired(v, "Le nom"),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _prenomController,
                            decoration: const InputDecoration(
                              labelText: "Prénom *",
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => Validators.validateRequired(v, "Le prénom"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _cinController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Pièce d'identité (CIN - 8 chiffres) *",
                        prefixIcon: Icon(Icons.credit_card_outlined),
                        hintText: "08765432",
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.validateCIN,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: "Numéro de téléphone *",
                        prefixIcon: Icon(Icons.phone_outlined),
                        hintText: "98123456",
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.validatePhone,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Itinéraire & Vélo
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.directions_bike, color: AppTheme.primaryBlue),
                        SizedBox(width: 8),
                        Text(
                          "2. Trajet & Vélo Souhaité",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: safeStationDepart,
                      decoration: const InputDecoration(
                        labelText: "Station de départ *",
                        prefixIcon: Icon(Icons.flight_takeoff),
                        border: OutlineInputBorder(),
                      ),
                      items: data.stations.map((s) {
                        return DropdownMenuItem(
                          value: s.id,
                          child: Text("${s.name} (${s.currentBikes} vélos)", overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _stationDepartId = val;
                          _selectedBikeSerial = null;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: data.stations.any((s) => s.id == _stationDestId)
                          ? _stationDestId
                          : (data.stations.length >= 2
                              ? data.stations[1].id
                              : (data.stations.isNotEmpty ? data.stations.first.id : null)),
                      decoration: const InputDecoration(
                        labelText: "Station de destination prévue *",
                        prefixIcon: Icon(Icons.flight_land),
                        border: OutlineInputBorder(),
                      ),
                      items: data.stations.map((s) {
                        return DropdownMenuItem(
                          value: s.id,
                          child: Text("${s.name} (${s.availableSlots} bornes libres)", overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _stationDestId = val),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Durée prévue de la location (heures) *",
                        prefixIcon: Icon(Icons.schedule),
                        suffixText: "heures",
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.validateRentalDuration,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      "Sélection du vélo (${availableBikes.length} disponibles) :",
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    if (availableBikes.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.amber.shade200),
                        ),
                        child: const Text("Aucun vélo disponible à la station de départ sélectionnée."),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: availableBikes.map((b) {
                          final isSelected = _selectedBikeSerial == b.serialNumber;
                          return ChoiceChip(
                            label: Text("${b.serialNumber} (${b.type})"),
                            selected: isSelected,
                            selectedColor: AppTheme.accentOrange,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (selected) {
                              setState(() {
                                _selectedBikeSerial = selected ? b.serialNumber : null;
                              });
                            },
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Facturation & Paiement (US 9)
            Card(
              color: Colors.blue.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.blue.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.payment, color: AppTheme.royalBlue),
                        SizedBox(width: 8),
                        Text(
                          "3. Facturation & Garantie (US 9)",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.royalBlue),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildPriceRow(
                      label: "Frais d'exploitation (${_durationController.text}h × 4.0 DT) :",
                      amount: "${_fraisExploitation.toStringAsFixed(1)} DT",
                    ),
                    const SizedBox(height: 6),
                    _buildPriceRow(
                      label: "Garantie de sécurité (Caution remboursable) :",
                      amount: "${_cautionGarantie.toStringAsFixed(1)} DT",
                      isDeposit: true,
                    ),
                    const Divider(height: 20),
                    _buildPriceRow(
                      label: "MONTANT TOTAL À RÉGLER :",
                      amount: "${_montantTotal.toStringAsFixed(1)} DT",
                      isTotal: true,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _modePaiement,
                      decoration: const InputDecoration(
                        labelText: "Mode de règlement",
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: "Carte Bancaire", child: Text("Carte Bancaire (CIB / Visa / Mastercard)")),
                        DropdownMenuItem(value: "Paiement Mobile", child: Text("Paiement Mobile (D17 / Flouci)")),
                        DropdownMenuItem(value: "Borne Espèces", child: Text("Espèces à la Borne Municipale")),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _modePaiement = val);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Action Button (US 10)
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.royalBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _isProcessing
                      ? "Paiement en cours..."
                      : "Payer ${_montantTotal.toStringAsFixed(1)} DT & Déverrouiller (US 10)",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                onPressed: (_isProcessing || !canUseOccasionalPass) ? null : _handlePaymentAndUnlock,
              ),
            ),

            if (_completedRental != null) ...[
              const SizedBox(height: 16),
              _buildSuccessBadge(
                title: _completedRental!.isEnCours
                    ? "Location Occasionnelle Activée avec Succès"
                    : "Location Occasionnelle Terminée (Vélo restitué)",
                details: [
                  "Carte Courte Durée : ${_completedRental!.carteCourteDuree ?? 'Attribuée'}",
                  "Vélo : ${_completedRental!.veloSerialNumber} (${_completedRental!.isEnCours ? 'Borne déverrouillée' : 'Restitué'})",
                  "Frais réglés : ${_completedRental!.fraisExploitation.toStringAsFixed(1)} DT",
                  "Garantie : ${_completedRental!.garantie.toStringAsFixed(1)} DT (${_completedRental!.isEnCours ? 'Remboursée à la restitution - US 12' : 'Remboursée'})",
                ],
              ),
              if (_completedRental!.isEnCours) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: Text(
                      tr('returnBikeBtn'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () => _showReturnBikeDialog(context, _completedRental!, data),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow({
    required String label,
    required String amount,
    bool isDeposit = false,
    bool isTotal = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 14 : 13,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              color: isTotal ? AppTheme.royalBlue : Colors.black87,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          amount,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: FontWeight.bold,
            color: isDeposit
                ? AppTheme.accentOrange
                : (isTotal ? AppTheme.royalBlue : Colors.black87),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// TAB 3 : DÉPÔT DU VÉLO & RECOMMANDATION STATION PROCHE (US 11)
// ============================================================================
class _DepotVeloTab extends StatefulWidget {
  const _DepotVeloTab();

  @override
  State<_DepotVeloTab> createState() => _DepotVeloTabState();
}

class _DepotVeloTabState extends State<_DepotVeloTab> {
  // Coordonnées géographiques de simulation dans la métropole de Sfax
  double _userLat = 34.7405; // Gare Centrale / Centre-ville de Sfax
  double _userLng = 10.7602;

  String? _selectedLocationId;
  String? _targetStationId;
  bool _isDeposited = false;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<VeloSfDataService>();

    // Locations actives
    final activeLocations = data.locations.where((l) => l.isEnCours).toList();

    // Recommandation automatique des stations les plus proches avec places libres (Haversine)
    final recommendedStations = data.stationsLesPlusProches(
      targetLat: _userLat,
      targetLng: _userLng,
      onlyWithAvailableSlot: true,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInfoCard(
            title: "US 11 : Restitution & Dépôt du Vélo (Abonné)",
            subtitle: "Calcul géodésique (Haversine) de la station la plus proche disposant de bornes libres pour clôturer la location.",
            icon: Icons.pin_drop_outlined,
            color: AppTheme.secondaryOrange,
          ),
          const SizedBox(height: 16),

          // Simulateur GPS
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.my_location, color: AppTheme.accentOrange),
                      SizedBox(width: 8),
                      Text(
                        "Géolocalisation Actuelle (Sfax)",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Coordonnées GPS : ${_userLat.toStringAsFixed(4)} N, ${_userLng.toStringAsFixed(4)} E",
                    style: TextStyle(color: Colors.blueGrey.shade700, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.location_city, size: 16),
                        label: const Text("Centre-Ville (Gare)"),
                        onPressed: () {
                          setState(() {
                            _userLat = 34.7405;
                            _userLng = 10.7602;
                          });
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.school, size: 16),
                        label: const Text("Sakiet Ezzit (Technopôle)"),
                        onPressed: () {
                          setState(() {
                            _userLat = 34.8012;
                            _userLng = 10.7715;
                          });
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.local_hospital, size: 16),
                        label: const Text("CHU Habib Bourguiba"),
                        onPressed: () {
                          setState(() {
                            _userLat = 34.7450;
                            _userLng = 10.7480;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Sélection de la location active
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Sélectionnez la location en cours à restituer :",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  if (activeLocations.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text("Aucune location en cours pour le moment."),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: _selectedLocationId ?? (activeLocations.isNotEmpty ? activeLocations.first.id : null),
                      decoration: const InputDecoration(
                        labelText: "Location active",
                        border: OutlineInputBorder(),
                      ),
                      items: activeLocations.map((l) {
                        return DropdownMenuItem(
                          value: l.id,
                          child: Text(
                            "${l.id} - Vélo ${l.veloSerialNumber} (${l.userType} : ${l.userIdentifier})",
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedLocationId = val),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Stations recommandées les plus proches (US 11)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          "Stations avec bornes libres",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.accentOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "${recommendedStations.length} disponibles",
                          style: const TextStyle(
                            color: AppTheme.accentOrange,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...recommendedStations.map((station) {
                    final dist = station.distanceTo(_userLat, _userLng);
                    final isSelected = _targetStationId == station.id;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.orange.shade50 : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? AppTheme.accentOrange : Colors.grey.shade300,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isSelected ? AppTheme.accentOrange : AppTheme.primaryBlue,
                          child: const Icon(Icons.ev_station, color: Colors.white, size: 20),
                        ),
                        title: Text(
                          station.name,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          "${station.address}\nDistance : ${dist < 1 ? '${(dist * 1000).round()} m' : '${dist.toStringAsFixed(2)} km'} | Bornes libres : ${station.availableSlots}/${station.capacity}",
                          style: const TextStyle(fontSize: 12),
                        ),
                        isThreeLine: true,
                        trailing: Radio<String>(
                          value: station.id,
                          groupValue: _targetStationId,
                          onChanged: (val) {
                            setState(() => _targetStationId = val);
                          },
                        ),
                        onTap: () {
                          setState(() => _targetStationId = station.id);
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.lock),
                      label: const Text(
                        "Enclencher dans la borne & Clôturer la location",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      onPressed: activeLocations.isEmpty
                          ? null
                          : () async {
                              final locId = _selectedLocationId ?? activeLocations.first.id;
                              final stId = _targetStationId ?? (recommendedStations.isNotEmpty ? recommendedStations.first.id : null);

                              if (stId == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Veuillez sélectionner une station d'arrivée")),
                                );
                                return;
                              }

                              final success = await data.deposerVeloAbonne(
                                locationId: locId,
                                stationArriveeId: stId,
                              );

                              if (success && context.mounted) {
                                setState(() {
                                  _isDeposited = true;
                                  _selectedLocationId = null;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: AppTheme.successGreen,
                                    content: Text("Vélo restitué avec succès à la borne. Location terminée !"),
                                  ),
                                );
                              }
                            },
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_isDeposited) ...[
            const SizedBox(height: 16),
            _buildSuccessBadge(
              title: "Restitution Confirmée (US 11)",
              details: const [
                "Le vélo a été verrouillé dans la borne d'attache.",
                "La location a été clôturée avec succès.",
                "Le mouvement d'arrivée a été consigné dans l'historique.",
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================================
// HELPER WIDGETS
// ============================================================================

Widget _buildInfoCard({
  required String title,
  required String subtitle,
  required IconData icon,
  required Color color,
}) {
  return Card(
    color: color.withValues(alpha: 0.08),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: color.withValues(alpha: 0.3)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color,
            radius: 20,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.blueGrey.shade800, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildSuccessBadge({
  required String title,
  required List<String> details,
}) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.green.shade50,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.green.shade300),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 15),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...details.map((d) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text("• $d", style: TextStyle(color: Colors.green.shade900, fontSize: 13)),
          );
        }),
      ],
    ),
  );
}

String _formatTime(DateTime dt) {
  return "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
}

String _formatDateTime(DateTime dt) {
  final day = dt.day.toString().padLeft(2, '0');
  final month = dt.month.toString().padLeft(2, '0');
  return "$day/$month/${dt.year} ${_formatTime(dt)}";
}

/// Boîte de dialogue partagée pour rendre un vélo et clôturer une location en cours.
Future<void> _showReturnBikeDialog(
  BuildContext context,
  LocationModel location,
  VeloSfDataService data,
) async {
  final tr = LocalizationService.instance.tr;
  final availableStations = data.stations.where((s) => s.hasAvailableSlot).toList();
  if (availableStations.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.red,
        content: Text(tr('noFreeDockError')),
      ),
    );
    return;
  }

  String selectedStationId = availableStations.any((s) => s.id == location.stationDepartId)
      ? location.stationDepartId
      : availableStations.first.id;

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.assignment_return_outlined, color: AppTheme.successGreen),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('returnDialogTitle'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${location.veloSerialNumber} (${location.userType})",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedStationId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr('arrivalStation'),
                    prefixIcon: const Icon(Icons.ev_station),
                    border: const OutlineInputBorder(),
                  ),
                  items: availableStations.map((s) {
                    return DropdownMenuItem(
                      value: s.id,
                      child: Text(
                        "${s.name} (${s.availableSlots} ${tr('freeSlots')})",
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedStationId = val);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(tr('cancel')),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successGreen,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.check),
                label: Text(tr('confirmReturnBtn')),
                onPressed: () async {
                  final ok = await data.deposerVeloAbonne(
                    locationId: location.id,
                    stationArriveeId: selectedStationId,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: ok ? AppTheme.successGreen : Colors.red,
                        content: Text(
                          ok ? tr('bikeReturnedSuccess') : tr('bikeReturnedError'),
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          );
        },
      );
    },
  );
}

// ============================================================================
// TAB 4 : HISTORIQUE DES LOCATIONS & RESTITUTION DIRECTE
// ============================================================================
class _HistoriqueLocationsTab extends StatefulWidget {
  const _HistoriqueLocationsTab();

  @override
  State<_HistoriqueLocationsTab> createState() => _HistoriqueLocationsTabState();
}

class _HistoriqueLocationsTabState extends State<_HistoriqueLocationsTab> {
  String _filter = 'Toutes'; // 'Toutes', 'En cours', 'Terminées'

  @override
  Widget build(BuildContext context) {
    final data = context.watch<VeloSfDataService>();
    final tr = context.watch<LocalizationService>().tr;
    final allLocations = data.locations;
    final enCoursCount = allLocations.where((l) => l.isEnCours).length;
    final termineesCount = allLocations.where((l) => l.statut == LocationStatus.terminee).length;

    final filtered = allLocations.where((l) {
      if (_filter == 'En cours') return l.isEnCours;
      if (_filter == 'Terminées') return l.statut == LocationStatus.terminee;
      return true;
    }).toList();

    String stationName(String? id) {
      if (id == null || id.isEmpty) return '—';
      return data.stations.where((s) => s.id == id).map((s) => s.name).firstOrNull ?? id;
    }

    final filterLabels = {
      'Toutes': tr('filterAll'),
      'En cours': tr('filterOngoing'),
      'Terminées': tr('filterCompleted'),
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInfoCard(
            title: tr('historyTitle'),
            subtitle: tr('historySub'),
            icon: Icons.history,
            color: AppTheme.primaryBlue,
          ),
          const SizedBox(height: 16),

          // Résumé rapide
          Row(
            children: [
              Expanded(
                child: _buildStatChip(
                  label: tr('ongoing'),
                  count: enCoursCount,
                  color: AppTheme.accentOrange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatChip(
                  label: tr('completed'),
                  count: termineesCount,
                  color: AppTheme.successGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatChip(
                  label: tr('totalLabel'),
                  count: allLocations.length,
                  color: AppTheme.primaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Filtres
          Wrap(
            spacing: 8,
            children: ['Toutes', 'En cours', 'Terminées'].map((f) {
              final selected = _filter == f;
              return ChoiceChip(
                label: Text(filterLabels[f] ?? f),
                selected: selected,
                selectedColor: AppTheme.primaryBlue,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (_) => setState(() => _filter = f),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                children: [
                  const Icon(Icons.directions_bike_outlined, size: 42, color: Colors.grey),
                  const SizedBox(height: 10),
                  Text(
                    tr('noRentalsFound'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('noRentalsHint'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                ],
              ),
            )
          else
            ...filtered.map((loc) {
              final isOngoing = loc.isEnCours;
              final durationMinutes = loc.dateHeureFin != null
                  ? loc.dateHeureFin!.difference(loc.dateHeureDebut).inMinutes
                  : DateTime.now().difference(loc.dateHeureDebut).inMinutes;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isOngoing ? AppTheme.accentOrange.withValues(alpha: 0.6) : Colors.grey.shade300,
                    width: isOngoing ? 1.5 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: isOngoing ? AppTheme.accentOrange : AppTheme.successGreen,
                            radius: 18,
                            child: Icon(
                              isOngoing ? Icons.pedal_bike : Icons.check_circle_outline,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Vélo ${loc.veloSerialNumber} • ${loc.userType}",
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                Text(
                                  "ID : ${loc.id} | Usager : ${loc.userIdentifier}",
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isOngoing
                                  ? AppTheme.accentOrange.withValues(alpha: 0.15)
                                  : Colors.green.shade50,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isOngoing ? tr('statusOngoing') : tr('statusCompleted'),
                              style: TextStyle(
                                color: isOngoing ? AppTheme.accentOrange : AppTheme.successGreen,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      Text(
                        "${tr('departLabel')} : ${stationName(loc.stationDepartId)}",
                        style: const TextStyle(fontSize: 13),
                      ),
                      if (loc.stationArriveeId != null)
                        Text(
                          "${tr('arrivalLabel')} : ${stationName(loc.stationArriveeId)}",
                          style: const TextStyle(fontSize: 13),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        "${tr('startLabel')} : ${_formatDateTime(loc.dateHeureDebut)}"
                        "${loc.dateHeureFin != null ? '  |  ${tr('endLabel')} : ${_formatDateTime(loc.dateHeureFin!)}' : ''}",
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                      Text(
                        "${tr('durationLabel')} : ${durationMinutes < 1 ? '< 1 min' : '$durationMinutes min'}"
                        "${loc.montantTotal > 0 ? '  |  ${loc.montantTotal.toStringAsFixed(1)} DT' : '  |  ${tr('subIncluded')}'}",
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                      if (isOngoing) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successGreen,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.assignment_return_outlined, size: 18),
                            label: Text(
                              tr('returnBikeBtn'),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            onPressed: () => _showReturnBikeDialog(context, loc, data),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildStatChip({
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
