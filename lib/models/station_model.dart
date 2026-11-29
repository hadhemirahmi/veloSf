class StationModel {
  final String id;
  final String nom;
  final String adresse;
  final int capacite;
  final double? latitude;
  final double? longitude;

  StationModel({
    required this.id,
    required this.nom,
    required this.adresse,
    required this.capacite,
    this.latitude,
    this.longitude,
  });

  factory StationModel.fromMap(Map<String, dynamic> data, String documentId) {
    return StationModel(
      id: documentId,
      nom: data['nom'] ?? '',
      adresse: data['adresse'] ?? '',
      capacite: (data['capacite'] is int)
          ? data['capacite']
          : int.tryParse(data['capacite']?.toString() ?? '10') ?? 10,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'adresse': adresse,
      'capacite': capacite,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
