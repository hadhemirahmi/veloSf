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
  final String? initialFormula;
  const SubscriptionsAndMovementsScreen({super.key, this.initialFormula});

  @override
  State<SubscriptionsAndMovementsScreen> createState() => _SubscriptionsAndMovementsScreenState();
}

class _SubscriptionsAndMovementsScreenState extends State<SubscriptionsAndMovementsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isAdminMode = false;
  final _subFormKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _cinController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController(text: '1234');
  late String _formula;

  String? _selectedApplicantUserId;
  String? _selectedFilterStation;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    if (user != null) {
      _selectedApplicantUserId = user.id;
      _nameController.text = '${user.prenom} ${user.nom}'.trim();
      _emailController.text = user.email;
      if (user.cin.trim().isNotEmpty) {
        _cinController.text = user.cin.trim();
      }
    }
    _formula = (widget.initialFormula != null &&
            SubscriptionPlans.allFormulas.contains(widget.initialFormula))
        ? widget.initialFormula!
        : SubscriptionPlans.longTermFormulas.first;
    _isAdminMode = auth.activeUserRole == UserRole.admin;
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
    if (data.subscriptions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.how_to_reg_outlined, size: 52, color: AppTheme.textMuted),
              SizedBox(height: 12),
              Text(
                'Aucune demande d\'abonnement pour le moment.',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: data.subscriptions.length,
      itemBuilder: (context, index) {
        final sub = data.subscriptions[index];
        final isShort = sub.isShortTerm;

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
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isShort ? AppTheme.successGreen : AppTheme.primaryBlue).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isShort
                      ? 'COURTE DURÉE → Statut Utilisateur Occasionnel'
                      : 'LONGUE DURÉE → Statut Utilisateur Abonné',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: isShort ? AppTheme.successGreen : AppTheme.primaryBlue,
                  ),
                ),
              ),
              const SizedBox(height: 8),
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
              const Divider(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: AppTheme.errorRed),
                      onPressed: () => _confirmDeleteSubscription(context, sub, data),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(tr('delete')),
                    ),
                    if (sub.status == SubscriptionStatus.enAttente) ...[
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: AppTheme.errorRed),
                        onPressed: () async {
                          await data.processSubscriptionApplication(sub.id, false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: AppTheme.warningAmber,
                                content: Text('Demande refusée.'),
                              ),
                            );
                          }
                        },
                        child: Text(tr('rejectRequest')),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen),
                        onPressed: () async {
                          final auth = context.read<AuthService>();
                          final updated = await data.processSubscriptionApplication(sub.id, true);
                          if (updated != null && updated.generatedCardNumber != null) {
                            await auth.applySubscriptionOutcome(
                              userId: updated.userId,
                              email: updated.email,
                              newRole: updated.targetRoleName,
                              newCardNumber: updated.generatedCardNumber!,
                            );
                          }
                          if (context.mounted && updated != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.successGreen,
                                content: Text(
                                  'Validé ! ${updated.fullName} est maintenant ${updated.targetRoleName} (${updated.generatedCardNumber}).',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.check, size: 18),
                        label: Text(tr('acceptAndGenerateCard')),
                      ),
                    ],
                  ],
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildSubmitApplicationTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    final auth = context.watch<AuthService>();
    final currentUser = auth.currentUser;
    final isShortSelected = SubscriptionPlans.isShortTermFormula(_formula);
    final safeFormula = SubscriptionPlans.allFormulas.contains(_formula)
        ? _formula
        : SubscriptionPlans.longTermFormulas.first;

    // Synchroniser automatiquement le nom et l'e-mail depuis l'utilisateur connecté (hors mode Admin)
    if (!_isAdminMode && currentUser != null) {
      final expectedName = '${currentUser.prenom} ${currentUser.nom}'.trim();
      if (_nameController.text != expectedName) {
        _nameController.text = expectedName;
      }
      if (_emailController.text != currentUser.email) {
        _emailController.text = currentUser.email;
      }
      if (currentUser.cin.trim().isNotEmpty && _cinController.text.trim().isEmpty) {
        _cinController.text = currentUser.cin.trim();
      }
    }

    final dbUsers = data.users;
    final selectedAdminApplicant = _isAdminMode && dbUsers.isNotEmpty
        ? dbUsers.firstWhere(
            (u) => u.id == _selectedApplicantUserId,
            orElse: () => dbUsers.first,
          )
        : null;
    if (_isAdminMode && selectedAdminApplicant != null) {
      final expectedName = '${selectedAdminApplicant.prenom} ${selectedAdminApplicant.nom}'.trim();
      _selectedApplicantUserId = selectedAdminApplicant.id;
      if (_nameController.text != expectedName) {
        _nameController.text = expectedName;
      }
      if (_emailController.text != selectedAdminApplicant.email) {
        _emailController.text = selectedAdminApplicant.email;
      }
      if (selectedAdminApplicant.cin.trim().isNotEmpty && _cinController.text.trim().isEmpty) {
        _cinController.text = selectedAdminApplicant.cin.trim();
      }
    }

    final mySubs = currentUser == null
        ? <SubscriptionApplicationModel>[]
        : data.subscriptions.where((s) {
            final matchId = s.userId != null && s.userId == currentUser.id;
            final matchEmail = currentUser.email.trim().isNotEmpty &&
                s.email.trim().toLowerCase() == currentUser.email.trim().toLowerCase();
            return matchId || matchEmail;
          }).toList();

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
                if (_isAdminMode) ...[
                  if (dbUsers.isEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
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
                              'Aucun utilisateur trouvé dans la base de données.',
                              style: TextStyle(fontSize: 12.5, color: AppTheme.errorRed, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedAdminApplicant?.id,
                      decoration: const InputDecoration(
                        labelText: 'Utilisateur existant (base de données) *',
                        prefixIcon: Icon(Icons.person_search),
                      ),
                      items: dbUsers.map((u) {
                        final label = '${u.prenom} ${u.nom}'.trim();
                        return DropdownMenuItem(
                          value: u.id,
                          child: Text(
                            label.isEmpty ? u.email : '$label (${u.email})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          final picked = dbUsers.firstWhere((u) => u.id == val);
                          setState(() {
                            _selectedApplicantUserId = val;
                            _nameController.text = '${picked.prenom} ${picked.nom}'.trim();
                            _emailController.text = picked.email;
                            _cinController.text = picked.cin;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
                TextFormField(
                  controller: _nameController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: '${tr('fullName')} (automatique)',
                    prefixIcon: const Icon(Icons.person),
                    suffixIcon: const Icon(Icons.lock_outline, size: 18),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                  ),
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
                  readOnly: true,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: '${tr('email')} (automatique)',
                    prefixIcon: const Icon(Icons.email),
                    suffixIcon: const Icon(Icons.lock_outline, size: 18),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                  ),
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
                  isExpanded: true,
                  initialValue: safeFormula,
                  decoration: InputDecoration(labelText: tr('formula'), prefixIcon: const Icon(Icons.card_membership)),
                  items: SubscriptionPlans.allFormulas.map((f) {
                    final short = SubscriptionPlans.isShortTermFormula(f);
                    return DropdownMenuItem(
                      value: f,
                      child: Text(
                        short ? '$f (Courte durée → Occasionnel)' : '$f (Longue durée → Abonné)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) { if (val != null) setState(() => _formula = val); },
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (isShortSelected ? AppTheme.successGreen : AppTheme.primaryBlue).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (isShortSelected ? AppTheme.successGreen : AppTheme.primaryBlue).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isShortSelected ? Icons.schedule : Icons.workspace_premium_outlined,
                        color: isShortSelected ? AppTheme.successGreen : AppTheme.primaryBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isShortSelected
                              ? 'Formule Courte Durée : après validation, vous aurez le rôle Utilisateur Occasionnel (carte CDD).'
                              : 'Formule Longue Durée : après validation, vous aurez le rôle Utilisateur Abonné (carte VS).',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textDark),
                        ),
                      ),
                    ],
                  ),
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
                    onPressed: (_isAdminMode && dbUsers.isEmpty)
                        ? null
                        : () {
                            if (!_subFormKey.currentState!.validate()) return;
                            data.submitSubscriptionApplication(
                              userId: _isAdminMode ? selectedAdminApplicant?.id : currentUser?.id,
                              fullName: _nameController.text.trim(),
                              cin: _cinController.text.trim(),
                              email: _emailController.text.trim(),
                              phone: _phoneController.text.trim(),
                              formula: safeFormula,
                              desiredPin: _pinController.text.trim(),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: AppTheme.successGreen,
                                content: Text("Demande transmise au Responsable pour validation !"),
                              ),
                            );
                            if (_isAdminMode) {
                              _tabController.animateTo(0);
                            }
                          },
                    icon: const Icon(Icons.send),
                    label: Text(tr('submitRequest'), style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ]),
            ),
          ),
        ),
        if (!_isAdminMode && mySubs.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text(
            'Mes demandes d\'abonnement',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue),
          ),
          const SizedBox(height: 10),
          ...mySubs.map((sub) {
            final color = sub.status == SubscriptionStatus.acceptee
                ? AppTheme.successGreen
                : (sub.status == SubscriptionStatus.refusee ? AppTheme.errorRed : AppTheme.secondaryOrange);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(
                  sub.isShortTerm ? Icons.schedule : Icons.card_membership,
                  color: color,
                ),
                title: Text(sub.formula, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  sub.generatedCardNumber != null
                      ? 'Statut : ${sub.targetRoleName} • Carte : ${sub.generatedCardNumber}'
                      : 'Rôle visé : ${sub.targetRoleName}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        sub.status == SubscriptionStatus.enAttente
                            ? tr('requestPending')
                            : (sub.status == SubscriptionStatus.acceptee ? tr('requestApproved') : tr('requestRejected')),
                        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11.5),
                      ),
                    ),
                    IconButton(
                      tooltip: tr('delete'),
                      icon: const Icon(Icons.delete_outline, color: AppTheme.errorRed, size: 20),
                      onPressed: () => _confirmDeleteSubscription(context, sub, data),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ]),
    );
  }

  Future<void> _confirmDeleteSubscription(
    BuildContext context,
    SubscriptionApplicationModel sub,
    VeloSfDataService data,
  ) async {
    final tr = LocalizationService.instance.tr;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la demande d\'abonnement ?'),
        content: Text(
          'Supprimer la demande de ${sub.fullName} (${sub.formula}) supprimera également automatiquement toutes ses locations associées.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deletedLocationsCount = await data.deleteSubscriptionApplication(sub.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text(
            'Demande supprimée ($deletedLocationsCount location(s) associée(s) supprimée(s)).',
          ),
        ),
      );
    }
  }

  Widget _buildMovementsTab(BuildContext context, String Function(String) tr, VeloSfDataService data) {
    final auth = context.watch<AuthService>();
    final isAdmin = auth.activeUserRole == UserRole.admin;
    final currentUser = auth.currentUser;

    // Si Admin : tous les mouvements. Sinon : uniquement les mouvements de l'utilisateur connecté.
    final List<RentalMovementModel> roleScopedMovements;
    if (isAdmin) {
      roleScopedMovements = data.movements;
    } else if (currentUser == null) {
      roleScopedMovements = const [];
    } else {
      final userKeys = <String>{
        if (currentUser.numeroCarte.trim().isNotEmpty) currentUser.numeroCarte.trim().toLowerCase(),
        if (currentUser.cin.trim().isNotEmpty) currentUser.cin.trim().toLowerCase(),
        if (currentUser.email.trim().isNotEmpty) currentUser.email.trim().toLowerCase(),
        if ('${currentUser.prenom} ${currentUser.nom}'.trim().isNotEmpty)
          '${currentUser.prenom} ${currentUser.nom}'.trim().toLowerCase(),
      };

      for (final s in data.subscriptions) {
        final belongsToUser = (s.userId != null && s.userId == currentUser.id) ||
            (currentUser.email.trim().isNotEmpty &&
                s.email.trim().toLowerCase() == currentUser.email.trim().toLowerCase());
        if (belongsToUser) {
          if (s.generatedCardNumber != null && s.generatedCardNumber!.trim().isNotEmpty) {
            userKeys.add(s.generatedCardNumber!.trim().toLowerCase());
          }
          if (s.cin.trim().isNotEmpty) {
            userKeys.add(s.cin.trim().toLowerCase());
          }
        }
      }

      for (final l in data.locations) {
        if (l.utilisateurId == currentUser.id) {
          if (l.userIdentifier.trim().isNotEmpty) {
            userKeys.add(l.userIdentifier.trim().toLowerCase());
          }
          if (l.carteCourteDuree != null && l.carteCourteDuree!.trim().isNotEmpty) {
            userKeys.add(l.carteCourteDuree!.trim().toLowerCase());
          }
        }
      }

      final cleanKeys = userKeys.where((k) => k.length >= 3).toSet();
      roleScopedMovements = data.movements.where((m) {
        final idLower = m.userIdentifier.trim().toLowerCase();
        if (idLower.isEmpty) return false;
        return cleanKeys.any((k) => idLower == k || idLower.contains(k));
      }).toList();
    }

    final filtered = _selectedFilterStation == null
        ? roleScopedMovements
        : roleScopedMovements.where((m) => m.stationId == _selectedFilterStation).toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: (isAdmin ? AppTheme.primaryBlue : AppTheme.royalBlue).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: (isAdmin ? AppTheme.primaryBlue : AppTheme.royalBlue).withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isAdmin ? Icons.admin_panel_settings_outlined : Icons.person_outline,
                size: 18,
                color: isAdmin ? AppTheme.primaryBlue : AppTheme.royalBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAdmin
                      ? 'Vue Responsable : affichage de tous les mouvements du réseau (${filtered.length}).'
                      : 'Mes mouvements : affichage uniquement de vos trajets (${filtered.length}).',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textDark),
                ),
              ),
            ],
          ),
        ),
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
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      isAdmin
                          ? 'Aucun mouvement enregistré.'
                          : 'Aucun mouvement enregistré pour votre compte.',
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                )
              : ListView.builder(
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
