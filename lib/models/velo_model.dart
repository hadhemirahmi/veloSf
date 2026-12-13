import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_models.dart';

class VeloModel {
  final String id;
  final String numeroSerie;
  final String couleur;
  final String typeCode; // Référence TypeVélo.codeType
  final String type; // Libellé TypeVélo ('Ville', 'VTT', 'Électrique', 'Cargo')
  final String etat; // 'disponible', 'loué', 'en panne', 'en réparation', 'hors service'
  final DateTime dateAcquisition;
  final String stationId; // 0..1 Station (vide si loué / hors station)
  final String stationNom;
  final String fournisseurId;
  final String fournisseurNom;
  final String? motifHorsService;

  VeloModel({
    required this.id,
    required this.numeroSerie,
    required this.couleur,
    String? typeCode,
    required this.type,
    required this.etat,
    DateTime? dateAcquisition,
    required this.stationId,
    required this.stationNom,
    required this.fournisseurId,
    required this.fournisseurNom,
    this.motifHorsService,
  })  : typeCode = typeCode ?? TypeVeloModel.inferCodeType(type),
        dateAcquisition = dateAcquisition ?? DateTime.now();

  /// Alias conforme au diagramme de classes (Vélo.numSérie)
  String get numSerie => numeroSerie;

  factory VeloModel.fromMap(Map<String, dynamic> data, String documentId) {
    DateTime parseAcquisition(dynamic raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
      return DateTime.now();
    }

    final typeLabel = data['type'] ?? 'Ville';
    return VeloModel(
      id: documentId,
      numeroSerie: data['numeroSerie'] ?? '',
      couleur: data['couleur'] ?? '',
      typeCode: data['codeType'] ?? data['typeCode'] ?? TypeVeloModel.inferCodeType(typeLabel),
      type: typeLabel,
      etat: data['etat'] ?? 'disponible',
      dateAcquisition: parseAcquisition(data['dateAcquisition'] ?? data['dateAjout']),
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
      'codeType': typeCode,
      'type': type,
      'etat': etat,
      'dateAcquisition': dateAcquisition.toIso8601String(),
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
    String? typeCode,
    String? type,
    String? etat,
    DateTime? dateAcquisition,
    String? stationId,
    String? stationNom,
    String? fournisseurId,
    String? fournisseurNom,
    String? motifHorsService,
  }) {
    final newType = type ?? this.type;
    return VeloModel(
      id: id ?? this.id,
      numeroSerie: numeroSerie ?? this.numeroSerie,
      couleur: couleur ?? this.couleur,
      typeCode: typeCode ?? (type != null ? TypeVeloModel.inferCodeType(newType) : this.typeCode),
      type: newType,
      etat: etat ?? this.etat,
      dateAcquisition: dateAcquisition ?? this.dateAcquisition,
      stationId: stationId ?? this.stationId,
      stationNom: stationNom ?? this.stationNom,
      fournisseurId: fournisseurId ?? this.fournisseurId,
      fournisseurNom: fournisseurNom ?? this.fournisseurNom,
      motifHorsService: motifHorsService ?? this.motifHorsService,
    );
  }
}
