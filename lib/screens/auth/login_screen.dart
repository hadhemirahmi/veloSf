import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/utilisateur_model.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_navbar.dart';
import '../../utils/validators.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _carteController = TextEditingController();
  final _codeController = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _carteController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _errorMessage = null);
    final authService = Provider.of<AuthService>(context, listen: false);

    final error = await authService.seConnecter(
      _carteController.text,
      _codeController.text,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _errorMessage = error);
    } else {
      final user = authService.currentUser;
      if (user != null && user.isAdmin) {
        Navigator.pushReplacementNamed(context, '/admin');
      } else {
        Navigator.pushReplacementNamed(context, '/client');
      }
    }
  }

  void _demoLoginAdmin() {
    final authService = Provider.of<AuthService>(context, listen: false);
    authService.setDemonstrationUser(UtilisateurModel(
      id: 'admin_demo',
      nom: 'Ben Salah',
      prenom: 'Karim',
      email: 'admin@velosf.tn',
      numeroCarte: 'ADM-001',
      role: 'Administrateur',
    ));
    Navigator.pushReplacementNamed(context, '/admin');
  }

  void _demoLoginClient() {
    final authService = Provider.of<AuthService>(context, listen: false);
    authService.setDemonstrationUser(UtilisateurModel(
      id: 'client_demo',
      nom: 'Trabelsi',
      prenom: 'Hadhemi',
      email: 'hadhemi@velosf.tn',
      numeroCarte: '000123',
      role: 'Client',
    ));
    Navigator.pushReplacementNamed(context, '/client');
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const AppNavbar(activeRoute: '/login'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 550),
            padding: const EdgeInsets.all(32.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Titre comme sur la Figure 3.2 du rapport
                  const Text(
                    'Authentification',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B365D),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Champ Numéro de carte d'adhésion
                  const Text(
                    'Numéro de carte d\'adhésion',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _carteController,
                    decoration: InputDecoration(
                      hintText: 'ex. VS-2026-0481 ou 000123',
                      hintStyle: const TextStyle(color: Colors.black38),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    validator: Validators.validateCardNumber,
                  ),
                  const SizedBox(height: 18),

                  // Champ Code secret
                  const Text(
                    'Code secret',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _codeController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Code à 4 chiffres (ex: 1234)',
                      hintStyle: const TextStyle(color: Colors.black38),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    validator: Validators.validatePin,
                  ),
                  const SizedBox(height: 22),

                // Bouton Se connecter
                SizedBox(
                  width: 140,
                  height: 42,
                  child: ElevatedButton(
                    onPressed: authService.isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      elevation: 0,
                    ),
                    child: authService.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Se connecter',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                  ),
                ),

                // Message d'erreur conforme Figure 3.10
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],

                const Divider(height: 36),

                // Boutons d'accès rapide pour démo / soutenance
                const Text(
                  'Raccourcis de test (Démonstration PFE) :',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.admin_panel_settings, size: 16),
                      label: const Text('Accès Responsable (Admin)'),
                      onPressed: _demoLoginAdmin,
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.person, size: 16),
                      label: const Text('Accès Abonné (Client)'),
                      onPressed: _demoLoginClient,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
