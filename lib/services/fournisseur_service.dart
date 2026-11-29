import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/fournisseur_model.dart';

class FournisseurService {
  final CollectionReference _fournisseursCollection =
      FirebaseFirestore.instance.collection('fournisseurs');

  /// Flux en temps réel des fournisseurs
  Stream<List<FournisseurModel>> getFournisseursStream() {
    return _fournisseursCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return FournisseurModel.fromMap(
            doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  /// Ajouter un fournisseur (US 4)
  /// Vérifie l'unicité du nom (Tableau 3.4, Exception E1 : Fournisseur déjà existant)
  Future<String?> ajouterFournisseur({
    required String nom,
    required String adresse,
    required String telephone,
    required String email,
  }) async {
    final cleanNom = nom.trim();
    if (cleanNom.isEmpty ||
        adresse.trim().isEmpty ||
        telephone.trim().isEmpty ||
        email.trim().isEmpty) {
      return "Veuillez renseigner tous les champs obligatoires.";
    }

    try {
      final existing = await _fournisseursCollection
          .where('nom', isEqualTo: cleanNom)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        return "Fournisseur déjà existant";
      }

      await _fournisseursCollection.add({
        'nom': cleanNom,
        'adresse': adresse.trim(),
        'telephone': telephone.trim(),
        'email': email.trim(),
        'dateCreation': FieldValue.serverTimestamp(),
      });

      return null;
    } catch (e) {
      return "Erreur lors de l'ajout : ${e.toString()}";
    }
  }

  /// Modifier un fournisseur (US 4)
  Future<String?> modifierFournisseur({
    required String id,
    required String nom,
    required String adresse,
    required String telephone,
    required String email,
  }) async {
    try {
      final existing = await _fournisseursCollection
          .where('nom', isEqualTo: nom.trim())
          .get();

      for (var doc in existing.docs) {
        if (doc.id != id) {
          return "Fournisseur déjà existant";
        }
      }

      await _fournisseursCollection.doc(id).update({
        'nom': nom.trim(),
        'adresse': adresse.trim(),
        'telephone': telephone.trim(),
        'email': email.trim(),
      });

      return null;
    } catch (e) {
      return "Erreur lors de la modification : ${e.toString()}";
    }
  }

  /// Supprimer un fournisseur (US 4)
  Future<String?> supprimerFournisseur(String id) async {
    try {
      await _fournisseursCollection.doc(id).delete();
      return null;
    } catch (e) {
      return "Erreur lors de la suppression : ${e.toString()}";
    }
  }
}
