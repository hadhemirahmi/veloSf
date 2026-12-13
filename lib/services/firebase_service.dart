import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../models/app_models.dart';
import '../models/utilisateur_model.dart';

class FirebaseService {
  static final FirebaseService instance = FirebaseService._internal();
  FirebaseService._internal();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;

  FirebaseAuth? get auth => _auth;
  FirebaseFirestore? get firestore => _firestore;

  /// Initialize Firebase safely with error handling and fallback
  Future<void> initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      _isInitialized = true;
      debugPrint('Firebase successfully initialized for VéloSf.');
    } catch (e) {
      debugPrint('Firebase init notice (local demo fallback active): $e');
    }
  }

  // --- Authentification (Firebase Auth) ---

  /// Sign in with Membership card or email
  Future<UserCredential?> signIn({
    required String identifier,
    required String password,
  }) async {
    if (!_isInitialized || _auth == null) return null;
    final email = identifier.contains('@') ? identifier : '$identifier@velosf.tn';
    try {
      return await _auth!.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      debugPrint('Firebase signIn error: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    if (_auth != null) {
      await _auth!.signOut();
    }
  }

  // --- Collections Cloud Firestore ---

  CollectionReference<Map<String, dynamic>>? get stationsRef =>
      _firestore?.collection('Stations');

  CollectionReference<Map<String, dynamic>>? get legacyStationsRef =>
      _firestore?.collection('stations');

  CollectionReference<Map<String, dynamic>>? get bikesRef =>
      _firestore?.collection('velos');

  CollectionReference<Map<String, dynamic>>? get legacyBikesRef =>
      _firestore?.collection('Velos');

  CollectionReference<Map<String, dynamic>>? get complaintsRef =>
      _firestore?.collection('Reclamations');

  CollectionReference<Map<String, dynamic>>? get repairsRef =>
      _firestore?.collection('Reparations');

  CollectionReference<Map<String, dynamic>>? get routesRef =>
      _firestore?.collection('Itineraires');

  CollectionReference<Map<String, dynamic>>? get missionsRef =>
      _firestore?.collection('OrdresDeMission');

  CollectionReference<Map<String, dynamic>>? get subscriptionsRef =>
      _firestore?.collection('DemandesAbonnement');

  CollectionReference<Map<String, dynamic>>? get movementsRef =>
      _firestore?.collection('Mouvements');

  CollectionReference<Map<String, dynamic>>? get locationsRef =>
      _firestore?.collection('Locations');

  CollectionReference<Map<String, dynamic>>? get notificationsRef =>
      _firestore?.collection('Notifications');

  CollectionReference<Map<String, dynamic>>? get usersRef =>
      _firestore?.collection('utilisateurs');

  CollectionReference<Map<String, dynamic>>? get typesVeloRef =>
      _firestore?.collection('TypesVelo');

  CollectionReference<Map<String, dynamic>>? get techniciensRef =>
      _firestore?.collection('Techniciens');

  CollectionReference<Map<String, dynamic>>? get camionsRef =>
      _firestore?.collection('Camions');

  CollectionReference<Map<String, dynamic>>? get cartesCourteDureeRef =>
      _firestore?.collection('CartesCourteDuree');

  // --- Gestion des Utilisateurs & Rôles (Responsable unique) ---

  /// Récupère tous les utilisateurs depuis Firestore `utilisateurs`
  Future<List<UtilisateurModel>> fetchUsers() async {
    if (!_isInitialized || usersRef == null) return [];
    try {
      final snap = await usersRef!.get();
      return snap.docs
          .map((doc) => UtilisateurModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Erreur chargement utilisateurs Firestore: $e');
      return [];
    }
  }

  /// Récupère un utilisateur par son ID depuis Firestore `utilisateurs`
  Future<UtilisateurModel?> fetchUserById(String uid) async {
    if (!_isInitialized || usersRef == null || uid.trim().isEmpty) return null;
    try {
      final doc = await usersRef!.doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UtilisateurModel.fromMap(doc.data()!, doc.id);
      }
    } catch (e) {
      debugPrint('Erreur chargement utilisateur $uid: $e');
    }
    return null;
  }

  /// Crée un utilisateur dans Firebase Auth (app secondaire) et Firestore `utilisateurs`.
  /// Garantit qu'un seul Responsable ('Administrateur') existe.
  Future<String?> createUserInFirebase({
    required UtilisateurModel user,
    required String password,
  }) async {
    if (!_isInitialized || usersRef == null || _firestore == null) {
      return 'Firebase non initialisé.';
    }
    try {
      String uid = user.id;
      try {
        final existingApps = Firebase.apps.where((a) => a.name == 'adminUserCreation').toList();
        for (final app in existingApps) {
          await app.delete();
        }
        final secondaryApp = await Firebase.initializeApp(
          name: 'adminUserCreation',
          options: DefaultFirebaseOptions.currentPlatform,
        );
        try {
          final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
          final cred = await secondaryAuth.createUserWithEmailAndPassword(
            email: user.email,
            password: password.length >= 6 ? password : '${password}00',
          );
          uid = cred.user?.uid ?? uid;
          await secondaryAuth.signOut();
        } finally {
          await secondaryApp.delete();
        }
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          return 'Cette adresse e-mail est déjà utilisée.';
        }
        debugPrint('Secondary FirebaseAuth notice: ${e.message}');
      } catch (e) {
        debugPrint('Secondary FirebaseAuth fallback: $e');
      }

      final normalizedRole = UtilisateurModel.normalizeRole(user.role);
      final batch = _firestore!.batch();
      if (normalizedRole == 'Administrateur') {
        final existingAdmins = await usersRef!
            .where('role', isEqualTo: 'Administrateur')
            .get();
        for (final doc in existingAdmins.docs) {
          if (doc.id != uid) {
            batch.update(doc.reference, {'role': 'Technicien'});
          }
        }
      }
      batch.set(usersRef!.doc(uid), {
        'nom': user.nom,
        'prenom': user.prenom,
        'email': user.email,
        'numeroCarte': user.numeroCarte,
        'role': normalizedRole,
      });
      await batch.commit();
      return null;
    } catch (e) {
      return 'Erreur lors de la création de l\'utilisateur: $e';
    }
  }

  /// Met à jour le rôle (et éventuellement le numéro de carte) d'un utilisateur
  /// dans Firestore en garantissant un seul Responsable.
  Future<String?> updateUserRole({
    required String targetUserId,
    required String newRole,
    required String currentAdminId,
    String? newCardNumber,
  }) async {
    if (!_isInitialized || usersRef == null || _firestore == null) {
      return 'Firebase non initialisé.';
    }
    final normalizedRole = UtilisateurModel.normalizeRole(newRole);
    if (targetUserId == currentAdminId && normalizedRole != 'Administrateur') {
      return 'Un seul Responsable est requis : transférez d\'abord le rôle Administrateur à un autre utilisateur.';
    }
    try {
      final batch = _firestore!.batch();
      if (normalizedRole == 'Administrateur') {
        final existingAdmins = await usersRef!
            .where('role', isEqualTo: 'Administrateur')
            .get();
        for (final doc in existingAdmins.docs) {
          if (doc.id != targetUserId) {
            batch.update(doc.reference, {'role': 'Technicien'});
          }
        }
      }
      final updates = <String, dynamic>{'role': normalizedRole};
      if (newCardNumber != null && newCardNumber.trim().isNotEmpty) {
        updates['numeroCarte'] = newCardNumber.trim();
      }
      batch.update(usersRef!.doc(targetUserId), updates);
      await batch.commit();
      return null;
    } catch (e) {
      return 'Erreur lors de la mise à jour du rôle: $e';
    }
  }

  /// Met à jour le rôle et la carte d'un utilisateur après validation d'un abonnement
  Future<void> updateUserFromSubscription({
    String? userId,
    required String email,
    required String newRole,
    required String newCardNumber,
  }) async {
    if (!_isInitialized || usersRef == null) return;
    try {
      final normalizedRole = UtilisateurModel.normalizeRole(newRole);
      if (userId != null && userId.trim().isNotEmpty) {
        final doc = await usersRef!.doc(userId).get();
        if (doc.exists) {
          await usersRef!.doc(userId).update({
            'role': normalizedRole,
            'numeroCarte': newCardNumber,
          });
          return;
        }
      }
      final cleanEmail = email.trim();
      if (cleanEmail.isEmpty) return;
      final snap = await usersRef!.where('email', isEqualTo: cleanEmail).limit(1).get();
      if (snap.docs.isNotEmpty) {
        await snap.docs.first.reference.update({
          'role': normalizedRole,
          'numeroCarte': newCardNumber,
        });
      }
    } catch (e) {
      debugPrint('Erreur mise à jour rôle utilisateur depuis abonnement: $e');
    }
  }

  /// Supprime un utilisateur de Firestore `utilisateurs`
  Future<String?> deleteUserFromFirestore(String userId) async {
    if (!_isInitialized || usersRef == null) return 'Firebase non initialisé.';
    try {
      await usersRef!.doc(userId).delete();
      return null;
    } catch (e) {
      return 'Erreur lors de la suppression: $e';
    }
  }

  /// Sync a new complaint to Firestore
  Future<void> saveComplaint(ComplaintModel complaint) async {
    if (!_isInitialized || complaintsRef == null) return;
    try {
      await complaintsRef!.doc(complaint.id).set(complaint.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing complaint to Firestore: $e');
    }
  }

  /// Sync a new repair to Firestore
  Future<void> saveRepair(RepairModel repair) async {
    if (!_isInitialized || repairsRef == null) return;
    try {
      await repairsRef!.doc(repair.id).set(repair.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing repair to Firestore: $e');
    }
  }

  /// Sync a new mission to Firestore
  Future<void> saveMission(MissionModel mission) async {
    if (!_isInitialized || missionsRef == null) return;
    try {
      await missionsRef!.doc(mission.id).set(mission.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing mission to Firestore: $e');
    }
  }

  /// Sync a new subscription application to Firestore
  Future<void> saveSubscription(SubscriptionApplicationModel sub) async {
    if (!_isInitialized || subscriptionsRef == null) return;
    try {
      await subscriptionsRef!.doc(sub.id).set(sub.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing subscription to Firestore: $e');
    }
  }

  /// Sync a station to Firestore
  Future<void> saveStation(StationModel station) async {
    if (!_isInitialized || stationsRef == null) return;
    try {
      await stationsRef!.doc(station.id).set({
        'name': station.name,
        'address': station.address,
        'capacity': station.capacity,
        'latitude': station.latitude,
        'longitude': station.longitude,
        'currentBikes': station.currentBikes,
        'code': station.code,
        'category': station.category,
        'brokenBikes': station.brokenBikes,
      });
    } catch (e) {
      debugPrint('Error writing station to Firestore: $e');
    }
  }

  /// Delete a station from Firestore
  Future<void> deleteStation(String stationId) async {
    if (!_isInitialized || stationsRef == null) return;
    try {
      await stationsRef!.doc(stationId).delete();
    } catch (e) {
      debugPrint('Error deleting station from Firestore: $e');
    }
  }

  /// Met à jour un vélo dans Firestore ('velos')
  Future<void> saveBike(BikeModel bike) async {
    if (!_isInitialized || bikesRef == null) return;
    try {
      await bikesRef!.doc(bike.id).set({
        'numeroSerie': bike.serialNumber,
        'serialNumber': bike.serialNumber,
        'couleur': bike.color,
        'codeType': bike.typeCode,
        'type': bike.type,
        'fournisseurId': bike.fournisseurId,
        'fournisseurNom': bike.supplier,
        'dateAcquisition': bike.dateAcquisition.toIso8601String(),
        'stationId': bike.stationId,
        'etat': bike.status.name,
        'status': bike.status.name,
        'decommissionReason': bike.decommissionReason,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing bike to Firestore: $e');
    }
  }

  /// Sync a rental movement to Firestore
  Future<void> saveMovement(RentalMovementModel movement) async {
    if (!_isInitialized || movementsRef == null) return;
    try {
      await movementsRef!.doc(movement.id).set({
        'bikeSerialNumber': movement.bikeSerialNumber,
        'userIdentifier': movement.userIdentifier,
        'userType': movement.userType,
        'stationId': movement.stationId,
        'type': movement.type,
        'timestamp': movement.timestamp.toIso8601String(),
        'durationMinutes': movement.durationMinutes,
      });
    } catch (e) {
      debugPrint('Error writing movement to Firestore: $e');
    }
  }

  /// Sync a route (itinéraire + ses 2..* étapes) to Firestore
  Future<void> saveRoute(RouteModel route) async {
    if (!_isInitialized || routesRef == null) return;
    try {
      await routesRef!.doc(route.id).set(route.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing route to Firestore: $e');
    }
  }

  /// Sync a CarteCourteDurée to Firestore
  Future<void> saveCarteCourteDuree(CarteModel carte) async {
    if (!_isInitialized || cartesCourteDureeRef == null) return;
    try {
      await cartesCourteDureeRef!.doc(carte.numero).set(carte.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing CarteCourteDuree to Firestore: $e');
    }
  }

  /// Sync a Technicien to Firestore
  Future<void> saveTechnicien(TechnicienModel tech) async {
    if (!_isInitialized || techniciensRef == null) return;
    try {
      await techniciensRef!.doc(tech.idTechnicien).set(tech.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing Technicien to Firestore: $e');
    }
  }

  /// Sync a TypeVélo to Firestore
  Future<void> saveTypeVelo(TypeVeloModel typeVelo) async {
    if (!_isInitialized || typesVeloRef == null) return;
    try {
      await typesVeloRef!.doc(typeVelo.codeType).set(typeVelo.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing TypeVelo to Firestore: $e');
    }
  }

  /// Delete a route from Firestore
  Future<void> deleteRoute(String routeId) async {
    if (!_isInitialized || routesRef == null) return;
    try {
      await routesRef!.doc(routeId).delete();
    } catch (e) {
      debugPrint('Error deleting route from Firestore: $e');
    }
  }

  /// Sync a rental (location) to Firestore
  Future<void> saveLocation(LocationModel location) async {
    if (!_isInitialized || locationsRef == null) return;
    try {
      await locationsRef!.doc(location.id).set(location.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing location to Firestore: $e');
    }
  }

  /// Enregistre une notification nécessaire dans Firestore
  Future<void> saveNotification(AppNotificationModel notif) async {
    if (!_isInitialized || notificationsRef == null) return;
    try {
      await notificationsRef!.doc(notif.id).set(notif.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error writing notification to Firestore: $e');
    }
  }

  /// Supprime définitivement une notification de Firestore
  Future<void> deleteNotification(String notifId) async {
    if (!_isInitialized || notificationsRef == null) return;
    try {
      await notificationsRef!.doc(notifId).delete();
    } catch (e) {
      debugPrint('Error deleting notification from Firestore: $e');
    }
  }

  /// Supprime définitivement un lot de notifications de Firestore
  Future<void> deleteNotifications(List<String> notifIds) async {
    if (!_isInitialized || notificationsRef == null || _firestore == null || notifIds.isEmpty) {
      return;
    }
    try {
      final batch = _firestore!.batch();
      for (final id in notifIds) {
        batch.delete(notificationsRef!.doc(id));
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Error deleting notifications batch from Firestore: $e');
    }
  }
}
