class VeloModel {
  final String id;
  final String numeroSerie;
  final String couleur;
  final String type; // 'Ville', 'VTT', 'Électrique', etc.
  final String etat; // 'disponible', 'loué', 'en panne', 'hors service'
  final String stationId;
  final String stationNom;
  final String fournisseurId;
  final String fournisseurNom;
  final String? motifHorsService;

  VeloModel({
    required this.id,
    required this.numeroSerie,
    required this.couleur,
    required this.type,
    required this.etat,
    required this.stationId,
    required this.stationNom,
    required this.fournisseurId,
    required this.fournisseurNom,
    this.motifHorsService,
  });

  factory VeloModel.fromMap(Map<String, dynamic> data, String documentId) {
    return VeloModel(
      id: documentId,
      numeroSerie: data['numeroSerie'] ?? '',
      couleur: data['couleur'] ?? '',
      type: data['type'] ?? '',
      etat: data['etat'] ?? 'disponible',
      stationId: data['stationId'] ?? '',
      stationNom: data['stationNom'] ?? '',
      fournisseurId: data['fournisseurId'] ?? '',
      fournisseurNom: data['fournisseurNom'] ?? '',
      motifHorsService: data['motifHorsService'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'numeroSerie': numeroSerie,
      'couleur': couleur,
      'type': type,
      'etat': etat,
      'stationId': stationId,
      'stationNom': stationNom,
      'fournisseurId': fournisseurId,
      'fournisseurNom': fournisseurNom,
      'motifHorsService': motifHorsService,
    };
  }

  VeloModel copyWith({
    String? id,
    String? numeroSerie,
    String? couleur,
    String? type,
    String? etat,
    String? stationId,
    String? stationNom,
    String? fournisseurId,
    String? fournisseurNom,
    String? motifHorsService,
  }) {
    return VeloModel(
      id: id ?? this.id,
      numeroSerie: numeroSerie ?? this.numeroSerie,
      couleur: couleur ?? this.couleur,
      type: type ?? this.type,
      etat: etat ?? this.etat,
      stationId: stationId ?? this.stationId,
      stationNom: stationNom ?? this.stationNom,
      fournisseurId: fournisseurId ?? this.fournisseurId,
      fournisseurNom: fournisseurNom ?? this.fournisseurNom,
      motifHorsService: motifHorsService ?? this.motifHorsService,
    );
  }
}
