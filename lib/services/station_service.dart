import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/station_model.dart';
import '../models/velo_model.dart';

class StationService {
  final CollectionReference _stationsCollection =
      FirebaseFirestore.instance.collection('stations');
  final CollectionReference _velosCollection =
      FirebaseFirestore.instance.collection('velos');

  /// Flux en temps réel des stations
  Stream<List<StationModel>> getStationsStream() {
    return _stationsCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return StationModel.fromMap(
            doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  /// Récupérer les vélos disponibles dans une station spécifique (US 6 & Fig 3.5, 3.15)
  Stream<List<VeloModel>> getVelosDisponiblesParStation(String stationId) {
    return _velosCollection
        .where('stationId', isEqualTo: stationId)
        .where('etat', isEqualTo: 'disponible')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return VeloModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  /// Compter le nombre de vélos disponibles pour chaque station (Diagramme séq Fig 3.8)
  Stream<Map<String, int>> getNombreVelosDisponiblesParStation() {
    return _velosCollection
        .where('etat', isEqualTo: 'disponible')
        .snapshots()
        .map((snapshot) {
      final counts = <String, int>{};
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final stationId = data['stationId'] as String? ?? '';
        if (stationId.isNotEmpty) {
          counts[stationId] = (counts[stationId] ?? 0) + 1;
        }
      }
      return counts;
    });
  }

  /// Initialiser des stations de démonstration si la base est vide (Centre, Gare, Port)
  Future<void> initialiserStationsParDefaut() async {
    final existing = await _stationsCollection.limit(1).get();
    if (existing.docs.isEmpty) {
      final batch = FirebaseFirestore.instance.batch();

      final centreRef = _stationsCollection.doc();
      batch.set(centreRef, {
        'nom': 'Centre',
        'adresse': 'Av. principale',
        'capacite': 15,
        'latitude': 34.7405,
        'longitude': 10.7603,
      });

      final gareRef = _stationsCollection.doc();
      batch.set(gareRef, {
        'nom': 'Gare',
        'adresse': 'Place de la gare',
        'capacite': 12,
        'latitude': 34.7320,
        'longitude': 10.7550,
      });

      final portRef = _stationsCollection.doc();
      batch.set(portRef, {
        'nom': 'Port',
        'adresse': 'Quai nord',
        'capacite': 10,
        'latitude': 34.7290,
        'longitude': 10.7680,
      });

      await batch.commit();
    }
  }
}
