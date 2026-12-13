import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_translations.dart';
import '../../models/app_models.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/velosf_logo.dart';

class LoginScreen extends StatefulWidget {
  final bool initialSignupMode;
  final String? initialFormula;
  const LoginScreen({
    super.key,
    this.initialSignupMode = false,
    this.initialFormula,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _carteController = TextEditingController();
  final _codeController = TextEditingController();

  // Champs Inscription
  final _prenomController = TextEditingController();
  final _nomController = TextEditingController();
  final _emailController = TextEditingController();
  final _cinController = TextEditingController();
  final _phoneController = TextEditingController();
  final _signupPassController = TextEditingController();
  late String _selectedFormula;

  late bool _isSignupMode;
  bool _obscurePin = true;
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _isSignupMode = widget.initialSignupMode;
    _selectedFormula = (widget.initialFormula != null &&
            SubscriptionPlans.allFormulas.contains(widget.initialFormula))
        ? widget.initialFormula!
        : SubscriptionPlans.longTermFormulas[1];
  }

  @override
  void dispose() {
    _carteController.dispose();
    _codeController.dispose();
    _prenomController.dispose();
    _nomController.dispose();
    _emailController.dispose();
    _cinController.dispose();
    _phoneController.dispose();
    _signupPassController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });
    final authService = context.read<AuthService>();

    final error = await authService.seConnecter(
      _carteController.text,
      _codeController.text,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _errorMessage = error);
    } else {
      Navigator.pushReplacementNamed(context, '/');
    }
  }

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });
    final authService = context.read<AuthService>();

    final error = await authService.sInscrire(
      prenom: _prenomController.text,
      nom: _nomController.text,
      email: _emailController.text,
      cin: _cinController.text,
      phone: _phoneController.text,
      password: _signupPassController.text,
      formula: _selectedFormula,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _errorMessage = error);
    } else {
      Navigator.pushReplacementNamed(context, '/');
    }
  }

  Future<void> _showResetPasswordDialog() async {
    final resetController = TextEditingController(text: _carteController.text);
    final resetKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.lock_reset, color: AppTheme.primaryBlue),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Réinitialiser le mot de passe',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Form(
          key: resetKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Saisissez votre adresse e-mail ou votre numéro de carte VÉLOSF pour recevoir un lien de réinitialisation.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: resetController,
                decoration: const InputDecoration(
                  labelText: 'E-mail ou N° de carte',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (v) => Validators.validateRequired(v, 'Cet identifiant'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (!resetKey.currentState!.validate()) return;
              final authService = context.read<AuthService>();
              final err = await authService.reinitialiserMotDePasse(resetController.text);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (err != null) {
                setState(() {
                  _errorMessage = err;
                  _successMessage = null;
                });
              } else {
                setState(() {
                  _errorMessage = null;
                  _successMessage =
                      'Un lien de réinitialisation a été envoyé à ${resetController.text.trim()}.';
                });
              }
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final loc = context.watch<LocalizationService>();
    final tr = loc.tr;

    return Directionality(
      textDirection: loc.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            padding: const EdgeInsets.all(28.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D0F2A5C),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: DropdownButton<String>(
                      value: loc.code,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'fr', child: Text('🇫🇷 FR')),
                        DropdownMenuItem(value: 'ar', child: Text('🇹🇳 AR')),
                        DropdownMenuItem(value: 'en', child: Text('🇬🇧 EN')),
                      ],
                      onChanged: (val) {
                        if (val != null) loc.setLocale(val);
                      },
                    ),
                  ),
                  const Center(child: VeloSfLogo(size: 40)),
                  const SizedBox(height: 14),
                  Text(
                    _isSignupMode ? tr('signupTitle') : tr('loginTitle'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isSignupMode ? tr('signupSubtitle') : tr('loginSubtitle'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 20),

                  // Onglets Connexion / Inscription
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _isSignupMode = false;
                              _errorMessage = null;
                              _successMessage = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !_isSignupMode ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                                boxShadow: !_isSignupMode
                                    ? const [BoxShadow(color: Color(0x14000000), blurRadius: 4)]
                                    : null,
                              ),
                              child: Text(
                                tr('loginTab'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  color: !_isSignupMode
                                      ? AppTheme.primaryBlue
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _isSignupMode = true;
                              _errorMessage = null;
                              _successMessage = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _isSignupMode ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                                boxShadow: _isSignupMode
                                    ? const [BoxShadow(color: Color(0x14000000), blurRadius: 4)]
                                    : null,
                              ),
                              child: Text(
                                tr('signupTab'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  color: _isSignupMode
                                      ? AppTheme.primaryBlue
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (!_isSignupMode) ...[
                    // Formulaire Connexion
                    Text(
                      tr('cardOrId'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _carteController,
                      decoration: InputDecoration(
                        hintText: 'ex: VS-2026-0481',
                        prefixIcon: const Icon(Icons.credit_card_outlined, color: AppTheme.primaryBlue),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: Validators.validateCardNumber,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      tr('passwordLabel'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _codeController,
                      obscureText: _obscurePin,
                      decoration: InputDecoration(
                        hintText: '••••',
                        prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.primaryBlue),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePin ? Icons.visibility_off : Icons.visibility,
                            color: const Color(0xFF64748B),
                          ),
                          onPressed: () => setState(() => _obscurePin = !_obscurePin),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (v) => Validators.validateRequired(v, tr('passwordLabel')),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: _showResetPasswordDialog,
                        child: Text(
                          tr('forgotPassword'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.royalBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentOrange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: authService.isLoading ? null : _handleLogin,
                        icon: authService.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.login),
                        label: Text(
                          authService.isLoading ? '...' : tr('login'),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Formulaire Inscription
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _prenomController,
                            decoration: const InputDecoration(
                              labelText: 'Prénom *',
                              prefixIcon: Icon(Icons.person_outline, size: 18),
                            ),
                            validator: (v) => Validators.validateRequired(v, 'Le prénom'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _nomController,
                            decoration: const InputDecoration(
                              labelText: 'Nom *',
                              prefixIcon: Icon(Icons.badge_outlined, size: 18),
                            ),
                            validator: (v) => Validators.validateRequired(v, 'Le nom'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Adresse e-mail *',
                        prefixIcon: Icon(Icons.email_outlined, size: 18),
                      ),
                      validator: Validators.validateEmail,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _cinController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'N° CIN (8 chiffres) *',
                              prefixIcon: Icon(Icons.credit_card, size: 18),
                            ),
                            validator: Validators.validateCIN,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Téléphone *',
                              prefixIcon: Icon(Icons.phone_outlined, size: 18),
                            ),
                            validator: Validators.validatePhone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _selectedFormula,
                      decoration: const InputDecoration(
                        labelText: "Formule d'abonnement *",
                        prefixIcon: Icon(Icons.card_membership_outlined, size: 18),
                      ),
                      items: SubscriptionPlans.allFormulas.map((f) {
                        final isShort = SubscriptionPlans.isShortTermFormula(f);
                        return DropdownMenuItem(
                          value: f,
                          child: Text(
                            isShort
                                ? '$f (Courte durée → Occasionnel)'
                                : '$f (Longue durée → Abonné)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedFormula = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (SubscriptionPlans.isShortTermFormula(_selectedFormula)
                                ? AppTheme.successGreen
                                : AppTheme.primaryBlue)
                            .withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: (SubscriptionPlans.isShortTermFormula(_selectedFormula)
                                  ? AppTheme.successGreen
                                  : AppTheme.primaryBlue)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            SubscriptionPlans.isShortTermFormula(_selectedFormula)
                                ? Icons.schedule
                                : Icons.workspace_premium_outlined,
                            size: 18,
                            color: SubscriptionPlans.isShortTermFormula(_selectedFormula)
                                ? AppTheme.successGreen
                                : AppTheme.primaryBlue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              SubscriptionPlans.isShortTermFormula(_selectedFormula)
                                  ? 'Abonnement courte durée : vous devenez Utilisateur Occasionnel (carte CDD).'
                                  : 'Abonnement longue durée : vous devenez Utilisateur Abonné (carte VS).',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _signupPassController,
                      obscureText: _obscurePin,
                      decoration: InputDecoration(
                        labelText: 'Mot de passe / Code secret *',
                        prefixIcon: const Icon(Icons.lock_outline, size: 18),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePin ? Icons.visibility_off : Icons.visibility,
                            size: 18,
                          ),
                          onPressed: () => setState(() => _obscurePin = !_obscurePin),
                        ),
                      ),
                      validator: (v) => Validators.validateRequired(v, 'Le mot de passe'),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: authService.isLoading ? null : _handleSignup,
                        icon: authService.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.person_add_alt_1),
                        label: Text(
                          authService.isLoading ? 'Inscription...' : "S'inscrire",
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        border: Border.all(color: const Color(0xFFFECACA)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Color(0xFFDC2626),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_successMessage != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline, color: Color(0xFF16A34A), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _successMessage!,
                              style: const TextStyle(
                                color: Color(0xFF166534),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
