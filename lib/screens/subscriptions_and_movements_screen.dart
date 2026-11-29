import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_translations.dart';
import '../models/app_models.dart';
import '../services/auth_service.dart';
import '../services/data_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_shell.dart';

class SubscriptionsAndMovementsScreen extends StatefulWidget {
  const SubscriptionsAndMovementsScreen({super.key});

  @override
  State<SubscriptionsAndMovementsScreen> createState() => _SubscriptionsAndMovementsScreenState();
}

class _SubscriptionsAndMovementsScreenState extends State<SubscriptionsAndMovementsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isAdminMode = false;
  final _subFormKey = GlobalKey<FormState>();

  final _nameController = TextEditingController(text: 'Khadija Jaraya');
  final _cinController = TextEditingController(text: '08123456');
  final _emailController = TextEditingController(text: 'khadija.j@email.tn');
  final _phoneController = TextEditingController(text: '+216 29 888 777');
  final _pinController = TextEditingController(text: '1234');
  String _formula = 'Mensuel - 35 DT';

  String? _selectedFilterStation;

  @override
  void initState() {
    super.initState();
    _isAdminMode = context.read<AuthService>().activeUserRole == UserRole.admin;
    _tabController = TabController(length: _isAdminMode ? 3 : 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _cinController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.watch<LocalizationService>().tr;
    final data = VeloSfDataService.instance;
    final isAdmin = context.watch<AuthService>().activeUserRole == UserRole.admin;
    if (isAdmin != _isAdminMode) {
      _isAdminMode = isAdmin;
      _tabController.dispose();
      _tabController = TabController(length: isAdmin ? 3 : 2, vsync: this);
    }

    return AppShell(
      activeRoute: '/subscriptions',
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
                if (isAdmin)
                  Tab(icon: const Icon(Icons.how_to_reg), text: tr('navSubscriptions')),
                Tab(icon: const Icon(Icons.post_add), text: tr('subRequestTitle')),
                Tab(icon: const Icon(Icons.history_toggle_off), text: tr('navMovements')),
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
                    if (isAdmin)
                      _buildApplicationsListTab(context, tr, data),
                    _buildSubmitApplicationTab(context, tr, data),
                    _buildMovementsTab(context, tr, data),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicationsListTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: data.subscriptions.length,
      itemBuilder: (context, index) {
        final sub = data.subscriptions[index];

        Color statusColor;
        if (sub.status == SubscriptionStatus.acceptee) {
          statusColor = AppTheme.successGreen;
        } else if (sub.status == SubscriptionStatus.refusee) {
          statusColor = AppTheme.errorRed;
        } else {
          statusColor = AppTheme.secondaryOrange;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(
                  child: Text(sub.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    sub.status == SubscriptionStatus.enAttente ? tr('requestPending') : sub.status == SubscriptionStatus.acceptee ? tr('requestApproved') : tr('requestRejected'),
                    style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text('CIN: ${sub.cin} • Formule: ${sub.formula}', style: const TextStyle(color: AppTheme.textDark)),
              Text('E-mail: ${sub.email} • Tél: ${sub.phone}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              if (sub.generatedCardNumber != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppTheme.primaryBlue.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.3))),
                  child: Row(children: [
                    const Icon(Icons.credit_card, color: AppTheme.primaryBlue, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('${tr('cardGeneratedNotice')}${sub.generatedCardNumber}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryBlue)),
                    ),
                  ]),
                ),
              ],
              if (sub.status == SubscriptionStatus.enAttente) ...[
                const Divider(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: AppTheme.errorRed),
                        onPressed: () => data.processSubscriptionApplication(sub.id, false),
                        child: Text(tr('rejectRequest')),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen),
                        onPressed: () => data.processSubscriptionApplication(sub.id, true),
                        icon: const Icon(Icons.check, size: 18),
                        label: Text(tr('acceptAndGenerateCard')),
                      ),
                    ],
                  ),
                ),
              ],
            ]),
          ),
        );
      },
    );
  }

  Widget _buildSubmitApplicationTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Card(
          color: AppTheme.primaryBlue,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppTheme.accentOrange, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.directions_bike, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('subRequestTitle'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(tr('subFormSubtitle'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _subFormKey,
              child: Column(children: [
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(labelText: tr('fullName'), prefixIcon: const Icon(Icons.person)),
                  validator: (v) => Validators.validateRequired(v, tr('fullName')),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _cinController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: tr('cin'), prefixIcon: const Icon(Icons.badge)),
                  validator: Validators.validateCIN,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: tr('email'), prefixIcon: const Icon(Icons.email)),
                  validator: Validators.validateEmail,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: tr('phone'), prefixIcon: const Icon(Icons.phone)),
                  validator: Validators.validatePhone,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _formula,
                  decoration: InputDecoration(labelText: tr('formula'), prefixIcon: const Icon(Icons.card_membership)),
                  items: ['Mensuel - 35 DT', 'Annuel - 320 DT', 'Pass Journalier - 4 DT'].map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                  onChanged: (val) { if (val != null) setState(() => _formula = val); },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _pinController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(labelText: tr('secretPin'), prefixIcon: const Icon(Icons.lock_outline)),
                  validator: Validators.validatePin,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
                    onPressed: () {
                      if (!_subFormKey.currentState!.validate()) return;
                      data.submitSubscriptionApplication(fullName: _nameController.text.trim(), cin: _cinController.text.trim(), email: _emailController.text.trim(), phone: _phoneController.text.trim(), formula: _formula, desiredPin: _pinController.text.trim());
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: AppTheme.successGreen, content: Text("Demande d'abonnement transmise avec succès !")));
                      _tabController.animateTo(0);
                    },
                    icon: const Icon(Icons.send),
                    label: Text(tr('submitRequest'), style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildMovementsTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    final filtered = _selectedFilterStation == null ? data.movements : data.movements.where((m) => m.stationId == _selectedFilterStation).toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedFilterStation,
              decoration: InputDecoration(labelText: tr('selectStation'), prefixIcon: const Icon(Icons.filter_alt)),
              items: [
                DropdownMenuItem<String?>(value: null, child: Text(tr('all'))),
                ...data.stations.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.name))),
              ],
              onChanged: (val) => setState(() => _selectedFilterStation = val),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.builder(
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final mov = filtered[index];
              final stationMatches = data.stations.where((s) => s.id == mov.stationId);
              final stationName = stationMatches.isNotEmpty ? stationMatches.first.name : mov.stationId;
              final isDeparture = mov.type.contains('Départ');

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isDeparture ? AppTheme.accentOrange.withValues(alpha: 0.15) : AppTheme.successGreen.withValues(alpha: 0.15),
                    child: Icon(isDeparture ? Icons.call_made : Icons.call_received, color: isDeparture ? AppTheme.accentOrange : AppTheme.successGreen),
                  ),
                  title: Text('Vélo #${mov.bikeSerialNumber} - ${mov.type}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Station: $stationName\nUsager: ${mov.userIdentifier} (${mov.userType}) • ${mov.durationMinutes} min'),
                  trailing: Text('${mov.timestamp.hour.toString().padLeft(2, '0')}:${mov.timestamp.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.royalBlue)),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
