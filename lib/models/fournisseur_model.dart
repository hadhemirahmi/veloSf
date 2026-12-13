class FournisseurModel {
  final String id;
  final String nom;
  final String adresse;
  final String telephone;
  final String email;

  FournisseurModel({
    required this.id,
    required this.nom,
    required this.adresse,
    required this.telephone,
    required this.email,
  });

  /// Alias conforme au diagramme de classes (Fournisseur.idFournisseur)
  String get idFournisseur => id;

  factory FournisseurModel.fromMap(Map<String, dynamic> data, String documentId) {
    return FournisseurModel(
      id: documentId,
      nom: data['nom'] ?? '',
      adresse: data['adresse'] ?? '',
      telephone: data['telephone'] ?? '',
      email: data['email'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idFournisseur': id,
      'nom': nom,
      'adresse': adresse,
      'telephone': telephone,
      'email': email,
    };
  }
}
