import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_models.dart';
import '../models/velo_model.dart';

class VeloService {
  final CollectionReference _velosCollection =
      FirebaseFirestore.instance.collection('velos');

  /// Flux en temps réel de tous les vélos
  Stream<List<VeloModel>> getVelosStream() {
    return _velosCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return VeloModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  /// Ajouter un vélo (US 2 & US 5 + Diagramme : numSérie, couleur, état, dateAcquisition, TypeVélo, Fournisseur, 0..1 Station)
  /// Vérifie l'unicité du numéro de série (Tableau 3.3, Exception E1)
  Future<String?> ajouterVelo({
    required String numeroSerie,
    required String couleur,
    String? codeType,
    required String type,
    DateTime? dateAcquisition,
    required String stationId,
    required String stationNom,
    required String fournisseurId,
    required String fournisseurNom,
  }) async {
    final cleanSerie = numeroSerie.trim();
    if (cleanSerie.isEmpty ||
        couleur.trim().isEmpty ||
        type.trim().isEmpty ||
        fournisseurId.trim().isEmpty) {
      return "Veuillez saisir tous les champs";
    }

    try {
      // Vérification de l'unicité du numéro de série
      final existing = await _velosCollection
          .where('numeroSerie', isEqualTo: cleanSerie)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        return "Numéro de série déjà existant";
      }

      final acqDate = dateAcquisition ?? DateTime.now();
      final resolvedCodeType = codeType ?? TypeVeloModel.inferCodeType(type);

      // Enregistrement avec l'état 'disponible' par défaut
      await _velosCollection.add({
        'numeroSerie': cleanSerie,
        'couleur': couleur.trim(),
        'codeType': resolvedCodeType,
        'type': type.trim(),
        'etat': 'disponible',
        'dateAcquisition': acqDate.toIso8601String(),
        'stationId': stationId,
        'stationNom': stationNom,
        'fournisseurId': fournisseurId,
        'fournisseurNom': fournisseurNom,
        'dateAjout': FieldValue.serverTimestamp(),
      });

      return null; // Succès
    } catch (e) {
      return "Erreur lors de l'ajout : ${e.toString()}";
    }
  }

  /// Modifier un vélo (US 2 & US 3)
  Future<String?> modifierVelo({
    required String id,
    required String numeroSerie,
    required String couleur,
    String? codeType,
    required String type,
    required String etat,
    DateTime? dateAcquisition,
    required String stationId,
    required String stationNom,
    required String fournisseurId,
    required String fournisseurNom,
  }) async {
    try {
      // Si le numéro de série a été modifié, vérifier l'unicité
      final existing = await _velosCollection
          .where('numeroSerie', isEqualTo: numeroSerie.trim())
          .get();

      for (var doc in existing.docs) {
        if (doc.id != id) {
          return "Numéro de série déjà existant";
        }
      }

      final resolvedCodeType = codeType ?? TypeVeloModel.inferCodeType(type);
      await _velosCollection.doc(id).update({
        'numeroSerie': numeroSerie.trim(),
        'couleur': couleur.trim(),
        'codeType': resolvedCodeType,
        'type': type.trim(),
        'etat': etat,
        if (dateAcquisition != null) 'dateAcquisition': dateAcquisition.toIso8601String(),
        'stationId': stationId,
        'stationNom': stationNom,
        'fournisseurId': fournisseurId,
        'fournisseurNom': fournisseurNom,
      });

      return null;
    } catch (e) {
      return "Erreur lors de la modification : ${e.toString()}";
    }
  }

  /// Supprimer un vélo (US 2)
  Future<String?> supprimerVelo(String id) async {
    try {
      await _velosCollection.doc(id).delete();
      return null;
    } catch (e) {
      return "Erreur lors de la suppression : ${e.toString()}";
    }
  }

  /// Mettre un vélo hors service (motif: amorti ou accidenté)
  Future<String?> declarerHorsService(String id, String motif) async {
    try {
      await _velosCollection.doc(id).update({
        'etat': 'hors service',
        'motifHorsService': motif,
      });
      return null;
    } catch (e) {
      return "Erreur : ${e.toString()}";
    }
  }
}
