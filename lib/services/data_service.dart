import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/app_models.dart';
import 'firebase_service.dart';
import 'prefs_service.dart';

class VeloSfDataService extends ChangeNotifier {
  static final VeloSfDataService instance = VeloSfDataService._internal();
  final FirebaseService _firebase = FirebaseService.instance;

  VeloSfDataService._internal() {
    _initSampleData();
  }

  // Active current user role in the session
  UserRole _currentRole = UserRole.admin;
  UserRole get currentRole => _currentRole;

  void initFromPrefs() {
    final savedRole = PrefsService.instance.getUserRole();
    for (final r in UserRole.values) {
      if (r.name == savedRole) {
        _currentRole = r;
        notifyListeners();
        break;
      }
    }
  }

  void switchRole(UserRole role) {
    _currentRole = role;
    PrefsService.instance.setUserRole(role.name);
    notifyListeners();
  }

  // Collections
  final List<StationModel> _stations = [];
  final List<BikeModel> _bikes = [];
  final List<ComplaintModel> _complaints = [];
  final List<RepairModel> _repairs = [];
  final List<TruckModel> _trucks = [];
  final List<RouteModel> _routes = [];
  final List<MissionModel> _missions = [];
  final List<SubscriptionApplicationModel> _subscriptions = [];
  final List<RentalMovementModel> _movements = [];
  final List<LocationModel> _locations = [];
  final List<UsagerOccasionnelModel> _usagersOccasionnels = [];
  final List<PaiementModel> _paiements = [];
  final List<CarteModel> _cartes = [];
  final List<AppNotificationModel> _notifications = [];

  List<StationModel> get stations => List.unmodifiable(_stations);
  List<BikeModel> get bikes => List.unmodifiable(_bikes);
  List<ComplaintModel> get complaints => List.unmodifiable(_complaints);
  List<RepairModel> get repairs => List.unmodifiable(_repairs);
  List<TruckModel> get trucks => List.unmodifiable(_trucks);
  List<RouteModel> get routes => List.unmodifiable(_routes);
  List<MissionModel> get missions => List.unmodifiable(_missions);
  List<SubscriptionApplicationModel> get subscriptions => List.unmodifiable(_subscriptions);
  List<RentalMovementModel> get movements => List.unmodifiable(_movements);
  List<LocationModel> get locations => List.unmodifiable(_locations);
  List<UsagerOccasionnelModel> get usagersOccasionnels => List.unmodifiable(_usagersOccasionnels);
  List<PaiementModel> get paiements => List.unmodifiable(_paiements);
  List<CarteModel> get cartes => List.unmodifiable(_cartes);
  List<AppNotificationModel> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationsCount => _notifications.where((n) => !n.isRead).length;

  /// Retourne uniquement les notifications destinées au rôle actif.
  List<AppNotificationModel> notificationsForRole(UserRole role) {
    return _notifications
        .where((n) => n.targetRoles.isEmpty || n.targetRoles.contains(role))
        .toList();
  }

  /// Nombre de notifications non lues pour un rôle donné.
  int unreadCountForRole(UserRole role) {
    return _notifications
        .where((n) => !n.isRead && (n.targetRoles.isEmpty || n.targetRoles.contains(role)))
        .length;
  }

  /// Retourne les vélos disponibles pour une station donnée.
  /// Fait correspondre par ID de station, par nom (insensible à la casse) ou par code.
  /// Si la collection Firestore `velos` ne contient pas assez de documents pour cette station,
  /// génère des entrées synthétiques jusqu'à [station.currentBikes] pour permettre la location.
  List<BikeModel> getAvailableBikesForStation(String? stationId) {
    if (stationId == null) return [];

    // Trouver la station correspondante
    StationModel? station;
    try {
      station = _stations.firstWhere((s) => s.id == stationId);
    } catch (_) {
      return [];
    }

    final String stationName = station.name.toLowerCase().trim();
    final String? stationCode = station.code?.toLowerCase().trim();

    // Chercher les vélos Firestore qui correspondent à cette station
    final List<BikeModel> matched = _bikes.where((b) {
      final bId = b.stationId.toLowerCase().trim();
      return b.status == BikeStatus.disponible &&
          (bId == stationId.toLowerCase() ||
              bId == stationName ||
              (stationCode != null && stationCode.isNotEmpty && bId == stationCode));
    }).toList();

    // Si la collection velos n'a pas de docs pour cette station mais que currentBikes > 0,
    // générer des vélos synthétiques pour débloquer l'utilisateur
    final int targetCount = station.currentBikes;
    if (matched.length < targetCount) {
      final int toGenerate = targetCount - matched.length;
      // Préfixe court basé sur le nom de la station
      final String prefix = station.name
          .split(' ')
          .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
          .join()
          .replaceAll(RegExp(r'[^A-Z]'), '');
      final String safePrefix = prefix.isEmpty ? 'VL' : prefix;

      for (int i = 0; i < toGenerate; i++) {
        final String serial = '$safePrefix-${(matched.length + i + 1).toString().padLeft(2, '0')}';
        // Éviter les doublons si un synthétique existe déjà dans _bikes
        final bool alreadyExists = _bikes.any((b) => b.serialNumber == serial);
        if (!alreadyExists) {
          final synthetic = BikeModel(
            id: 'SYN-$stationId-$i',
            serialNumber: serial,
            color: 'Bleu',
            type: i % 3 == 0 ? 'Électrique' : (i % 3 == 1 ? 'VTT' : 'Ville'),
            supplier: 'VéloSF',
            stationId: stationId,
            status: BikeStatus.disponible,
          );
          _bikes.add(synthetic);
          matched.add(synthetic);
        } else {
          // Ajouter l'existant s'il n'est pas déjà dans matched
          final existing = _bikes.firstWhere((b) => b.serialNumber == serial);
          if (!matched.contains(existing)) matched.add(existing);
        }
      }
    }

    return matched;
  }

  StreamSubscription? _stationsSub;
  StreamSubscription? _bikesSub;
  StreamSubscription? _subsSub;
  StreamSubscription? _movementsSub;
  StreamSubscription? _routesSub;
  StreamSubscription? _missionsSub;
  StreamSubscription? _complaintsSub;
  StreamSubscription? _repairsSub;
  StreamSubscription? _locationsSub;
  StreamSubscription? _notificationsSub;
  bool _isLoadingStations = false;
  String? _lastFirestoreError;

  bool get isLoadingStations => _isLoadingStations;
  String? get lastFirestoreError => _lastFirestoreError;

  /// Démarre l'écoute en temps réel des collections Firestore
  void startFirestoreSync() {
    if (!_firebase.isInitialized) return;

    final stationsRef = _firebase.stationsRef;
    if (stationsRef != null) {
      _stationsSub?.cancel();
      _stationsSub = stationsRef.snapshots().listen(
        (snap) {
          _stations
            ..clear()
            ..addAll(snap.docs.map((doc) => StationModel.fromMap(doc.data(), doc.id)));
          _lastFirestoreError = null;
          _isLoadingStations = false;
          notifyListeners();
        },
        onError: (e) {
          _lastFirestoreError = e.toString();
          _isLoadingStations = false;
          debugPrint('Erreur flux Firestore Stations: $e');
          notifyListeners();
        },
      );
    }

    final bikesRef = _firebase.bikesRef;
    if (bikesRef != null) {
      _bikesSub?.cancel();
      _bikesSub = bikesRef.snapshots().listen(
        (snap) {
          _bikes
            ..clear()
            ..addAll(snap.docs.map((doc) => BikeModel.fromMap(doc.data(), doc.id)));
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore velos: $e');
        },
      );
    }

    final subsRef = _firebase.subscriptionsRef;
    if (subsRef != null) {
      _subsSub?.cancel();
      _subsSub = subsRef.snapshots().listen(
        (snap) {
          _subscriptions
            ..clear()
            ..addAll(snap.docs.map((doc) => SubscriptionApplicationModel.fromMap(doc.data(), doc.id)));
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore DemandesAbonnement: $e');
        },
      );
    }

    final movementsRef = _firebase.movementsRef;
    if (movementsRef != null) {
      _movementsSub?.cancel();
      _movementsSub = movementsRef.snapshots().listen(
        (snap) {
          final loaded = snap.docs
              .map((doc) => RentalMovementModel.fromMap(doc.data(), doc.id))
              .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
          if (loaded.isNotEmpty) {
            _movements
              ..clear()
              ..addAll(loaded);
            notifyListeners();
          }
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore Mouvements: $e');
        },
      );
    }

    final locationsRef = _firebase.locationsRef;
    if (locationsRef != null) {
      _locationsSub?.cancel();
      _locationsSub = locationsRef.snapshots().listen(
        (snap) {
          final loaded = snap.docs
              .map((doc) => LocationModel.fromMap(doc.data(), doc.id))
              .toList()
            ..sort((a, b) => b.dateHeureDebut.compareTo(a.dateHeureDebut));
          _locations
            ..clear()
            ..addAll(loaded);
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore Locations: $e');
        },
      );
    }

    final notificationsRef = _firebase.notificationsRef;
    if (notificationsRef != null) {
      _notificationsSub?.cancel();
      _notificationsSub = notificationsRef.snapshots().listen(
        (snap) {
          final loaded = snap.docs
              .map((doc) => AppNotificationModel.fromMap(doc.data(), doc.id))
              .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
          _notifications
            ..clear()
            ..addAll(loaded);
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore Notifications: $e');
        },
      );
    }

    final routesRef = _firebase.routesRef;
    if (routesRef != null) {
      _routesSub?.cancel();
      _routesSub = routesRef.snapshots().listen(
        (snap) {
          _routes
            ..clear()
            ..addAll(snap.docs.map((doc) => RouteModel.fromMap(doc.data(), doc.id)));
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore Itineraires: $e');
        },
      );
    }

    final missionsRef = _firebase.missionsRef;
    if (missionsRef != null) {
      _missionsSub?.cancel();
      _missionsSub = missionsRef.snapshots().listen(
        (snap) {
          _missions
            ..clear()
            ..addAll(snap.docs.map((doc) => MissionModel.fromMap(doc.data(), doc.id)));
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore OrdresDeMission: $e');
        },
      );
    }

    final complaintsRef = _firebase.complaintsRef;
    if (complaintsRef != null) {
      _complaintsSub?.cancel();
      _complaintsSub = complaintsRef.snapshots().listen(
        (snap) {
          _complaints
            ..clear()
            ..addAll(snap.docs.map((doc) => ComplaintModel.fromMap(doc.data(), doc.id)));
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore Reclamations: $e');
        },
      );
    }

    final repairsRef = _firebase.repairsRef;
    if (repairsRef != null) {
      _repairsSub?.cancel();
      _repairsSub = repairsRef.snapshots().listen(
        (snap) {
          _repairs
            ..clear()
            ..addAll(snap.docs.map((doc) => RepairModel.fromMap(doc.data(), doc.id)));
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore Reparations: $e');
        },
      );
    }
  }

  /// Charge les stations et les demandes d'abonnement depuis Cloud Firestore.
  /// Si Firestore est indisponible ou vide, les listes restent vides (pas de fausses données).
  Future<void> loadFromFirestore() async {
    if (!_firebase.isInitialized) {
      _lastFirestoreError = 'Firebase non initialisé.';
      notifyListeners();
      return;
    }
    _isLoadingStations = true;
    notifyListeners();
    try {
      final stationsRef = _firebase.stationsRef;
      if (stationsRef != null) {
        var stationsSnap = await stationsRef.get();
        if (stationsSnap.docs.isEmpty && _firebase.legacyStationsRef != null) {
          stationsSnap = await _firebase.legacyStationsRef!.get();
        }
        _stations.clear();
        for (final doc in stationsSnap.docs) {
          _stations.add(StationModel.fromMap(doc.data(), doc.id));
        }
      }

      final bikesRef = _firebase.bikesRef;
      if (bikesRef != null) {
        var bikesSnap = await bikesRef.get();
        if (bikesSnap.docs.isEmpty && _firebase.legacyBikesRef != null) {
          bikesSnap = await _firebase.legacyBikesRef!.get();
        }
        _bikes.clear();
        for (final doc in bikesSnap.docs) {
          _bikes.add(BikeModel.fromMap(doc.data(), doc.id));
        }
      }

      final subsRef = _firebase.subscriptionsRef;
      if (subsRef != null) {
        final subsSnap = await subsRef.get();
        _subscriptions.clear();
        for (final doc in subsSnap.docs) {
          _subscriptions.add(SubscriptionApplicationModel.fromMap(doc.data(), doc.id));
        }
      }

      final routesRef = _firebase.routesRef;
      if (routesRef != null) {
        final routesSnap = await routesRef.get();
        _routes.clear();
        for (final doc in routesSnap.docs) {
          _routes.add(RouteModel.fromMap(doc.data(), doc.id));
        }
      }

      final missionsRef = _firebase.missionsRef;
      if (missionsRef != null) {
        final missionsSnap = await missionsRef.get();
        _missions.clear();
        for (final doc in missionsSnap.docs) {
          _missions.add(MissionModel.fromMap(doc.data(), doc.id));
        }
      }

      final complaintsRef = _firebase.complaintsRef;
      if (complaintsRef != null) {
        final complaintsSnap = await complaintsRef.get();
        _complaints.clear();
        for (final doc in complaintsSnap.docs) {
          _complaints.add(ComplaintModel.fromMap(doc.data(), doc.id));
        }
      }

      final repairsRef = _firebase.repairsRef;
      if (repairsRef != null) {
        final repairsSnap = await repairsRef.get();
        _repairs.clear();
        for (final doc in repairsSnap.docs) {
          _repairs.add(RepairModel.fromMap(doc.data(), doc.id));
        }
      }

      final locationsRef = _firebase.locationsRef;
      if (locationsRef != null) {
        final locationsSnap = await locationsRef.get();
        _locations
          ..clear()
          ..addAll(locationsSnap.docs.map((doc) => LocationModel.fromMap(doc.data(), doc.id)))
          ..sort((a, b) => b.dateHeureDebut.compareTo(a.dateHeureDebut));
      }

      final notificationsRef = _firebase.notificationsRef;
      if (notificationsRef != null) {
        final notifSnap = await notificationsRef.get();
        _notifications
          ..clear()
          ..addAll(notifSnap.docs.map((doc) => AppNotificationModel.fromMap(doc.data(), doc.id)))
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      }

      _seedNecessaryNotificationsIfEmpty();

      final movementsRef = _firebase.movementsRef;
      if (movementsRef != null) {
        final movementsSnap = await movementsRef.get();
        final loaded = movementsSnap.docs
            .map((doc) => RentalMovementModel.fromMap(doc.data(), doc.id))
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        if (loaded.isNotEmpty) {
          _movements
            ..clear()
            ..addAll(loaded);
        }
      }

      _lastFirestoreError = null;
    } catch (e) {
      _lastFirestoreError = e.toString();
      debugPrint('Erreur lors du chargement depuis Firestore: $e');
    } finally {
      _isLoadingStations = false;
      notifyListeners();
    }
  }

  /// Génère uniquement les notifications nécessaires à partir des données réelles Firestore
  /// si aucune notification n'est encore enregistrée.
  void _seedNecessaryNotificationsIfEmpty() {
    if (_notifications.isNotEmpty) return;

    // 1. Alertes stations critiques réelles (Admin & Technicien)
    for (final s in _stations.where((s) => s.isCriticalEmpty)) {
      addNotification(
        title: 'Station sous-alimentée : ${s.name}',
        message: '${s.currentBikes}/${s.capacity} vélos disponibles. Rééquilibrage recommandé.',
        type: NotificationType.urgent,
        routeTarget: '/stations',
        targetRoles: const [UserRole.admin, UserRole.technician],
      );
    }

    for (final s in _stations.where((s) => s.isOverSaturated)) {
      addNotification(
        title: 'Station sursaturée : ${s.name}',
        message: '${s.currentBikes}/${s.capacity} places occupées. Délestage recommandé.',
        type: NotificationType.warning,
        routeTarget: '/routes',
        targetRoles: const [UserRole.admin, UserRole.technician],
      );
    }

    // 2. Réclamations ouvertes réelles (Technicien & Admin)
    final openComplaints = _complaints.where((c) => c.status == ComplaintStatus.ouverte).length;
    if (openComplaints > 0) {
      addNotification(
        title: '$openComplaints réclamation(s) ouverte(s)',
        message: 'Des pannes vélos nécessitent une intervention atelier.',
        type: NotificationType.urgent,
        routeTarget: '/maintenance',
        targetRoles: const [UserRole.technician, UserRole.admin],
      );
    }

    // 3. Demandes d'abonnement en attente (Admin)
    final pendingSubs = _subscriptions.where((s) => s.status == SubscriptionStatus.enAttente).length;
    if (pendingSubs > 0) {
      addNotification(
        title: '$pendingSubs demande(s) d\'abonnement en attente',
        message: 'Consultez l\'espace Inscriptions pour valider les dossiers.',
        type: NotificationType.info,
        routeTarget: '/subscriptions',
        targetRoles: const [UserRole.admin],
      );
    }

    // 4. Locations en cours réelles (Abonné / Occasionnel)
    for (final loc in _locations.where((l) => l.isEnCours)) {
      addNotification(
        title: 'Location en cours (${loc.veloSerialNumber})',
        message: 'Pensez à restituer le vélo dans une borne libre pour clôturer la location.',
        type: NotificationType.info,
        routeTarget: '/rental',
        targetRoles: [
          loc.userType == 'Occasionnel' ? UserRole.occasional : UserRole.subscriber,
        ],
      );
    }

    // 5. Information réseau en temps réel pour les clients s'il n'y a aucune alerte client
    final hasClientNotif = _notifications.any(
      (n) => n.targetRoles.contains(UserRole.subscriber) || n.targetRoles.contains(UserRole.occasional),
    );
    if (!hasClientNotif && _stations.isNotEmpty) {
      final totalBikes = _stations.fold<int>(0, (sum, s) => sum + s.currentBikes);
      addNotification(
        title: 'Réseau VÉLOSF opérationnel',
        message: '$totalBikes vélos disponibles sur ${_stations.length} stations à Sfax.',
        type: NotificationType.success,
        routeTarget: '/stations',
        targetRoles: const [UserRole.subscriber, UserRole.occasional],
      );
    }
  }

  void _initSampleData() {
    // Les stations, vélos, demandes d'abonnement, itinéraires, missions, réclamations
    // et réparations sont synchronisés directement avec Cloud Firestore via loadFromFirestore()
    // et startFirestoreSync(). Aucune donnée mock inutile dans le frontend.

    // Camions de régulation du réseau Sfax
    _trucks.addAll([
      TruckModel(
        id: 'TR-01',
        plateNumber: '182-TU-5412',
        modelName: 'Iveco Daily 35S15 (#C-04)',
        capacity: 18,
        currentLoad: 6,
      ),
      TruckModel(
        id: 'TR-02',
        plateNumber: '195-TU-8821',
        modelName: 'Renault Master L3H2 (#C-02)',
        capacity: 24,
        currentLoad: 0,
      ),
      TruckModel(
        id: 'TR-03',
        plateNumber: '221-TU-4019',
        modelName: 'Ford E-Transit 350 Élec (#C-07)',
        capacity: 16,
        currentLoad: 4,
      ),
    ]);

    // Sprint 2: Cartes initiales
    _cartes.addAll([
      CarteModel(
        numero: 'VS-2026-0481',
        type: 'Adhésion',
        dateEmission: DateTime.now().subtract(const Duration(days: 30)),
        dateExpiration: DateTime.now().add(const Duration(days: 335)),
        etat: 'Active',
        titulaireIdentifiant: '08765432',
      ),
      CarteModel(
        numero: 'CDD-2026-0012',
        type: 'Courte durée',
        dateEmission: DateTime.now().subtract(const Duration(hours: 1)),
        dateExpiration: DateTime.now().add(const Duration(hours: 23)),
        etat: 'Active',
        titulaireIdentifiant: '11223344',
      ),
    ]);

    // Sprint 2: Usagers occasionnels initiaux
    _usagersOccasionnels.addAll([
      UsagerOccasionnelModel(
        id: 'USG-001',
        nom: 'Trabelsi',
        prenom: 'Karim',
        pieceIdentite: '11223344',
        telephone: '98123456',
        stationDestinationId: 'ST-03',
        dureeHeures: 3,
        numeroCarte: 'CDD-2026-0012',
        dateEnregistrement: DateTime.now().subtract(const Duration(hours: 1)),
      ),
    ]);

    // Sprint 2: Locations initiales
    _locations.addAll([
      LocationModel(
        id: 'LOC-2026-01',
        dateHeureDebut: DateTime.now().subtract(const Duration(minutes: 50)),
        dureePrevueHeures: 2,
        statut: LocationStatus.enCours,
        veloSerialNumber: 'SF-1042',
        stationDepartId: 'ST-01',
        userIdentifier: 'VS-2026-0481',
        userType: 'Abonné',
        fraisExploitation: 0.0,
        garantie: 0.0,
      ),
      LocationModel(
        id: 'LOC-2026-02',
        dateHeureDebut: DateTime.now().subtract(const Duration(hours: 1)),
        dureePrevueHeures: 3,
        statut: LocationStatus.enCours,
        veloSerialNumber: 'SF-1015',
        stationDepartId: 'ST-04',
        userIdentifier: '11223344',
        userType: 'Occasionnel',
        fraisExploitation: 12.0,
        garantie: 50.0,
        carteCourteDuree: 'CDD-2026-0012',
      ),
    ]);

    // Sprint 2: Paiements initiaux
    _paiements.addAll([
      PaiementModel(
        id: 'PAY-2026-01',
        locationId: 'LOC-2026-02',
        fraisExploitation: 12.0,
        garantie: 50.0,
        montantTotal: 62.0,
        modePaiement: 'Carte Bancaire',
        datePaiement: DateTime.now().subtract(const Duration(hours: 1)),
        statutGarantie: 'Retenue',
      ),
    ]);
  }

  // ==========================================
  // GESTION DES NOTIFICATIONS
  // ==========================================

  void addNotification({
    required String title,
    required String message,
    NotificationType type = NotificationType.info,
    String? routeTarget,
    List<UserRole> targetRoles = const [],
  }) {
    final notif = AppNotificationModel(
      id: 'NOTIF-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: message,
      type: type,
      timestamp: DateTime.now(),
      routeTarget: routeTarget,
      targetRoles: targetRoles,
      isRead: false,
    );
    _notifications.insert(0, notif);
    _firebase.saveNotification(notif);
    notifyListeners();
  }

  void markNotificationAsRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1 && !_notifications[idx].isRead) {
      _notifications[idx].isRead = true;
      _firebase.saveNotification(_notifications[idx]);
      notifyListeners();
    }
  }

  void markAllNotificationsAsRead() {
    for (final n in _notifications) {
      if (!n.isRead) {
        n.isRead = true;
        _firebase.saveNotification(n);
      }
    }
    notifyListeners();
  }

  void markAllNotificationsAsReadForRole(UserRole role) {
    for (final n in _notifications) {
      if (!n.isRead && (n.targetRoles.isEmpty || n.targetRoles.contains(role))) {
        n.isRead = true;
        _firebase.saveNotification(n);
      }
    }
    notifyListeners();
  }

  /// Supprime définitivement une notification (mémoire + Firestore)
  Future<void> deleteNotification(String id) async {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
    await _firebase.deleteNotification(id);
  }

  void clearReadNotifications() {
    final ids = _notifications.where((n) => n.isRead).map((n) => n.id).toList();
    _notifications.removeWhere((n) => n.isRead);
    notifyListeners();
    _firebase.deleteNotifications(ids);
  }

  void clearReadNotificationsForRole(UserRole role) {
    final ids = _notifications
        .where((n) => n.isRead && (n.targetRoles.isEmpty || n.targetRoles.contains(role)))
        .map((n) => n.id)
        .toList();
    _notifications.removeWhere(
      (n) => n.isRead && (n.targetRoles.isEmpty || n.targetRoles.contains(role)),
    );
    notifyListeners();
    _firebase.deleteNotifications(ids);
  }

  // ==========================================
  // SPRINT 2: GESTION DES LOCATIONS (US 7 À 11)
  // ==========================================

  /// US 7: Louer un vélo pour un usager abonné
  /// Vérifie la disponibilité du vélo et de la borne, verrouille le vélo et initialise la location.
  Future<LocationModel?> louerVeloAbonne({
    required String veloSerialNumber,
    required String stationDepartId,
    required String userIdentifier,
    int dureeHeures = 2,
  }) async {
    final bikeIndex = _bikes.indexWhere((b) => b.serialNumber == veloSerialNumber);
    if (bikeIndex == -1) return null;
    final bike = _bikes[bikeIndex];
    if (bike.status != BikeStatus.disponible) return null;

    // Décrémenter les vélos de la station de départ
    final stIndex = _stations.indexWhere((s) => s.id == stationDepartId);
    if (stIndex != -1 && _stations[stIndex].currentBikes > 0) {
      _stations[stIndex].currentBikes--;
    }

    // Mettre à jour l'état du vélo
    bike.status = BikeStatus.loue;

    final location = LocationModel(
      id: 'LOC-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}',
      dateHeureDebut: DateTime.now(),
      dureePrevueHeures: dureeHeures,
      statut: LocationStatus.enCours,
      veloSerialNumber: veloSerialNumber,
      stationDepartId: stationDepartId,
      userIdentifier: userIdentifier,
      userType: 'Abonné',
      fraisExploitation: 0.0,
      garantie: 0.0,
    );

    _locations.insert(0, location);

    // Mouvement de location
    final mov = RentalMovementModel(
      id: 'MOV-${DateTime.now().millisecondsSinceEpoch}',
      bikeSerialNumber: veloSerialNumber,
      userIdentifier: userIdentifier,
      userType: 'Abonné',
      stationId: stationDepartId,
      type: 'Départ',
      timestamp: DateTime.now(),
      durationMinutes: 0,
    );
    _movements.insert(0, mov);
    if (stIndex != -1) {
      _firebase.saveStation(_stations[stIndex]);
    }
    _firebase.saveLocation(location);
    _firebase.saveMovement(mov);

    addNotification(
      title: 'Nouvelle location Abonné ($veloSerialNumber)',
      message: 'Vélo $veloSerialNumber déverrouillé par la carte $userIdentifier.',
      type: NotificationType.info,
      routeTarget: '/rental',
      targetRoles: const [UserRole.subscriber, UserRole.admin],
    );

    notifyListeners();
    return location;
  }

  /// US 8, 9, 10: Location usager occasionnel
  /// Enregistre l'identité, calcule les frais (4 DT/h + 50 DT caution), encaisse le paiement,
  /// attribue la carte courte durée (CDD) et déverrouille le vélo.
  Future<LocationModel?> louerVeloOccasionnel({
    required String nom,
    required String prenom,
    required String pieceIdentite,
    required String telephone,
    required String stationDepartId,
    required String stationDestinationId,
    required int dureeHeures,
    required String veloSerialNumber,
    required String modePaiement,
  }) async {
    final bikeIndex = _bikes.indexWhere((b) => b.serialNumber == veloSerialNumber);
    if (bikeIndex == -1) return null;
    final bike = _bikes[bikeIndex];
    if (bike.status != BikeStatus.disponible) return null;

    // Calcul des frais selon la durée : 4 DT par heure + 50 DT garantie de sécurité
    final double frais = dureeHeures * 4.0;
    const double caution = 50.0;
    final double total = frais + caution;

    // Attribution d'une carte courte durée (US 10)
    final carteNum = 'CDD-2026-${(1000 + _cartes.length).toString()}';
    final carte = CarteModel(
      numero: carteNum,
      type: 'Courte durée',
      dateEmission: DateTime.now(),
      dateExpiration: DateTime.now().add(Duration(hours: dureeHeures + 24)),
      etat: 'Active',
      titulaireIdentifiant: pieceIdentite,
    );
    _cartes.insert(0, carte);

    // Enregistrement de l'usager occasionnel (US 8)
    final usager = UsagerOccasionnelModel(
      id: 'USG-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      nom: nom,
      prenom: prenom,
      pieceIdentite: pieceIdentite,
      telephone: telephone,
      stationDestinationId: stationDestinationId,
      dureeHeures: dureeHeures,
      numeroCarte: carteNum,
      dateEnregistrement: DateTime.now(),
    );
    _usagersOccasionnels.insert(0, usager);

    // Décrémenter les vélos de la station de départ
    final stIndex = _stations.indexWhere((s) => s.id == stationDepartId);
    if (stIndex != -1 && _stations[stIndex].currentBikes > 0) {
      _stations[stIndex].currentBikes--;
    }

    // Déverrouillage vélo
    bike.status = BikeStatus.loue;

    // Création de la location
    final locationId = 'LOC-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
    final location = LocationModel(
      id: locationId,
      dateHeureDebut: DateTime.now(),
      dureePrevueHeures: dureeHeures,
      statut: LocationStatus.enCours,
      veloSerialNumber: veloSerialNumber,
      stationDepartId: stationDepartId,
      userIdentifier: pieceIdentite,
      userType: 'Occasionnel',
      fraisExploitation: frais,
      garantie: caution,
      carteCourteDuree: carteNum,
    );
    _locations.insert(0, location);

    // Enregistrement du paiement (US 9)
    final paiement = PaiementModel(
      id: 'PAY-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}',
      locationId: locationId,
      fraisExploitation: frais,
      garantie: caution,
      montantTotal: total,
      modePaiement: modePaiement,
      datePaiement: DateTime.now(),
      statutGarantie: 'Retenue',
    );
    _paiements.insert(0, paiement);

    // Mouvement
    final mov = RentalMovementModel(
      id: 'MOV-${DateTime.now().millisecondsSinceEpoch}',
      bikeSerialNumber: veloSerialNumber,
      userIdentifier: '$prenom $nom ($carteNum)',
      userType: 'Occasionnel',
      stationId: stationDepartId,
      type: 'Départ',
      timestamp: DateTime.now(),
      durationMinutes: 0,
    );
    _movements.insert(0, mov);
    if (stIndex != -1) {
      _firebase.saveStation(_stations[stIndex]);
    }
    _firebase.saveLocation(location);
    _firebase.saveMovement(mov);

    addNotification(
      title: 'Pass Occasionnel activé ($veloSerialNumber)',
      message: 'Vélo $veloSerialNumber déverrouillé par $prenom $nom ($carteNum).',
      type: NotificationType.info,
      routeTarget: '/rental',
      targetRoles: const [UserRole.occasional, UserRole.admin],
    );

    notifyListeners();
    return location;
  }

  /// US 11: Trouver les stations les plus proches ordonnées par distance (Haversine)
  /// Permet de recommander automatiquement une station avec borne libre.
  List<StationModel> stationsLesPlusProches({
    required double targetLat,
    required double targetLng,
    bool onlyWithAvailableSlot = true,
  }) {
    final list = _stations.where((s) {
      if (onlyWithAvailableSlot) {
        return s.hasAvailableSlot;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      final distA = a.distanceTo(targetLat, targetLng);
      final distB = b.distanceTo(targetLat, targetLng);
      return distA.compareTo(distB);
    });

    return list;
  }

  /// US 11: Restitution et dépôt du vélo par un abonné à une borne d'attache
  /// Clôture la location en cours, incrémente les vélos de la station d'arrivée
  /// et enregistre le mouvement de retour.
  Future<bool> deposerVeloAbonne({
    required String locationId,
    required String stationArriveeId,
  }) async {
    final locIndex = _locations.indexWhere((l) => l.id == locationId);
    if (locIndex == -1) return false;
    final location = _locations[locIndex];

    final stIndex = _stations.indexWhere((s) => s.id == stationArriveeId);
    if (stIndex == -1) return false;
    final station = _stations[stIndex];

    if (!station.hasAvailableSlot) return false;

    // Clôture de la location
    final now = DateTime.now();
    location.statut = LocationStatus.terminee;
    location.dateHeureFin = now;
    location.stationArriveeId = stationArriveeId;

    // Remise du vélo en disponible dans la station d'arrivée
    final bikeIndex = _bikes.indexWhere((b) => b.serialNumber == location.veloSerialNumber);
    if (bikeIndex != -1) {
      _bikes[bikeIndex].status = BikeStatus.disponible;
      _bikes[bikeIndex].stationId = stationArriveeId;
    }

    // Incrémenter les vélos de la station
    station.currentBikes++;

    final durationMinutes = now.difference(location.dateHeureDebut).inMinutes;

    final mov = RentalMovementModel(
      id: 'MOV-${DateTime.now().millisecondsSinceEpoch}',
      bikeSerialNumber: location.veloSerialNumber,
      userIdentifier: location.userIdentifier,
      userType: location.userType,
      stationId: stationArriveeId,
      type: 'Arrivée',
      timestamp: now,
      durationMinutes: durationMinutes > 0 ? durationMinutes : 1,
    );
    _movements.insert(0, mov);
    _firebase.saveStation(station);
    _firebase.saveLocation(location);
    if (bikeIndex != -1 && !_bikes[bikeIndex].id.startsWith('SYN-')) {
      _firebase.saveBike(_bikes[bikeIndex]);
    }
    _firebase.saveMovement(mov);

    addNotification(
      title: 'Vélo restitué (${location.veloSerialNumber})',
      message: 'Location terminée à la station ${station.name}.',
      type: NotificationType.success,
      routeTarget: '/rental',
      targetRoles: [
        location.userType == 'Occasionnel' ? UserRole.occasional : UserRole.subscriber,
        UserRole.admin,
      ],
    );

    notifyListeners();
    return true;
  }

  /// Récupérer la location active pour un usager (par numéro de carte ou CIN)
  LocationModel? getActiveRentalForUser(String userIdentifier) {
    try {
      return _locations.firstWhere(
        (l) => l.isEnCours && (l.userIdentifier == userIdentifier || l.carteCourteDuree == userIdentifier),
      );
    } catch (_) {
      return null;
    }
  }

  // --- SPRINT 3 BLOC A: RESTITUTION & DEFECTIVE BIKE ---

  // US 12: Rendre le vélo et la carte pour récupérer la garantie
  void returnOccasionalBike({
    required String bikeSerialNumber,
    required String targetStationId,
    required String cardId,
  }) {
    final bikeIndex = _bikes.indexWhere((b) => b.serialNumber == bikeSerialNumber);
    if (bikeIndex != -1) {
      _bikes[bikeIndex].status = BikeStatus.disponible;
      _bikes[bikeIndex].stationId = targetStationId;
    }

    final stationIndex = _stations.indexWhere((s) => s.id == targetStationId);
    if (stationIndex != -1) {
      _stations[stationIndex].currentBikes++;
      _firebase.saveStation(_stations[stationIndex]);
    }

    final mov = RentalMovementModel(
      id: 'MOV-${DateTime.now().millisecondsSinceEpoch}',
      bikeSerialNumber: bikeSerialNumber,
      userIdentifier: 'Carte Pass #$cardId',
      userType: 'Occasionnel',
      stationId: targetStationId,
      type: 'Arrivée (Restitution garantie)',
      timestamp: DateTime.now(),
      durationMinutes: 30,
    );
    _movements.insert(0, mov);
    _firebase.saveMovement(mov);
    addNotification(
      title: 'Restitution & Caution remboursée ($bikeSerialNumber)',
      message: 'Vélo $bikeSerialNumber restitué (Carte #$cardId). Caution de 50 DT débloquée.',
      type: NotificationType.success,
      routeTarget: '/return',
      targetRoles: const [UserRole.occasional, UserRole.admin],
    );
    notifyListeners();
  }

  // US 29: Restituer un vélo en mauvais état et en choisir un autre
  void returnDefectiveBikeAndExchange({
    required String defectiveBikeSerial,
    required String replacementBikeSerial,
    required String stationId,
    required String diagnostic,
  }) {
    // 1. Mark defective bike as enPanne
    final defectiveIndex = _bikes.indexWhere((b) => b.serialNumber == defectiveBikeSerial);
    if (defectiveIndex != -1) {
      _bikes[defectiveIndex].status = BikeStatus.enPanne;
      _bikes[defectiveIndex].stationId = stationId;

      // Automatically create a complaint
      final complaint = ComplaintModel(
        id: 'REC-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
        bikeId: _bikes[defectiveIndex].id,
        technicianName: 'Signalement Client',
        diagnostic: diagnostic,
        severity: 'Avertissement',
        date: DateTime.now(),
        status: ComplaintStatus.ouverte,
      );
      _complaints.insert(0, complaint);
      _firebase.saveComplaint(complaint);
    }

    // 2. Mark replacement bike as loue
    final replaceIndex = _bikes.indexWhere((b) => b.serialNumber == replacementBikeSerial);
    if (replaceIndex != -1) {
      _bikes[replaceIndex].status = BikeStatus.loue;
    }

    _movements.insert(
      0,
      RentalMovementModel(
        id: 'MOV-${DateTime.now().millisecondsSinceEpoch}',
        bikeSerialNumber: replacementBikeSerial,
        userIdentifier: 'Abonné (Échange vélo)',
        userType: 'Abonné',
        stationId: stationId,
        type: 'Échange après panne',
        timestamp: DateTime.now(),
        durationMinutes: 0,
      ),
    );
    addNotification(
      title: 'Échange vélo défectueux ($defectiveBikeSerial → $replacementBikeSerial)',
      message: 'Panne signalée ($diagnostic). Vélo de remplacement $replacementBikeSerial déverrouillé.',
      type: NotificationType.warning,
      routeTarget: '/return',
      targetRoles: const [UserRole.subscriber, UserRole.occasional, UserRole.technician, UserRole.admin],
    );
    notifyListeners();
  }

  // --- SPRINT 3 BLOC B: MAINTENANCE & INSPECTION ---

  // US 13: Contrôle journalier & création réclamation
  void createDailyInspectionComplaint({
    required String bikeId,
    required String technicianName,
    required String diagnostic,
    required String severity,
  }) {
    final complaint = ComplaintModel(
      id: 'REC-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      bikeId: bikeId,
      technicianName: technicianName,
      diagnostic: diagnostic,
      severity: severity,
      date: DateTime.now(),
      status: ComplaintStatus.ouverte,
    );
    _complaints.insert(0, complaint);
    _firebase.saveComplaint(complaint);

    // Update bike status to enPanne
    final bIndex = _bikes.indexWhere((b) => b.id == bikeId);
    if (bIndex != -1) {
      _bikes[bIndex].status = BikeStatus.enPanne;
    }
    addNotification(
      title: 'Nouvelle réclamation ($severity)',
      message: 'Vélo $bikeId signalé en panne par $technicianName : $diagnostic',
      type: severity == 'Critique' ? NotificationType.urgent : NotificationType.warning,
      routeTarget: '/maintenance',
      targetRoles: const [UserRole.admin, UserRole.technician],
    );
    notifyListeners();
  }

  // US 15: Planifier une action de réparation
  void scheduleRepair({
    required String complaintId,
    required String technicianName,
    required DateTime scheduledDate,
    required String workshop,
  }) {
    final cIndex = _complaints.indexWhere((c) => c.id == complaintId);
    if (cIndex != -1) {
      _complaints[cIndex].status = ComplaintStatus.planifiee;
      final repair = RepairModel(
        id: 'REP-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
        complaintId: complaintId,
        bikeId: _complaints[cIndex].bikeId,
        technicianName: technicianName,
        scheduledDate: scheduledDate,
        workshop: workshop,
        status: RepairStatus.planifiee,
      );
      _repairs.insert(0, repair);
      _firebase.saveRepair(repair);
      addNotification(
        title: 'Réparation planifiée (${repair.bikeId})',
        message: 'Assignée à $technicianName — $workshop.',
        type: NotificationType.info,
        routeTarget: '/maintenance',
        targetRoles: const [UserRole.technician, UserRole.admin],
      );
      notifyListeners();
    }
  }

  // US 16: Récupération du vélo vers l'atelier
  void pickupBikeForRepair(String repairId) {
    final rIndex = _repairs.indexWhere((r) => r.id == repairId);
    if (rIndex != -1) {
      _repairs[rIndex].status = RepairStatus.enCours;
      final bIndex = _bikes.indexWhere((b) => b.id == _repairs[rIndex].bikeId);
      if (bIndex != -1) {
        _bikes[bIndex].status = BikeStatus.enReparation;
      }
      notifyListeners();
    }
  }

  // US 17: Clôturer réparation et remettre le vélo disponible
  void closeRepair(String repairId, String returnStationId) {
    final rIndex = _repairs.indexWhere((r) => r.id == repairId);
    if (rIndex != -1) {
      _repairs[rIndex].status = RepairStatus.terminee;
      _repairs[rIndex].closedDate = DateTime.now();

      final cIndex = _complaints.indexWhere((c) => c.id == _repairs[rIndex].complaintId);
      if (cIndex != -1) {
        _complaints[cIndex].status = ComplaintStatus.traitee;
      }

      final bIndex = _bikes.indexWhere((b) => b.id == _repairs[rIndex].bikeId);
      if (bIndex != -1) {
        _bikes[bIndex].status = BikeStatus.disponible;
        _bikes[bIndex].stationId = returnStationId;
      }

      final sIndex = _stations.indexWhere((s) => s.id == returnStationId);
      if (sIndex != -1) {
        _stations[sIndex].currentBikes++;
      }
      addNotification(
        title: 'Réparation clôturée (${_repairs[rIndex].bikeId})',
        message: 'Vélo remis en service à la station $returnStationId.',
        type: NotificationType.success,
        routeTarget: '/maintenance',
        targetRoles: const [UserRole.admin, UserRole.technician],
      );
      notifyListeners();
    }
  }

  // US 28: Déclarer un vélo hors service (Amorti / Accidenté)
  void decommissionBike(String bikeId, String reason) {
    final bIndex = _bikes.indexWhere((b) => b.id == bikeId);
    if (bIndex != -1) {
      _bikes[bIndex].status = BikeStatus.horsService;
      _bikes[bIndex].decommissionReason = reason;
      addNotification(
        title: 'Vélo mis hors service ($bikeId)',
        message: 'Motif : $reason.',
        type: NotificationType.warning,
        routeTarget: '/maintenance',
        targetRoles: const [UserRole.admin],
      );
      notifyListeners();
    }
  }

  // --- SPRINT 3 BLOC C: ITINÉRAIRES & MISSIONS ---

  // US 19: CRUD Itinéraire
  void addRoute({
    required String name,
    required String sourceStationId,
    required String destStationId,
    required String truckId,
    required double distanceKm,
    required int estimatedMinutes,
  }) {
    final route = RouteModel(
      id: 'RT-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      name: name,
      sourceStationId: sourceStationId,
      destStationId: destStationId,
      truckId: truckId,
      distanceKm: distanceKm,
      estimatedMinutes: estimatedMinutes,
    );
    _routes.add(route);
    _firebase.saveRoute(route);
    notifyListeners();
  }

  void deleteRoute(String routeId) {
    _routes.removeWhere((r) => r.id == routeId);
    _firebase.deleteRoute(routeId);
    notifyListeners();
  }

  // US 20: Affecter un ordre de mission
  void assignMission({
    required String routeId,
    required String truckId,
    required String technicianName,
    required String type,
  }) {
    final mission = MissionModel(
      id: 'OM-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      routeId: routeId,
      truckId: truckId,
      technicianName: technicianName,
      type: type,
      date: DateTime.now(),
      status: MissionStatus.affectee,
    );
    _missions.insert(0, mission);
    _firebase.saveMission(mission);
    addNotification(
      title: 'Nouvel ordre de mission (${mission.id})',
      message: '$type — Technicien : $technicianName (Camion $truckId).',
      type: NotificationType.info,
      routeTarget: '/routes',
      targetRoles: const [UserRole.technician, UserRole.admin],
    );
    notifyListeners();
  }

  // US 21, 22, 23, 24, 25: Exécuter mission & déplacer vélos
  void startMission(String missionId) {
    final mIndex = _missions.indexWhere((m) => m.id == missionId);
    if (mIndex != -1) {
      _missions[mIndex].status = MissionStatus.enCours;
      notifyListeners();
    }
  }

  void completeMissionAndMoveBikes({
    required String missionId,
    required int countToMove,
  }) {
    final mIndex = _missions.indexWhere((m) => m.id == missionId);
    if (mIndex != -1) {
      final mission = _missions[mIndex];
      final route = _routes.firstWhere((r) => r.id == mission.routeId);

      final srcIndex = _stations.indexWhere((s) => s.id == route.sourceStationId);
      final dstIndex = _stations.indexWhere((s) => s.id == route.destStationId);

      if (srcIndex != -1 && dstIndex != -1) {
        final actualMove = _stations[srcIndex].currentBikes >= countToMove
            ? countToMove
            : _stations[srcIndex].currentBikes;

        _stations[srcIndex].currentBikes -= actualMove;
        _stations[dstIndex].currentBikes += actualMove;
        mission.bikesMoved += actualMove;
      }

      mission.status = MissionStatus.terminee;
      addNotification(
        title: 'Mission terminée (${mission.id})',
        message: '${mission.bikesMoved} vélo(s) transféré(s) par ${mission.technicianName}.',
        type: NotificationType.success,
        routeTarget: '/routes',
        targetRoles: const [UserRole.admin, UserRole.technician],
      );
      notifyListeners();
    }
  }

  // --- SPRINT 3 BLOC D: ABONNEMENTS & SUIVI ---

  // US 26: Demande d'abonnement
  void submitSubscriptionApplication({
    required String fullName,
    required String cin,
    required String email,
    required String phone,
    required String formula,
    required String desiredPin,
  }) {
    final sub = SubscriptionApplicationModel(
      id: 'SUB-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      fullName: fullName,
      cin: cin,
      email: email,
      phone: phone,
      formula: formula,
      desiredPin: desiredPin,
      applicationDate: DateTime.now(),
      status: SubscriptionStatus.enAttente,
    );
    _subscriptions.insert(0, sub);
    _firebase.saveSubscription(sub);
    addNotification(
      title: 'Nouvelle demande d\'abonnement',
      message: '$fullName ($formula) en attente de validation.',
      type: NotificationType.info,
      routeTarget: '/subscriptions',
      targetRoles: const [UserRole.admin, UserRole.subscriber],
    );
    notifyListeners();
  }

  // US 27: Accepter ou refuser une demande d'inscription
  void processSubscriptionApplication(String applicationId, bool accept) {
    final subIndex = _subscriptions.indexWhere((s) => s.id == applicationId);
    if (subIndex != -1) {
      if (accept) {
        _subscriptions[subIndex].status = SubscriptionStatus.acceptee;
        final cardNum = 'VS-2026-${(1000 + _subscriptions.length).toString()}';
        _subscriptions[subIndex].generatedCardNumber = cardNum;
        addNotification(
          title: 'Abonnement approuvé ($cardNum)',
          message: 'La demande de ${_subscriptions[subIndex].fullName} a été acceptée.',
          type: NotificationType.success,
          routeTarget: '/subscriptions',
          targetRoles: const [UserRole.subscriber, UserRole.admin],
        );
      } else {
        _subscriptions[subIndex].status = SubscriptionStatus.refusee;
        addNotification(
          title: 'Demande d\'abonnement refusée',
          message: 'La demande de ${_subscriptions[subIndex].fullName} n\'a pas été retenue.',
          type: NotificationType.warning,
          routeTarget: '/subscriptions',
          targetRoles: const [UserRole.subscriber, UserRole.admin],
        );
      }
      _firebase.saveSubscription(_subscriptions[subIndex]);
      notifyListeners();
    }
  }

  // ==========================================
  // GESTION DES STATIONS (Responsable / Admin)
  // ==========================================

  void addStation({
    required String name,
    required String address,
    required int capacity,
    required int currentBikes,
    String? code,
    String category = 'CENTRE VILLE',
  }) {
    final id = 'ST-${(_stations.length + 13).toString().padLeft(2, '0')}';
    final station = StationModel(
      id: id,
      name: name.trim(),
      address: address.trim(),
      capacity: capacity,
      latitude: 34.7400 + (_stations.length * 0.004),
      longitude: 10.7600 + (_stations.length * 0.003),
      currentBikes: currentBikes.clamp(0, capacity),
      code: (code != null && code.trim().isNotEmpty) ? code.trim() : 'SFX-${100 + _stations.length}',
      category: category.trim().isEmpty ? 'CENTRE VILLE' : category.trim(),
      lastUpdate: 'À l\'instant',
    );
    _stations.insert(0, station);
    _firebase.saveStation(station);
    addNotification(
      title: 'Nouvelle station ajoutée',
      message: '${station.name} ($capacity places) ajoutée au réseau.',
      type: NotificationType.success,
      routeTarget: '/stations',
      targetRoles: const [UserRole.admin, UserRole.technician],
    );
    notifyListeners();
  }

  void updateStation({
    required String id,
    required String name,
    required String address,
    required int capacity,
    required int currentBikes,
    String? category,
  }) {
    final idx = _stations.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    final old = _stations[idx];
    final updated = StationModel(
      id: old.id,
      name: name.trim(),
      address: address.trim(),
      capacity: capacity,
      latitude: old.latitude,
      longitude: old.longitude,
      currentBikes: currentBikes.clamp(0, capacity),
      code: old.code,
      category: category ?? old.category,
      brokenBikes: old.brokenBikes,
      lastUpdate: 'À l\'instant',
    );
    _stations[idx] = updated;
    _firebase.saveStation(updated);
    notifyListeners();
  }

  void deleteStation(String id) {
    _stations.removeWhere((s) => s.id == id);
    _firebase.deleteStation(id);
    notifyListeners();
  }
}
