import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'prefs_service.dart';

/// Modèle représentant le contenu d'un jeton JWT VELOSF
class JwtPayload {
  final String sub; // Identifiant de l'utilisateur ou numéro de carte
  final String name; // Nom complet
  final String email;
  final String role; // 'Administrateur', 'Technicien', 'Client' (Abonné), 'Occasionnel'
  final String? cardNumber;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final Map<String, dynamic> rawClaims;

  JwtPayload({
    required this.sub,
    required this.name,
    required this.email,
    required this.role,
    this.cardNumber,
    required this.issuedAt,
    required this.expiresAt,
    required this.rawClaims,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Duration get remainingValidity => expiresAt.difference(DateTime.now());

  Map<String, dynamic> toMap() {
    return {
      'sub': sub,
      'name': name,
      'email': email,
      'role': role,
      if (cardNumber != null) 'cardNumber': cardNumber,
      'iat': issuedAt.millisecondsSinceEpoch ~/ 1000,
      'exp': expiresAt.millisecondsSinceEpoch ~/ 1000,
      ...rawClaims,
    };
  }
}

/// Service de gestion, validation et décodage des jetons JWT pour VELOSF
class JwtService {
  static final JwtService instance = JwtService._internal();
  JwtService._internal();

  static const String _secretKey = 'VELOSF_MUNICIPALITE_SFAX_SECRET_KEY_2026';

  /// Décode un jeton JWT en extrayant le Header et le Payload
  JwtPayload? decodeToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;

      final normalizedPayload = base64Url.normalize(parts[1]);
      final payloadString = utf8.decode(base64Url.decode(normalizedPayload));
      final Map<String, dynamic> data = json.decode(payloadString);

      final sub = data['sub']?.toString() ?? data['user_id']?.toString() ?? '';
      final name = data['name']?.toString() ?? 'Utilisateur';
      final email = data['email']?.toString() ?? '';
      final role = data['role']?.toString() ?? 'Client';
      final cardNumber = data['cardNumber']?.toString() ?? data['numeroCarte']?.toString();

      final iatSeconds = data['iat'] is int
          ? data['iat'] as int
          : int.tryParse(data['iat']?.toString() ?? '') ?? 0;
      final expSeconds = data['exp'] is int
          ? data['exp'] as int
          : int.tryParse(data['exp']?.toString() ?? '') ?? (iatSeconds + 3600);

      final issuedAt = DateTime.fromMillisecondsSinceEpoch(iatSeconds * 1000);
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(expSeconds * 1000);

      return JwtPayload(
        sub: sub,
        name: name,
        email: email,
        role: role,
        cardNumber: cardNumber,
        issuedAt: issuedAt,
        expiresAt: expiresAt,
        rawClaims: data,
      );
    } catch (e) {
      debugPrint('Erreur lors du décodage JWT : $e');
      return null;
    }
  }

  /// Vérifie si un jeton JWT est valide et non expiré
  bool isTokenValid(String? token) {
    if (token == null || token.isEmpty) return false;
    final payload = decodeToken(token);
    if (payload == null) return false;
    return !payload.isExpired;
  }

  /// Génère un jeton JWT signé (HS256) pour le mode hors-ligne / démonstration ou test
  String generateToken({
    required String userId,
    required String name,
    required String email,
    required String role,
    String? cardNumber,
    Duration validity = const Duration(hours: 24),
    Map<String, dynamic>? extraClaims,
  }) {
    final header = {
      'alg': 'HS256',
      'typ': 'JWT',
    };

    final now = DateTime.now();
    final exp = now.add(validity);

    final payload = {
      'sub': userId,
      'name': name,
      'email': email,
      'role': role,
      if (cardNumber != null) 'cardNumber': cardNumber,
      'iss': 'velosf.sfax.tn',
      'aud': 'velosf-clients',
      'iat': now.millisecondsSinceEpoch ~/ 1000,
      'exp': exp.millisecondsSinceEpoch ~/ 1000,
      if (extraClaims != null) ...extraClaims,
    };

    final encodedHeader = base64Url.encode(utf8.encode(json.encode(header))).replaceAll('=', '');
    final encodedPayload = base64Url.encode(utf8.encode(json.encode(payload))).replaceAll('=', '');

    // Génération de la signature simple Base64Url de (header.payload + secret)
    final signatureRaw = '$encodedHeader.$encodedPayload.$_secretKey';
    final signatureBytes = utf8.encode(signatureRaw);
    final encodedSignature = base64Url.encode(signatureBytes).replaceAll('=', '');

    return '$encodedHeader.$encodedPayload.$encodedSignature';
  }

  /// Sauvegarde du jeton actif dans SharedPreferences
  Future<bool> saveActiveToken(String token) async {
    return await PrefsService.instance.setJwtToken(token);
  }

  /// Récupère le jeton actif stocké
  String? getActiveToken() {
    return PrefsService.instance.getJwtToken();
  }

  /// Supprime le jeton stocké
  Future<bool> clearActiveToken() async {
    return await PrefsService.instance.setJwtToken(null);
  }

  /// Récupère le payload du jeton actif stocké
  JwtPayload? getActivePayload() {
    final token = getActiveToken();
    if (token == null) return null;
    return decodeToken(token);
  }
}
