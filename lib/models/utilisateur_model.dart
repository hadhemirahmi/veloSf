class UtilisateurModel {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String numeroCarte;
  final String role; // 'Administrateur', 'Agent de maintenance', 'Client'

  UtilisateurModel({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.numeroCarte,
    required this.role,
  });

  factory UtilisateurModel.fromMap(Map<String, dynamic> data, String documentId) {
    return UtilisateurModel(
      id: documentId,
      nom: data['nom'] ?? '',
      prenom: data['prenom'] ?? '',
      email: data['email'] ?? '',
      numeroCarte: data['numeroCarte'] ?? '',
      role: data['role'] ?? 'Client',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'prenom': prenom,
      'email': email,
      'numeroCarte': numeroCarte,
      'role': role,
    };
  }

  bool get isAdmin => role == 'Administrateur';
  bool get isTechnicien => role == 'Agent de maintenance';
  bool get isClient => role == 'Client';
}
