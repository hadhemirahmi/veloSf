import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:velosf/l10n/app_translations.dart';
import 'package:velosf/main.dart';
import 'package:velosf/models/app_models.dart';
import 'package:velosf/models/utilisateur_model.dart';
import 'package:velosf/services/auth_service.dart';
import 'package:velosf/services/data_service.dart';
import 'package:velosf/services/prefs_service.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'velosf_has_seen_onboarding': true});
    await PrefsService.instance.init();
  });

  testWidgets('AuthGate shows LoginScreen when unauthenticated', (WidgetTester tester) async {
    final authService = AuthService();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authService),
          ChangeNotifierProvider.value(value: VeloSfDataService.instance),
          ChangeNotifierProvider.value(value: LocalizationService.instance),
        ],
        child: const VeloSfApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connexion à VÉLOSF'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });

  test('AuthService switchRoleOnly updates activeUserRole and VeloSfDataService', () {
    final authService = AuthService();
    authService.setDemonstrationUser(
      UtilisateurModel(
        id: 'admin_demo',
        nom: 'Ben Salah',
        prenom: 'Karim',
        email: 'admin@velosf.tn',
        numeroCarte: 'ADM-001',
        role: 'Administrateur',
      ),
    );

    expect(authService.activeUserRole, UserRole.admin);
    expect(VeloSfDataService.instance.currentRole, UserRole.admin);

    authService.switchRoleOnly(UserRole.technician);
    expect(authService.activeUserRole, UserRole.technician);
    expect(VeloSfDataService.instance.currentRole, UserRole.technician);

    authService.switchRoleOnly(UserRole.subscriber);
    expect(authService.activeUserRole, UserRole.subscriber);
    expect(VeloSfDataService.instance.currentRole, UserRole.subscriber);

    authService.switchRoleOnly(UserRole.occasional);
    expect(authService.activeUserRole, UserRole.occasional);
    expect(VeloSfDataService.instance.currentRole, UserRole.occasional);
  });
}
