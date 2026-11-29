import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../models/app_models.dart';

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

  CollectionReference<Map<String, dynamic>>? get bikesRef =>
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

  /// Sync a new complaint to Firestore
  Future<void> saveComplaint(ComplaintModel complaint) async {
    if (!_isInitialized || complaintsRef == null) return;
    try {
      await complaintsRef!.doc(complaint.id).set({
        'bikeId': complaint.bikeId,
        'technicianName': complaint.technicianName,
        'diagnostic': complaint.diagnostic,
        'severity': complaint.severity,
        'date': complaint.date.toIso8601String(),
        'status': complaint.status.name,
      });
    } catch (e) {
      debugPrint('Error writing complaint to Firestore: $e');
    }
  }

  /// Sync a new repair to Firestore
  Future<void> saveRepair(RepairModel repair) async {
    if (!_isInitialized || repairsRef == null) return;
    try {
      await repairsRef!.doc(repair.id).set({
        'complaintId': repair.complaintId,
        'bikeId': repair.bikeId,
        'technicianName': repair.technicianName,
        'scheduledDate': repair.scheduledDate.toIso8601String(),
        'workshop': repair.workshop,
        'status': repair.status.name,
      });
    } catch (e) {
      debugPrint('Error writing repair to Firestore: $e');
    }
  }

  /// Sync a new mission to Firestore
  Future<void> saveMission(MissionModel mission) async {
    if (!_isInitialized || missionsRef == null) return;
    try {
      await missionsRef!.doc(mission.id).set({
        'routeId': mission.routeId,
        'truckId': mission.truckId,
        'technicianName': mission.technicianName,
        'type': mission.type,
        'date': mission.date.toIso8601String(),
        'status': mission.status.name,
        'bikesMoved': mission.bikesMoved,
      });
    } catch (e) {
      debugPrint('Error writing mission to Firestore: $e');
    }
  }

  /// Sync a new subscription application to Firestore
  Future<void> saveSubscription(SubscriptionApplicationModel sub) async {
    if (!_isInitialized || subscriptionsRef == null) return;
    try {
      await subscriptionsRef!.doc(sub.id).set({
        'fullName': sub.fullName,
        'cin': sub.cin,
        'email': sub.email,
        'phone': sub.phone,
        'formula': sub.formula,
        'applicationDate': sub.applicationDate.toIso8601String(),
        'status': sub.status.name,
        'generatedCardNumber': sub.generatedCardNumber,
      });
    } catch (e) {
      debugPrint('Error writing subscription to Firestore: $e');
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
}
