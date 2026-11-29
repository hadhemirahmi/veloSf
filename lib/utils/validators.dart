// Comprehensive validation utility for VELOSF
// Implements controls on all form fields across Sprint 1, 2, and 3

class Validators {
  Validators._();

  /// Validation Numéro de Carte d'Identité Nationale (CIN Tunisienne) : 8 chiffres exacts
  static String? validateCIN(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le numéro de CIN est obligatoire.";
    }
    final clean = value.trim();
    if (!RegExp(r'^[0-9]{8}$').hasMatch(clean)) {
      return "Le CIN doit comporter exactement 8 chiffres.";
    }
    return null;
  }

  /// Validation Numéro de Téléphone (Tunisie : 8 chiffres ou +216xxxxxxxx)
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le numéro de téléphone est obligatoire.";
    }
    final clean = value.trim().replaceAll(' ', '').replaceAll('-', '');
    final phoneRegex = RegExp(r'^(\+216|00216)?[24579][0-9]{7}$');
    final generic8Regex = RegExp(r'^[0-9]{8}$');
    if (!phoneRegex.hasMatch(clean) && !generic8Regex.hasMatch(clean)) {
      return "Numéro invalide (8 chiffres requis, ex: 98123456 ou +21698123456).";
    }
    return null;
  }

  /// Validation Code PIN / Code Secret : 4 chiffres exacts
  static String? validatePin(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le code PIN est obligatoire.";
    }
    final clean = value.trim();
    if (!RegExp(r'^[0-9]{4}$').hasMatch(clean)) {
      return "Le code PIN doit comporter exactement 4 chiffres.";
    }
    return null;
  }

  /// Validation Adresse Email
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "L'adresse email est obligatoire.";
    }
    final clean = value.trim();
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(clean)) {
      return "Veuillez saisir une adresse email valide (ex: usager@domaine.tn).";
    }
    return null;
  }

  /// Validation Numéro de Carte VELOSF (Adhésion VS-XXXX ou Courte Durée CDD-XXXX)
  static String? validateCardNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le numéro de carte est obligatoire.";
    }
    final clean = value.trim();
    if (clean.length < 4) {
      return "Le numéro de carte doit comporter au moins 4 caractères.";
    }
    return null;
  }

  /// Validation Numéro de Série Vélo (ex: SF-0101, VL-2026, ou alphanumérique min 4 caractères)
  static String? validateBikeSerial(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le numéro de série du vélo est obligatoire.";
    }
    final clean = value.trim().toUpperCase();
    if (clean.length < 3) {
      return "Numéro de série trop court (min. 3 caractères, ex: SF-0101).";
    }
    return null;
  }

  /// Validation Durée de location (en heures, de 1h à 24h)
  static String? validateRentalDuration(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "La durée prévue est obligatoire.";
    }
    final n = int.tryParse(value.trim());
    if (n == null || n <= 0) {
      return "Veuillez saisir un nombre d'heures supérieur à 0.";
    }
    if (n > 24) {
      return "La durée maximale autorisée pour un usager occasionnel est de 24h.";
    }
    return null;
  }

  /// Validation Champ Texte Obligatoire standard (Nom, Prénom, Adresse, etc.)
  static String? validateRequired(String? value, [String fieldName = "Ce champ"]) {
    if (value == null || value.trim().isEmpty) {
      return "$fieldName est obligatoire.";
    }
    if (value.trim().length < 2) {
      return "$fieldName doit comporter au moins 2 caractères.";
    }
    return null;
  }

  /// Validation Nombre positif (Capacité station, Distance km, etc.)
  static String? validatePositiveNumber(String? value, [String fieldName = "La valeur"]) {
    if (value == null || value.trim().isEmpty) {
      return "$fieldName est obligatoire.";
    }
    final numVal = double.tryParse(value.trim().replaceAll(',', '.'));
    if (numVal == null || numVal <= 0) {
      return "$fieldName doit être un nombre strictement supérieur à 0.";
    }
    return null;
  }

  /// Validation Coordonnées GPS (Latitude [-90; 90] et Longitude [-180; 180])
  static String? validateLatitude(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "La latitude est requise.";
    }
    final lat = double.tryParse(value.trim().replaceAll(',', '.'));
    if (lat == null || lat < -90.0 || lat > 90.0) {
      return "Latitude invalide (doit être comprise entre -90.0 et 90.0).";
    }
    return null;
  }

  static String? validateLongitude(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "La longitude est requise.";
    }
    final lng = double.tryParse(value.trim().replaceAll(',', '.'));
    if (lng == null || lng < -180.0 || lng > 180.0) {
      return "Longitude invalide (doit être comprise entre -180.0 et 180.0).";
    }
    return null;
  }
}
