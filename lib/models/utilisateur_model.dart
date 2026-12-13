/// Classe Utilisateur (Diagramme de classes : idUtilisateur, nom, prénom, CIN)
class UtilisateurModel {
  final String id;
  final String nom;
  final String prenom;
  final String cin;
  final String email;
  final String numeroCarte;
  final String role; // 'Administrateur', 'Technicien', 'Abonné', 'Occasionnel'

  UtilisateurModel({
    required this.id,
    required this.nom,
    required this.prenom,
    this.cin = '',
    required this.email,
    required this.numeroCarte,
    required this.role,
  });

  /// Alias conforme au diagramme de classes (Utilisateur.idUtilisateur)
  String get idUtilisateur => id;

  factory UtilisateurModel.fromMap(Map<String, dynamic> data, String documentId) {
    return UtilisateurModel(
      id: documentId,
      nom: data['nom'] ?? '',
      prenom: data['prenom'] ?? '',
      cin: (data['cin'] ?? data['CIN'] ?? '') as String,
      email: data['email'] ?? '',
      numeroCarte: data['numeroCarte'] ?? '',
      role: normalizeRole(data['role']?.toString() ?? 'Abonné'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idUtilisateur': id,
      'nom': nom,
      'prenom': prenom,
      if (cin.isNotEmpty) 'cin': cin,
      'email': email,
      'numeroCarte': numeroCarte,
      'role': role,
    };
  }

  static String normalizeRole(String raw) {
    final r = raw.trim().toLowerCase();
    if (r.contains('admin') || r.contains('responsable')) {
      return 'Administrateur';
    }
    if (r.contains('tech') || r.contains('maintenance')) {
      return 'Technicien';
    }
    if (r.contains('occas')) {
      return 'Occasionnel';
    }
    return 'Abonné';
  }

  bool get isAdmin {
    final r = role.trim().toLowerCase();
    return r.contains('admin') || r.contains('responsable');
  }

  bool get isTechnicien {
    final r = role.trim().toLowerCase();
    return r.contains('tech') || r.contains('maintenance');
  }

  bool get isOccasionnel => role.trim().toLowerCase().contains('occas');
  bool get isAbonne => !isAdmin && !isTechnicien && !isOccasionnel;
  bool get isClient => isAbonne || isOccasionnel;
}

/// Sous-classe Abonné (hérite de Utilisateur) : numCarteAdhésion, codeSecret
class AbonneModel extends UtilisateurModel {
  final String numCarteAdhesion;
  final String codeSecret;

  AbonneModel({
    required super.id,
    required super.nom,
    required super.prenom,
    super.cin = '',
    required super.email,
    required this.numCarteAdhesion,
    required this.codeSecret,
  }) : super(
          numeroCarte: numCarteAdhesion,
          role: 'Abonné',
        );

  @override
  Map<String, dynamic> toMap() {
    return {
      ...super.toMap(),
      'numCarteAdhesion': numCarteAdhesion,
    };
  }
}

/// Sous-classe Occasionnel (hérite de Utilisateur) : acquiert * CarteCourteDurée
class OccasionnelModel extends UtilisateurModel {
  final List<String> cartesCourteDuree;

  OccasionnelModel({
    required super.id,
    required super.nom,
    required super.prenom,
    super.cin = '',
    required super.email,
    required super.numeroCarte,
    this.cartesCourteDuree = const [],
  }) : super(role: 'Occasionnel');
}

/// Classe Technicien (Diagramme de classes : idTechnicien, nom, prénom, spécialité)
class TechnicienModel {
  final String idTechnicien;
  final String nom;
  final String prenom;
  final String specialite;

  TechnicienModel({
    required this.idTechnicien,
    required this.nom,
    required this.prenom,
    required this.specialite,
  });

  String get fullName => '$prenom $nom'.trim();

  Map<String, dynamic> toMap() {
    return {
      'idTechnicien': idTechnicien,
      'nom': nom,
      'prenom': prenom,
      'specialite': specialite,
    };
  }

  factory TechnicienModel.fromMap(Map<String, dynamic> data, String id) {
    return TechnicienModel(
      idTechnicien: (data['idTechnicien'] as String?) ?? id,
      nom: (data['nom'] as String?) ?? '',
      prenom: (data['prenom'] as String?) ?? '',
      specialite: (data['specialite'] as String?) ?? 'Maintenance générale',
    );
  }
}
