import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrefsService {
  static final PrefsService instance = PrefsService._internal();
  PrefsService._internal();

  SharedPreferences? _prefs;

  static const String keyLanguage = 'velosf_language';
  static const String keyUserRole = 'velosf_user_role';
  static const String keyUserCard = 'velosf_user_card';
  static const String keyRememberLogin = 'velosf_remember_login';
  static const String keySelectedStation = 'velosf_selected_station';
  static const String keyJwtToken = 'velosf_jwt_token';
  static const String keyHasSeenOnboarding = 'velosf_has_seen_onboarding';

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      debugPrint('SharedPreferences initialized successfully.');
    } catch (e) {
      debugPrint('SharedPreferences init error: $e');
    }
  }

  // --- Langue ---
  String getLanguage({String defaultValue = 'fr'}) {
    return _prefs?.getString(keyLanguage) ?? defaultValue;
  }

  Future<bool> setLanguage(String langCode) async {
    if (_prefs == null) return false;
    return await _prefs!.setString(keyLanguage, langCode);
  }

  // --- Rôle Actif ---
  String getUserRole({String defaultValue = 'subscriber'}) {
    return _prefs?.getString(keyUserRole) ?? defaultValue;
  }

  Future<bool> setUserRole(String role) async {
    if (_prefs == null) return false;
    return await _prefs!.setString(keyUserRole, role);
  }

  // --- Numéro de Carte d'adhésion ---
  String? getUserCard() {
    return _prefs?.getString(keyUserCard);
  }

  Future<bool> setUserCard(String cardNumber) async {
    if (_prefs == null) return false;
    return await _prefs!.setString(keyUserCard, cardNumber);
  }

  // --- Mémoriser la session ---
  bool isRememberLogin() {
    return _prefs?.getBool(keyRememberLogin) ?? false;
  }

  Future<bool> setRememberLogin(bool value) async {
    if (_prefs == null) return false;
    return await _prefs!.setBool(keyRememberLogin, value);
  }

  // --- Dernière station sélectionnée ---
  String? getSelectedStation() {
    return _prefs?.getString(keySelectedStation);
  }

  Future<bool> setSelectedStation(String stationId) async {
    if (_prefs == null) return false;
    return await _prefs!.setString(keySelectedStation, stationId);
  }

  // --- Jeton d'authentification JWT ---
  String? getJwtToken() {
    return _prefs?.getString(keyJwtToken);
  }

  Future<bool> setJwtToken(String? token) async {
    if (_prefs == null) return false;
    if (token == null || token.isEmpty) {
      return await _prefs!.remove(keyJwtToken);
    }
    return await _prefs!.setString(keyJwtToken, token);
  }

  // --- Onboarding mobile ---
  bool hasSeenOnboarding() {
    return _prefs?.getBool(keyHasSeenOnboarding) ?? false;
  }

  Future<bool> setHasSeenOnboarding(bool value) async {
    if (_prefs == null) return false;
    return await _prefs!.setBool(keyHasSeenOnboarding, value);
  }

  // --- Effacer les préférences (déconnexion) ---
  Future<void> clearSession() async {
    if (_prefs == null) return;
    await _prefs!.remove(keyUserCard);
    await _prefs!.remove(keyRememberLogin);
    await _prefs!.remove(keyJwtToken);
  }
}
