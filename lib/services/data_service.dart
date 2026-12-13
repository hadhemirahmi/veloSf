import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/app_models.dart';
import '../models/utilisateur_model.dart';
import 'firebase_service.dart';
import 'prefs_service.dart';

class VeloSfDataService extends ChangeNotifier {
  static final VeloSfDataService instance = VeloSfDataService._internal();
  final FirebaseService _firebase = FirebaseService.instance;

  VeloSfDataService._internal() {
    _initSampleData();
  }

  // Active current user role in the session
  UserRole _currentRole = UserRole.subscriber;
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
  final List<TypeVeloModel> _bikeTypes = [];
  final List<TechnicienModel> _technicians = [];
  final List<UtilisateurModel> _users = [];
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
  List<TypeVeloModel> get bikeTypes => List.unmodifiable(_bikeTypes);
  List<TechnicienModel> get technicians => List.unmodifiable(_technicians);
  List<UtilisateurModel> get users => List.unmodifiable(_users);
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
  StreamSubscription? _usersSub;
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

    final usersRef = _firebase.usersRef;
    if (usersRef != null) {
      _usersSub?.cancel();
      _usersSub = usersRef.snapshots().listen(
        (snap) {
          _users
            ..clear()
            ..addAll(snap.docs.map((doc) => UtilisateurModel.fromMap(doc.data(), doc.id)));
          _syncTechniciansFromUsers();
          notifyListeners();
        },
        onError: (e) {
          debugPrint('Erreur flux Firestore utilisateurs: $e');
        },
      );
    }
  }

  void _syncTechniciansFromUsers({List<TechnicienModel> extraTechs = const []}) {
    final Map<String, TechnicienModel> byId = {};
    for (final u in _users) {
      if (u.isTechnicien) {
        byId[u.id] = TechnicienModel(
          idTechnicien: u.id,
          nom: u.nom,
          prenom: u.prenom,
          specialite: 'Technicien (${u.numeroCarte})',
        );
      }
    }
    for (final t in extraTechs) {
      byId.putIfAbsent(t.idTechnicien, () => t);
    }
    _technicians
      ..clear()
      ..addAll(byId.values);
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

      final typesVeloRef = _firebase.typesVeloRef;
      if (typesVeloRef != null) {
        final typesSnap = await typesVeloRef.get();
        if (typesSnap.docs.isNotEmpty) {
          _bikeTypes
            ..clear()
            ..addAll(typesSnap.docs.map((doc) => TypeVeloModel.fromMap(doc.data(), doc.id)));
        }
      }

      final usersRef = _firebase.usersRef;
      if (usersRef != null) {
        final usersSnap = await usersRef.get();
        _users
          ..clear()
          ..addAll(usersSnap.docs.map((doc) => UtilisateurModel.fromMap(doc.data(), doc.id)));
      }

      final List<TechnicienModel> extraTechs = [];
      final techRef = _firebase.techniciensRef;
      if (techRef != null) {
        final techSnap = await techRef.get();
        extraTechs.addAll(
          techSnap.docs.map((doc) => TechnicienModel.fromMap(doc.data(), doc.id)),
        );
      }
      _syncTechniciansFromUsers(extraTechs: extraTechs);

      final cartesRef = _firebase.cartesCourteDureeRef;
      if (cartesRef != null) {
        final cartesSnap = await cartesRef.get();
        for (final doc in cartesSnap.docs) {
          final parsed = CarteModel.fromMap(doc.data(), doc.id);
          final idx = _cartes.indexWhere((c) => c.numero == parsed.numero);
          if (idx != -1) {
            _cartes[idx] = parsed;
          } else {
            _cartes.insert(0, parsed);
          }
        }
      }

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

    // Types de vélos (Diagramme : TypeVélo)
    _bikeTypes.addAll(TypeVeloModel.defaultTypes);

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
    String? utilisateurId,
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

    // Mettre à jour l'état du vélo (0..1 Station : vide pendant la location)
    bike.status = BikeStatus.loue;
    bike.stationId = '';
    if (!bike.id.startsWith('SYN-')) {
      _firebase.saveBike(bike);
    }

    final location = LocationModel(
      id: 'LOC-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}',
      dateHeureDebut: DateTime.now(),
      dureePrevueHeures: dureeHeures,
      statut: LocationStatus.enCours,
      veloSerialNumber: veloSerialNumber,
      stationDepartId: stationDepartId,
      utilisateurId: utilisateurId,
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
    String? utilisateurId,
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

    // Attribution d'une carte courte durée (US 10 & Diagramme CarteCourteDurée)
    final locationId = 'LOC-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
    final carteNum = generateCardNumberForFormula('Pass Courte Durée');
    final carte = CarteModel(
      numero: carteNum,
      type: 'Courte durée',
      dateEmission: DateTime.now(),
      dateExpiration: DateTime.now().add(Duration(hours: dureeHeures + 24)),
      dureeHeures: dureeHeures,
      fraisExploitation: frais,
      montantGarantie: caution,
      etat: 'Active',
      titulaireIdentifiant: pieceIdentite,
      locationId: locationId,
    );
    _cartes.insert(0, carte);
    _firebase.saveCarteCourteDuree(carte);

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

    // Déverrouillage vélo (0..1 Station : vide pendant la location)
    bike.status = BikeStatus.loue;
    bike.stationId = '';
    if (!bike.id.startsWith('SYN-')) {
      _firebase.saveBike(bike);
    }

    // Création de la location
    final location = LocationModel(
      id: locationId,
      dateHeureDebut: DateTime.now(),
      dureePrevueHeures: dureeHeures,
      statut: LocationStatus.enCours,
      veloSerialNumber: veloSerialNumber,
      stationDepartId: stationDepartId,
      utilisateurId: utilisateurId,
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

  /// Retourne toutes les locations si [isAdmin] est vrai,
  /// sinon uniquement les locations appartenant à [user].
  List<LocationModel> locationsForUser(UtilisateurModel? user, {required bool isAdmin}) {
    if (isAdmin) return locations;
    if (user == null) return const [];

    final userKeys = <String>{
      if (user.numeroCarte.trim().isNotEmpty) user.numeroCarte.trim().toLowerCase(),
      if (user.cin.trim().isNotEmpty) user.cin.trim().toLowerCase(),
      if (user.email.trim().isNotEmpty) user.email.trim().toLowerCase(),
    };

    for (final s in _subscriptions) {
      final belongsToUser = (s.userId != null && s.userId == user.id) ||
          (user.email.trim().isNotEmpty &&
              s.email.trim().toLowerCase() == user.email.trim().toLowerCase());
      if (belongsToUser) {
        if (s.generatedCardNumber != null && s.generatedCardNumber!.trim().isNotEmpty) {
          userKeys.add(s.generatedCardNumber!.trim().toLowerCase());
        }
        if (s.cin.trim().isNotEmpty) {
          userKeys.add(s.cin.trim().toLowerCase());
        }
      }
    }

    final cleanKeys = userKeys.where((k) => k.length >= 3).toSet();
    return _locations.where((l) {
      if (l.utilisateurId != null && l.utilisateurId == user.id) return true;
      final idLower = l.userIdentifier.trim().toLowerCase();
      final cardLower = l.carteCourteDuree?.trim().toLowerCase() ?? '';
      return cleanKeys.any((k) => idLower == k || cardLower == k);
    }).toList();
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
    final now = DateTime.now();
    final bikeIndex = _bikes.indexWhere((b) => b.serialNumber == bikeSerialNumber);
    if (bikeIndex != -1) {
      _bikes[bikeIndex].status = BikeStatus.disponible;
      _bikes[bikeIndex].stationId = targetStationId;
      if (!_bikes[bikeIndex].id.startsWith('SYN-')) {
        _firebase.saveBike(_bikes[bikeIndex]);
      }
    }

    final stationIndex = _stations.indexWhere((s) => s.id == targetStationId);
    if (stationIndex != -1) {
      _stations[stationIndex].currentBikes++;
      _firebase.saveStation(_stations[stationIndex]);
    }

    // Clôturer la location correspondante si en cours
    final locIndex = _locations.indexWhere(
      (l) => l.isEnCours && (l.veloSerialNumber == bikeSerialNumber || l.carteCourteDuree == cardId),
    );
    if (locIndex != -1) {
      _locations[locIndex].statut = LocationStatus.terminee;
      _locations[locIndex].dateHeureFin = now;
      _locations[locIndex].stationArriveeId = targetStationId;
      _firebase.saveLocation(_locations[locIndex]);
    }

    // Marquer la CarteCourteDurée comme Restituée
    final carteIndex = _cartes.indexWhere((c) => c.numero == cardId);
    if (carteIndex != -1) {
      _cartes[carteIndex].etat = 'Restituée';
      _firebase.saveCarteCourteDuree(_cartes[carteIndex]);
    }

    final mov = RentalMovementModel(
      id: 'MOV-${DateTime.now().millisecondsSinceEpoch}',
      bikeSerialNumber: bikeSerialNumber,
      userIdentifier: 'Carte Pass #$cardId',
      userType: 'Occasionnel',
      stationId: targetStationId,
      type: 'Arrivée (Restitution garantie)',
      timestamp: now,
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

  // US 13: Contrôle journalier & création réclamation (Diagramme : enregistrée par 1 Technicien)
  void createDailyInspectionComplaint({
    required String bikeId,
    String technicianId = '',
    required String technicianName,
    required String diagnostic,
    required String severity,
  }) {
    final resolvedTechId = technicianId.isNotEmpty
        ? technicianId
        : (_technicians
                .where((t) => t.fullName.toLowerCase() == technicianName.trim().toLowerCase())
                .map((t) => t.idTechnicien)
                .firstOrNull ??
            '');
    final complaint = ComplaintModel(
      id: 'REC-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      bikeId: bikeId,
      technicianId: resolvedTechId,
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
      if (!_bikes[bIndex].id.startsWith('SYN-')) {
        _firebase.saveBike(_bikes[bIndex]);
      }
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

  /// Vérifie si une réclamation a déjà donné lieu à une réparation (multiplicité 0..1)
  bool hasRepairForComplaint(String complaintId) {
    return _repairs.any((r) => r.complaintId == complaintId);
  }

  // US 15: Planifier une action de réparation (Diagramme : 1 Réclamation donne lieu à 0..1 Réparation)
  bool scheduleRepair({
    required String complaintId,
    String technicianId = '',
    required String technicianName,
    required DateTime scheduledDate,
    String description = '',
    required String workshop,
  }) {
    // Multiplicité stricte 1 Réclamation -> 0..1 Réparation
    if (hasRepairForComplaint(complaintId)) {
      return false;
    }

    final cIndex = _complaints.indexWhere((c) => c.id == complaintId);
    if (cIndex == -1) return false;

    final resolvedTechId = technicianId.isNotEmpty
        ? technicianId
        : (_technicians
                .where((t) => t.fullName.toLowerCase() == technicianName.trim().toLowerCase())
                .map((t) => t.idTechnicien)
                .firstOrNull ??
            '');

    _complaints[cIndex].status = ComplaintStatus.planifiee;
    _firebase.saveComplaint(_complaints[cIndex]);

    final repair = RepairModel(
      id: 'REP-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      complaintId: complaintId,
      bikeId: _complaints[cIndex].bikeId,
      technicianId: resolvedTechId,
      technicianName: technicianName,
      scheduledDate: scheduledDate,
      description: description.trim().isNotEmpty
          ? description.trim()
          : _complaints[cIndex].diagnostic,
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
    return true;
  }

  // US 16: Récupération du vélo vers l'atelier (0..1 Station : retiré de la station)
  void pickupBikeForRepair(String repairId) {
    final rIndex = _repairs.indexWhere((r) => r.id == repairId);
    if (rIndex != -1) {
      _repairs[rIndex].status = RepairStatus.enCours;
      _firebase.saveRepair(_repairs[rIndex]);
      final bIndex = _bikes.indexWhere((b) => b.id == _repairs[rIndex].bikeId);
      if (bIndex != -1) {
        _bikes[bIndex].status = BikeStatus.enReparation;
        _bikes[bIndex].stationId = '';
        if (!_bikes[bIndex].id.startsWith('SYN-')) {
          _firebase.saveBike(_bikes[bIndex]);
        }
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
      _firebase.saveRepair(_repairs[rIndex]);

      final cIndex = _complaints.indexWhere((c) => c.id == _repairs[rIndex].complaintId);
      if (cIndex != -1) {
        _complaints[cIndex].status = ComplaintStatus.traitee;
        _firebase.saveComplaint(_complaints[cIndex]);
      }

      final bIndex = _bikes.indexWhere((b) => b.id == _repairs[rIndex].bikeId);
      if (bIndex != -1) {
        _bikes[bIndex].status = BikeStatus.disponible;
        _bikes[bIndex].stationId = returnStationId;
        if (!_bikes[bIndex].id.startsWith('SYN-')) {
          _firebase.saveBike(_bikes[bIndex]);
        }
      }

      final sIndex = _stations.indexWhere((s) => s.id == returnStationId);
      if (sIndex != -1) {
        _stations[sIndex].currentBikes++;
        _firebase.saveStation(_stations[sIndex]);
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
      _bikes[bIndex].stationId = '';
      if (!_bikes[bIndex].id.startsWith('SYN-')) {
        _firebase.saveBike(_bikes[bIndex]);
      }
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

  // --- SPRINT 3 BLOC C: ITINÉRAIRES (1 -> 2..* ÉTAPES) & MISSIONS ---

  // US 19: CRUD Itinéraire (Diagramme : Itinéraire comprend 2..* Étapes)
  void addRoute({
    required String name,
    required String sourceStationId,
    required String destStationId,
    List<EtapeModel>? etapes,
    DateTime? dateEdition,
    required String truckId,
    required double distanceKm,
    required int estimatedMinutes,
  }) {
    final validEtapes = (etapes != null && etapes.length >= 2)
        ? etapes
        : [
            EtapeModel(ordre: 1, stationId: sourceStationId, nbVelosAPrelever: 5, nbVelosADeposer: 0),
            EtapeModel(ordre: 2, stationId: destStationId, nbVelosAPrelever: 0, nbVelosADeposer: 5),
          ];

    final route = RouteModel(
      id: 'RT-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      name: name,
      dateEdition: dateEdition ?? DateTime.now(),
      etapes: validEtapes,
      sourceStationId: validEtapes.first.stationId,
      destStationId: validEtapes.last.stationId,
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

  // US 20: Affecter un ordre de mission (Diagramme : exécuté par 1 Technicien, utilise 1 Camion, suit 1 Itinéraire)
  void assignMission({
    required String routeId,
    required String truckId,
    String technicianId = '',
    required String technicianName,
    required String type,
  }) {
    final resolvedTechId = technicianId.isNotEmpty
        ? technicianId
        : (_technicians
                .where((t) => t.fullName.toLowerCase() == technicianName.trim().toLowerCase())
                .map((t) => t.idTechnicien)
                .firstOrNull ??
            '');
    final mission = MissionModel(
      id: 'OM-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      routeId: routeId,
      truckId: truckId,
      technicianId: resolvedTechId,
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

  // US 21, 22, 23, 24, 25: Exécuter mission & déplacer vélos selon les étapes de l'itinéraire
  void startMission(String missionId) {
    final mIndex = _missions.indexWhere((m) => m.id == missionId);
    if (mIndex != -1) {
      _missions[mIndex].status = MissionStatus.enCours;
      _firebase.saveMission(_missions[mIndex]);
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
      final route = _routes.where((r) => r.id == mission.routeId).firstOrNull;

      if (route != null && route.etapes.length >= 2) {
        int totalMoved = 0;
        final hasExplicitCounts = route.etapes.any(
          (e) => e.nbVelosAPrelever > 0 || e.nbVelosADeposer > 0,
        );
        if (hasExplicitCounts) {
          for (final etape in route.etapes) {
            final stIdx = _stations.indexWhere((s) => s.id == etape.stationId);
            if (stIdx == -1) continue;
            final st = _stations[stIdx];
            if (etape.nbVelosAPrelever > 0) {
              final taken = etape.nbVelosAPrelever.clamp(0, st.currentBikes);
              st.currentBikes -= taken;
              totalMoved += taken;
            }
            if (etape.nbVelosADeposer > 0) {
              final free = st.availableSlots;
              final dropped = etape.nbVelosADeposer.clamp(0, free);
              st.currentBikes += dropped;
            }
            _firebase.saveStation(st);
          }
          mission.bikesMoved += totalMoved > 0 ? totalMoved : countToMove;
        } else {
          final srcIndex = _stations.indexWhere((s) => s.id == route.sourceStationId);
          final dstIndex = _stations.indexWhere((s) => s.id == route.destStationId);
          if (srcIndex != -1 && dstIndex != -1) {
            final actualMove = _stations[srcIndex].currentBikes >= countToMove
                ? countToMove
                : _stations[srcIndex].currentBikes;
            _stations[srcIndex].currentBikes -= actualMove;
            _stations[dstIndex].currentBikes = (_stations[dstIndex].currentBikes + actualMove)
                .clamp(0, _stations[dstIndex].capacity);
            mission.bikesMoved += actualMove;
            _firebase.saveStation(_stations[srcIndex]);
            _firebase.saveStation(_stations[dstIndex]);
          }
        }
      }

      mission.status = MissionStatus.terminee;
      _firebase.saveMission(mission);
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

  /// Génère un numéro de carte unique selon la formule :
  /// - Courte durée -> CDD-2026-XXXX (Utilisateur Occasionnel)
  /// - Longue durée -> VS-2026-XXXX (Utilisateur Abonné)
  String generateCardNumberForFormula(String formula) {
    final prefix = SubscriptionPlans.cardPrefixForFormula(formula);
    int suffix = 1000 + ((DateTime.now().millisecondsSinceEpoch + _cartes.length + _subscriptions.length) % 9000);
    String candidate = '$prefix$suffix';
    while (_cartes.any((c) => c.numero == candidate) ||
        _subscriptions.any((s) => s.generatedCardNumber == candidate)) {
      suffix = (suffix + 1) > 9999 ? 1000 : (suffix + 1);
      candidate = '$prefix$suffix';
    }
    return candidate;
  }

  // US 26: Demande d'abonnement
  void submitSubscriptionApplication({
    String? userId,
    required String fullName,
    required String cin,
    required String email,
    required String phone,
    required String formula,
    required String desiredPin,
  }) {
    final durationType = SubscriptionPlans.durationTypeForFormula(formula);
    final sub = SubscriptionApplicationModel(
      id: 'SUB-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      userId: userId,
      fullName: fullName,
      cin: cin,
      email: email,
      phone: phone,
      formula: formula,
      durationType: durationType,
      desiredPin: desiredPin,
      applicationDate: DateTime.now(),
      status: SubscriptionStatus.enAttente,
    );
    _subscriptions.insert(0, sub);
    _firebase.saveSubscription(sub);
    addNotification(
      title: 'Nouvelle demande d\'abonnement (${SubscriptionPlans.durationLabel(durationType)})',
      message: '$fullName ($formula → ${sub.targetRoleName}) en attente de validation.',
      type: NotificationType.info,
      routeTarget: '/subscriptions',
      targetRoles: [UserRole.admin, sub.targetRole],
    );
    notifyListeners();
  }

  // US 27: Accepter ou refuser une demande d'inscription (Admin)
  // Règle stricte :
  // - Abonnement courte durée -> rôle Occasionnel + carte CDD-2026-XXXX
  // - Abonnement longue durée -> rôle Abonné + carte VS-2026-XXXX
  Future<SubscriptionApplicationModel?> processSubscriptionApplication(
    String applicationId,
    bool accept,
  ) async {
    final subIndex = _subscriptions.indexWhere((s) => s.id == applicationId);
    if (subIndex == -1) return null;
    final sub = _subscriptions[subIndex];

    if (accept) {
      sub.status = SubscriptionStatus.acceptee;
      final cardNum = generateCardNumberForFormula(sub.formula);
      sub.generatedCardNumber = cardNum;

      final isShort = sub.isShortTerm;
      final targetRoleName = sub.targetRoleName; // 'Occasionnel' ou 'Abonné'
      final targetRoleEnum = sub.targetRole; // UserRole.occasional ou UserRole.subscriber

      _cartes.insert(
        0,
        CarteModel(
          numero: cardNum,
          type: isShort ? 'Courte durée' : 'Adhésion',
          dateEmission: DateTime.now(),
          dateExpiration: DateTime.now().add(
            isShort
                ? (sub.formula.toLowerCase().contains('7')
                    ? const Duration(days: 7)
                    : const Duration(hours: 24))
                : (sub.formula.toLowerCase().contains('mensuel')
                    ? const Duration(days: 30)
                    : const Duration(days: 365)),
          ),
          etat: 'Active',
          titulaireIdentifiant: sub.cin.isNotEmpty ? sub.cin : sub.email,
        ),
      );

      await _firebase.updateUserFromSubscription(
        userId: sub.userId,
        email: sub.email,
        newRole: targetRoleName,
        newCardNumber: cardNum,
      );

      addNotification(
        title: isShort
            ? 'Pass Courte Durée validé ($cardNum)'
            : 'Abonnement Longue Durée approuvé ($cardNum)',
        message: '${sub.fullName} est désormais $targetRoleName.',
        type: NotificationType.success,
        routeTarget: '/subscriptions',
        targetRoles: [targetRoleEnum, UserRole.admin],
      );
    } else {
      sub.status = SubscriptionStatus.refusee;
      addNotification(
        title: 'Demande d\'abonnement refusée',
        message: 'La demande de ${sub.fullName} (${sub.formula}) n\'a pas été retenue.',
        type: NotificationType.warning,
        routeTarget: '/subscriptions',
        targetRoles: [sub.targetRole, UserRole.admin],
      );
    }
    await _firebase.saveSubscription(sub);
    notifyListeners();
    return sub;
  }

  /// Enregistre un abonnement validé directement par le Responsable (Admin)
  /// lors de la création ou du changement de rôle vers Abonné (longue durée) ou Occasionnel (courte durée).
  Future<void> recordAdminSubscriptionAssignment({
    required String userId,
    required String fullName,
    required String email,
    required String formula,
    required String cardNumber,
  }) async {
    final durationType = SubscriptionPlans.durationTypeForFormula(formula);
    final isShort = durationType == SubscriptionDurationType.courteDuree;
    final sub = SubscriptionApplicationModel(
      id: 'SUB-ADM-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      userId: userId,
      fullName: fullName.trim().isEmpty ? email : fullName.trim(),
      cin: 'ADMIN-ATTRIB',
      email: email.trim(),
      phone: '',
      formula: formula,
      durationType: durationType,
      desiredPin: '1234',
      applicationDate: DateTime.now(),
      status: SubscriptionStatus.acceptee,
      generatedCardNumber: cardNumber,
    );
    _subscriptions.insert(0, sub);
    _cartes.insert(
      0,
      CarteModel(
        numero: cardNumber,
        type: isShort ? 'Courte durée' : 'Adhésion',
        dateEmission: DateTime.now(),
        dateExpiration: DateTime.now().add(
          isShort ? const Duration(days: 7) : const Duration(days: 365),
        ),
        etat: 'Active',
        titulaireIdentifiant: email.trim(),
      ),
    );
    await _firebase.saveSubscription(sub);
    addNotification(
      title: isShort
          ? 'Statut Occasionnel attribué ($cardNumber)'
          : 'Statut Abonné attribué ($cardNumber)',
      message: '${sub.fullName} — $formula attribué par le Responsable.',
      type: NotificationType.success,
      routeTarget: '/subscriptions',
      targetRoles: [sub.targetRole, UserRole.admin],
    );
    notifyListeners();
  }

  /// Supprime automatiquement toutes les notifications (mémoire + Firestore)
  /// qui concernent l'une des chaînes de [keywords] (nom, carte, email, ID, etc.).
  Future<int> _deleteNotificationsMatching(List<String> keywords) async {
    final cleanKeys = keywords
        .map((k) => k.trim().toLowerCase())
        .where((k) => k.length >= 3)
        .toSet();
    if (cleanKeys.isEmpty) return 0;

    final idsToDelete = <String>[];
    for (final n in _notifications) {
      final haystack = '${n.title} ${n.message}'.toLowerCase();
      if (cleanKeys.any((k) => haystack.contains(k))) {
        idsToDelete.add(n.id);
      }
    }
    if (idsToDelete.isEmpty) return 0;

    _notifications.removeWhere((n) => idsToDelete.contains(n.id));
    await _firebase.deleteNotifications(idsToDelete);
    return idsToDelete.length;
  }

  /// Supprime une demande d'abonnement et supprime automatiquement toutes ses locations
  /// ainsi que toutes les notifications associées (mémoire + Cloud Firestore),
  /// tout en libérant les vélos si une location était en cours.
  Future<int> deleteSubscriptionApplication(String applicationId) async {
    final subIndex = _subscriptions.indexWhere((s) => s.id == applicationId);
    if (subIndex == -1) return 0;
    final sub = _subscriptions[subIndex];

    bool matchesSub(LocationModel loc) {
      if (sub.userId != null &&
          sub.userId!.trim().isNotEmpty &&
          loc.utilisateurId == sub.userId!.trim()) {
        return true;
      }
      if (sub.generatedCardNumber != null && sub.generatedCardNumber!.trim().isNotEmpty) {
        final card = sub.generatedCardNumber!.trim().toUpperCase();
        if (loc.userIdentifier.trim().toUpperCase() == card ||
            (loc.carteCourteDuree?.trim().toUpperCase() == card)) {
          return true;
        }
      }
      if (sub.cin.trim().isNotEmpty && loc.userIdentifier.trim() == sub.cin.trim()) {
        return true;
      }
      if (sub.email.trim().isNotEmpty &&
          loc.userIdentifier.trim().toLowerCase() == sub.email.trim().toLowerCase()) {
        return true;
      }
      return false;
    }

    final matchingLocations = _locations.where(matchesSub).toList();
    final locationIdsToDelete = matchingLocations.map((l) => l.id).toList();

    // Libérer les vélos des locations supprimées si elles étaient encore en cours
    for (final loc in matchingLocations) {
      if (loc.isEnCours) {
        final bIdx = _bikes.indexWhere((b) => b.serialNumber == loc.veloSerialNumber);
        if (bIdx != -1) {
          _bikes[bIdx].status = BikeStatus.disponible;
          _bikes[bIdx].stationId = loc.stationDepartId;
          if (!_bikes[bIdx].id.startsWith('SYN-')) {
            _firebase.saveBike(_bikes[bIdx]);
          }
        }
        final sIdx = _stations.indexWhere((s) => s.id == loc.stationDepartId);
        if (sIdx != -1 && _stations[sIdx].hasAvailableSlot) {
          _stations[sIdx].currentBikes++;
          _firebase.saveStation(_stations[sIdx]);
        }
      }
    }

    // Supprimer les locations, la carte et la demande en mémoire
    _locations.removeWhere((l) => locationIdsToDelete.contains(l.id));
    if (sub.generatedCardNumber != null && sub.generatedCardNumber!.trim().isNotEmpty) {
      _cartes.removeWhere((c) => c.numero == sub.generatedCardNumber!.trim());
    }
    _cartes.removeWhere((c) => c.locationId != null && locationIdsToDelete.contains(c.locationId));
    _subscriptions.removeAt(subIndex);

    // Supprimer automatiquement les notifications liées à cette demande et ses locations
    await _deleteNotificationsMatching([
      sub.id,
      sub.fullName,
      sub.email,
      if (sub.generatedCardNumber != null) sub.generatedCardNumber!,
      for (final loc in matchingLocations) ...[
        loc.id,
        loc.veloSerialNumber,
        if (loc.carteCourteDuree != null) loc.carteCourteDuree!,
      ],
    ]);

    notifyListeners();

    await _firebase.deleteSubscriptionAndLocations(
      sub: sub,
      locationIdsToDelete: locationIdsToDelete,
    );
    return matchingLocations.length;
  }

  /// Supprime automatiquement TOUS les modèles associés lorsqu'un utilisateur est supprimé :
  /// DemandesAbonnement, Locations (avec libération des vélos), Mouvements,
  /// CartesCourteDurée, UsagersOccasionnels, Paiements, Notifications,
  /// et (si technicien) Réclamations, Réparations, OrdresDeMission, Technicien.
  Future<void> deleteUserRelatedData(UtilisateurModel user) async {
    final fullName = '${user.prenom} ${user.nom}'.trim();
    final identifiers = <String>{
      user.id.trim().toLowerCase(),
      if (fullName.isNotEmpty) fullName.toLowerCase(),
      if (user.email.trim().isNotEmpty) user.email.trim().toLowerCase(),
      if (user.numeroCarte.trim().isNotEmpty) user.numeroCarte.trim().toLowerCase(),
      if (user.cin.trim().isNotEmpty) user.cin.trim().toLowerCase(),
    };

    bool matchesAnyId(String? value) {
      if (value == null || value.trim().isEmpty) return false;
      final v = value.trim().toLowerCase();
      return identifiers.any((id) => id.length >= 3 && (v == id || v.contains(id)));
    }

    // 1. Demandes d'abonnement associées
    final matchingSubs = _subscriptions.where((s) {
      if (s.userId != null && s.userId == user.id) return true;
      if (matchesAnyId(s.email) || matchesAnyId(s.generatedCardNumber) || matchesAnyId(s.cin)) {
        return true;
      }
      return false;
    }).toList();
    final subIds = matchingSubs.map((s) => s.id).toList();

    for (final sub in matchingSubs) {
      await deleteSubscriptionApplication(sub.id);
    }

    // 2. Locations restantes liées directement à l'utilisateur
    final remainingLocations = _locations.where((loc) {
      if (loc.utilisateurId == user.id) return true;
      if (matchesAnyId(loc.userIdentifier) || matchesAnyId(loc.carteCourteDuree)) {
        return true;
      }
      return false;
    }).toList();

    final remainingLocIds = remainingLocations.map((l) => l.id).toList();
    for (final loc in remainingLocations) {
      if (loc.isEnCours) {
        final bIdx = _bikes.indexWhere((b) => b.serialNumber == loc.veloSerialNumber);
        if (bIdx != -1) {
          _bikes[bIdx].status = BikeStatus.disponible;
          _bikes[bIdx].stationId = loc.stationDepartId;
          if (!_bikes[bIdx].id.startsWith('SYN-')) {
            _firebase.saveBike(_bikes[bIdx]);
          }
        }
        final sIdx = _stations.indexWhere((s) => s.id == loc.stationDepartId);
        if (sIdx != -1 && _stations[sIdx].hasAvailableSlot) {
          _stations[sIdx].currentBikes++;
          _firebase.saveStation(_stations[sIdx]);
        }
      }
    }
    _locations.removeWhere((l) => remainingLocIds.contains(l.id));

    // 3. Paiements, Cartes, UsagersOccasionnels et Mouvements associés
    _paiements.removeWhere((p) => remainingLocIds.contains(p.locationId));
    _cartes.removeWhere(
      (c) =>
          matchesAnyId(c.numero) ||
          matchesAnyId(c.titulaireIdentifiant) ||
          (c.locationId != null && remainingLocIds.contains(c.locationId)),
    );
    _usagersOccasionnels.removeWhere(
      (u) =>
          matchesAnyId(u.numeroCarte) ||
          matchesAnyId(u.pieceIdentite) ||
          matchesAnyId(u.fullName),
    );
    _movements.removeWhere((m) => matchesAnyId(m.userIdentifier));

    // 4. Si technicien : Réclamations, Réparations, Ordres de mission et fiche Technicien
    final extraNotifKeywords = <String>[
      user.id,
      fullName,
      user.email,
      user.numeroCarte,
      user.cin,
      ...subIds,
      for (final loc in remainingLocations) ...[
        loc.id,
        loc.veloSerialNumber,
        if (loc.carteCourteDuree != null) loc.carteCourteDuree!,
      ],
    ];

    if (user.isTechnicien) {
      final matchingComplaints = _complaints.where(
        (c) => c.technicianId == user.id || matchesAnyId(c.technicianName),
      ).toList();
      for (final c in matchingComplaints) {
        extraNotifKeywords.add(c.id);
      }
      _complaints.removeWhere(
        (c) => c.technicianId == user.id || matchesAnyId(c.technicianName),
      );

      final matchingRepairs = _repairs.where(
        (r) => r.technicianId == user.id || matchesAnyId(r.technicianName),
      ).toList();
      for (final r in matchingRepairs) {
        extraNotifKeywords.add(r.id);
      }
      _repairs.removeWhere(
        (r) => r.technicianId == user.id || matchesAnyId(r.technicianName),
      );

      final matchingMissions = _missions.where(
        (m) => m.technicianId == user.id || matchesAnyId(m.technicianName),
      ).toList();
      for (final m in matchingMissions) {
        extraNotifKeywords.add(m.id);
      }
      _missions.removeWhere(
        (m) => m.technicianId == user.id || matchesAnyId(m.technicianName),
      );

      _technicians.removeWhere(
        (t) => t.idTechnicien == user.id || matchesAnyId(t.fullName),
      );
    }

    // 5. Notifications associées (mémoire + IDs pour Firestore)
    final notifIds = _notifications
        .where((n) {
          final hay = '${n.title} ${n.message}'.toLowerCase();
          return extraNotifKeywords
              .map((k) => k.trim().toLowerCase())
              .where((k) => k.length >= 3)
              .any((k) => hay.contains(k));
        })
        .map((n) => n.id)
        .toList();
    _notifications.removeWhere((n) => notifIds.contains(n.id));

    notifyListeners();

    // 6. Suppression en cascade complète dans Cloud Firestore
    await _firebase.deleteUserCascadeFromFirestore(
      user: user,
      extraLocationIds: remainingLocIds,
      extraSubscriptionIds: subIds,
      extraNotificationIds: notifIds,
    );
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
