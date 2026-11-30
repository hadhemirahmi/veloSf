// Models representing all domain concepts in VéloSf
import 'dart:math' as math;

enum UserRole {
  admin,
  technician,
  subscriber,
  occasional,
}

enum BikeStatus {
  disponible,
  loue,
  enPanne,
  enReparation,
  horsService,
}

enum ComplaintStatus {
  ouverte,
  planifiee,
  traitee,
}

enum RepairStatus {
  planifiee,
  enCours,
  terminee,
}

enum MissionStatus {
  affectee,
  enCours,
  terminee,
}

enum SubscriptionStatus {
  enAttente,
  acceptee,
  refusee,
}

class StationModel {
  final String id;
  final String name;
  final String address;
  final int capacity;
  final double latitude;
  final double longitude;
  int currentBikes;
  final String? code;
  final String? category;
  int brokenBikes;
  final String? lastUpdate;

  StationModel({
    required this.id,
    required this.name,
    required this.address,
    required this.capacity,
    required this.latitude,
    required this.longitude,
    required this.currentBikes,
    this.code,
    this.category,
    this.brokenBikes = 0,
    this.lastUpdate = "Il y a 2 min",
  });

  /// Reconstruit un StationModel depuis un document Firestore
  factory StationModel.fromMap(Map<String, dynamic> data, String id) {
    return StationModel(
      id: id,
      name: (data['name'] as String?) ?? (data['nom'] as String?) ?? '',
      address: (data['address'] as String?) ?? (data['adresse'] as String?) ?? '',
      capacity: ((data['capacity'] ?? data['capacite']) as num?)?.toInt() ?? 0,
      latitude: (data['latitude'] as num?)?.toDouble() ?? 34.7405,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 10.7602,
      currentBikes: (data['currentBikes'] as num?)?.toInt() ?? 0,
      code: data['code'] as String?,
      category: data['category'] as String?,
      brokenBikes: (data['brokenBikes'] as num?)?.toInt() ?? 0,
      lastUpdate: data['lastUpdate'] as String? ?? 'En ligne',
    );
  }

  double get fillRate => capacity > 0 ? (currentBikes / capacity) * 100 : 0;
  bool get isFull => currentBikes >= capacity;
  bool get isEmpty => currentBikes == 0;
  bool get isCriticalEmpty => fillRate < 15;
  bool get isCriticalFull => fillRate > 85;
  bool get isUnderSupplied => fillRate < 15;
  bool get isOverSaturated => fillRate > 85;
  bool get isBalanced => fillRate >= 15 && fillRate <= 85;

  String get statusLabel {
    if (isUnderSupplied) return "Sous-alimentée";
    if (isOverSaturated) return "Sursaturée";
    return "Équilibrée";
  }

  int get availableSlots => (capacity - currentBikes) > 0 ? (capacity - currentBikes) : 0;
  bool get hasAvailableSlot => currentBikes < capacity;
  bool get hasAvailableBike => currentBikes > 0;

  /// Calcule la distance en kilomètres par rapport à un point (lat, lng) avec la formule Haversine
  double distanceTo(double targetLat, double targetLng) {
    const double earthRadiusKm = 6371.0;
    final dLat = _toRadians(targetLat - latitude);
    final dLon = _toRadians(targetLng - longitude);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(latitude)) *
            math.cos(_toRadians(targetLat)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _toRadians(double degree) => degree * math.pi / 180.0;
}

class BikeModel {
  final String id;
  final String serialNumber;
  final String color;
  final String type; // Ville, VTT, Électrique, Cargo
  final String supplier;
  String stationId;
  BikeStatus status;
  String? decommissionReason; // Amorti, Accidenté

  BikeModel({
    required this.id,
    required this.serialNumber,
    required this.color,
    required this.type,
    required this.supplier,
    required this.stationId,
    this.status = BikeStatus.disponible,
    this.decommissionReason,
  });

  /// Reconstruit un BikeModel depuis un document Firestore ('velos' ou 'Velos')
  factory BikeModel.fromMap(Map<String, dynamic> data, String id) {
    BikeStatus parseStatus(String? raw) {
      switch (raw?.toLowerCase()) {
        case 'loue':
        case 'loué':
          return BikeStatus.loue;
        case 'enpanne':
        case 'en panne':
          return BikeStatus.enPanne;
        case 'enreparation':
        case 'en réparation':
        case 'en reparation':
          return BikeStatus.enReparation;
        case 'horsservice':
        case 'hors service':
        case 'déclassé':
        case 'declasse':
          return BikeStatus.horsService;
        default:
          return BikeStatus.disponible;
      }
    }

    return BikeModel(
      id: id,
      serialNumber: (data['serialNumber'] as String?) ?? (data['numeroSerie'] as String?) ?? id,
      color: (data['color'] as String?) ?? (data['couleur'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'Ville',
      supplier: (data['supplier'] as String?) ?? (data['fournisseurNom'] as String?) ?? '',
      // Accept all possible Firestore field names for the station reference
      stationId: (data['stationId'] as String?) ??
          (data['idStation'] as String?) ??
          (data['station_id'] as String?) ??
          (data['stationNom'] as String?) ??
          (data['station'] as String?) ??
          '',
      status: parseStatus((data['status'] as String?) ?? (data['etat'] as String?)),
      decommissionReason: data['decommissionReason'] as String?,
    );
  }
}

class ComplaintModel {
  final String id;
  final String bikeId;
  final String technicianName;
  final String diagnostic;
  final String severity; // Critique, Avertissement, Mineur
  final DateTime date;
  ComplaintStatus status;

  ComplaintModel({
    required this.id,
    required this.bikeId,
    required this.technicianName,
    required this.diagnostic,
    required this.severity,
    required this.date,
    this.status = ComplaintStatus.ouverte,
  });

  factory ComplaintModel.fromMap(Map<String, dynamic> data, String id) {
    ComplaintStatus parseStatus(String? val) {
      switch (val?.toLowerCase()) {
        case 'planifiee':
        case 'planifiée':
          return ComplaintStatus.planifiee;
        case 'traitee':
        case 'traitée':
          return ComplaintStatus.traitee;
        default:
          return ComplaintStatus.ouverte;
      }
    }

    DateTime parseDate(dynamic d) {
      if (d is String) return DateTime.tryParse(d) ?? DateTime.now();
      return DateTime.now();
    }

    return ComplaintModel(
      id: id,
      bikeId: (data['bikeId'] as String?) ?? (data['veloId'] as String?) ?? '',
      technicianName: (data['technicianName'] as String?) ?? (data['nomTechnicien'] as String?) ?? '',
      diagnostic: (data['diagnostic'] as String?) ?? '',
      severity: (data['severity'] as String?) ?? (data['gravite'] as String?) ?? 'Avertissement',
      date: parseDate(data['date']),
      status: parseStatus(data['status'] as String?),
    );
  }
}

class RepairModel {
  final String id;
  final String complaintId;
  final String bikeId;
  final String technicianName;
  final DateTime scheduledDate;
  final String workshop;
  RepairStatus status;
  DateTime? closedDate;
  String? notes;

  RepairModel({
    required this.id,
    required this.complaintId,
    required this.bikeId,
    required this.technicianName,
    required this.scheduledDate,
    required this.workshop,
    this.status = RepairStatus.planifiee,
    this.closedDate,
    this.notes,
  });

  factory RepairModel.fromMap(Map<String, dynamic> data, String id) {
    RepairStatus parseStatus(String? val) {
      switch (val?.toLowerCase()) {
        case 'encours':
        case 'en cours':
          return RepairStatus.enCours;
        case 'terminee':
        case 'terminée':
          return RepairStatus.terminee;
        default:
          return RepairStatus.planifiee;
      }
    }

    DateTime parseDate(dynamic d) {
      if (d is String) return DateTime.tryParse(d) ?? DateTime.now();
      return DateTime.now();
    }

    return RepairModel(
      id: id,
      complaintId: (data['complaintId'] as String?) ?? (data['reclamationId'] as String?) ?? '',
      bikeId: (data['bikeId'] as String?) ?? (data['veloId'] as String?) ?? '',
      technicianName: (data['technicianName'] as String?) ?? (data['nomTechnicien'] as String?) ?? '',
      scheduledDate: parseDate(data['scheduledDate']),
      workshop: (data['workshop'] as String?) ?? (data['atelier'] as String?) ?? '',
      status: parseStatus(data['status'] as String?),
      closedDate: data['closedDate'] != null ? parseDate(data['closedDate']) : null,
      notes: data['notes'] as String?,
    );
  }
}

class TruckModel {
  final String id;
  final String plateNumber;
  final String modelName;
  final int capacity;
  int currentLoad;

  TruckModel({
    required this.id,
    required this.plateNumber,
    required this.modelName,
    required this.capacity,
    this.currentLoad = 0,
  });
}

class RouteModel {
  final String id;
  final String name;
  final String sourceStationId;
  final String destStationId;
  final String truckId;
  final double distanceKm;
  final int estimatedMinutes;

  RouteModel({
    required this.id,
    required this.name,
    required this.sourceStationId,
    required this.destStationId,
    required this.truckId,
    required this.distanceKm,
    required this.estimatedMinutes,
  });

  factory RouteModel.fromMap(Map<String, dynamic> data, String id) {
    return RouteModel(
      id: id,
      name: (data['name'] as String?) ?? (data['nom'] as String?) ?? '',
      sourceStationId: (data['sourceStationId'] as String?) ?? (data['stationDepartId'] as String?) ?? (data['source'] as String?) ?? '',
      destStationId: (data['destStationId'] as String?) ?? (data['stationArriveeId'] as String?) ?? (data['dest'] as String?) ?? '',
      truckId: (data['truckId'] as String?) ?? (data['camionId'] as String?) ?? '',
      distanceKm: ((data['distanceKm'] ?? data['distance']) as num?)?.toDouble() ?? 0.0,
      estimatedMinutes: ((data['estimatedMinutes'] ?? data['dureeEstimee']) as num?)?.toInt() ?? 0,
    );
  }
}

class MissionModel {
  final String id;
  final String routeId;
  final String truckId;
  final String technicianName;
  final String type; // Rééquilibrage, Rapatriement
  final DateTime date;
  MissionStatus status;
  int bikesMoved;

  MissionModel({
    required this.id,
    required this.routeId,
    required this.truckId,
    required this.technicianName,
    required this.type,
    required this.date,
    this.status = MissionStatus.affectee,
    this.bikesMoved = 0,
  });

  factory MissionModel.fromMap(Map<String, dynamic> data, String id) {
    MissionStatus parseStatus(String? val) {
      switch (val?.toLowerCase()) {
        case 'encours':
        case 'en cours':
          return MissionStatus.enCours;
        case 'terminee':
        case 'terminée':
          return MissionStatus.terminee;
        default:
          return MissionStatus.affectee;
      }
    }

    DateTime parseDate(dynamic d) {
      if (d is String) return DateTime.tryParse(d) ?? DateTime.now();
      return DateTime.now();
    }

    return MissionModel(
      id: id,
      routeId: (data['routeId'] as String?) ?? '',
      truckId: (data['truckId'] as String?) ?? '',
      technicianName: (data['technicianName'] as String?) ?? (data['nomTechnicien'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'Rééquilibrage des stations',
      date: parseDate(data['date']),
      status: parseStatus(data['status'] as String?),
      bikesMoved: ((data['bikesMoved'] ?? data['velosDeplaces']) as num?)?.toInt() ?? 0,
    );
  }
}

class SubscriptionApplicationModel {
  final String id;
  final String fullName;
  final String cin;
  final String email;
  final String phone;
  final String formula;
  final String desiredPin;
  final DateTime applicationDate;
  SubscriptionStatus status;
  String? generatedCardNumber;

  SubscriptionApplicationModel({
    required this.id,
    required this.fullName,
    required this.cin,
    required this.email,
    required this.phone,
    required this.formula,
    required this.desiredPin,
    required this.applicationDate,
    this.status = SubscriptionStatus.enAttente,
    this.generatedCardNumber,
  });

  /// Reconstruit un SubscriptionApplicationModel depuis un document Firestore
  factory SubscriptionApplicationModel.fromMap(Map<String, dynamic> data, String id) {
    SubscriptionStatus parseStatus(String? s) {
      switch (s) {
        case 'acceptee': return SubscriptionStatus.acceptee;
        case 'refusee': return SubscriptionStatus.refusee;
        default: return SubscriptionStatus.enAttente;
      }
    }

    return SubscriptionApplicationModel(
      id: id,
      fullName: (data['fullName'] as String?) ?? '',
      cin: (data['cin'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      formula: (data['formula'] as String?) ?? '',
      desiredPin: (data['desiredPin'] as String?) ?? '',
      applicationDate: data['applicationDate'] != null
          ? DateTime.tryParse(data['applicationDate'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: parseStatus(data['status'] as String?),
      generatedCardNumber: data['generatedCardNumber'] as String?,
    );
  }
}

class RentalMovementModel {
  final String id;
  final String bikeSerialNumber;
  final String userIdentifier;
  final String userType; // Abonné, Occasionnel
  final String stationId;
  final String type; // Début (Départ), Fin (Arrivée)
  final DateTime timestamp;
  final int durationMinutes;

  RentalMovementModel({
    required this.id,
    required this.bikeSerialNumber,
    required this.userIdentifier,
    required this.userType,
    required this.stationId,
    required this.type,
    required this.timestamp,
    required this.durationMinutes,
  });

  /// Reconstruit un RentalMovementModel depuis un document Firestore
  factory RentalMovementModel.fromMap(Map<String, dynamic> data, String id) {
    return RentalMovementModel(
      id: id,
      bikeSerialNumber: (data['bikeSerialNumber'] as String?) ?? '',
      userIdentifier: (data['userIdentifier'] as String?) ?? '',
      userType: (data['userType'] as String?) ?? 'Abonné',
      stationId: (data['stationId'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'Départ',
      timestamp: data['timestamp'] != null
          ? DateTime.tryParse(data['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      durationMinutes: (data['durationMinutes'] as num?)?.toInt() ?? 0,
    );
  }
}

// ==========================================
// SPRINT 2 DOMAIN MODELS (Table 4.5 & Fig 4.8)
// ==========================================

enum LocationStatus {
  enCours,
  terminee,
  annulee,
}

class LocationModel {
  final String id;
  final DateTime dateHeureDebut;
  DateTime? dateHeureFin;
  final int dureePrevueHeures;
  LocationStatus statut;
  final String veloSerialNumber;
  final String stationDepartId;
  String? stationArriveeId;
  final String userIdentifier; // Numéro carte ou CIN
  final String userType; // 'Abonné' ou 'Occasionnel'
  final double fraisExploitation;
  final double garantie; // 50 DT pour occasionnel, 0 pour abonné
  final String? carteCourteDuree; // Attribuée aux usagers occasionnels

  LocationModel({
    required this.id,
    required this.dateHeureDebut,
    this.dateHeureFin,
    required this.dureePrevueHeures,
    this.statut = LocationStatus.enCours,
    required this.veloSerialNumber,
    required this.stationDepartId,
    this.stationArriveeId,
    required this.userIdentifier,
    required this.userType,
    required this.fraisExploitation,
    this.garantie = 0.0,
    this.carteCourteDuree,
  });

  double get montantTotal => fraisExploitation + garantie;
  bool get isEnCours => statut == LocationStatus.enCours;

  Map<String, dynamic> toMap() {
    return {
      'dateHeureDebut': dateHeureDebut.toIso8601String(),
      'dateHeureFin': dateHeureFin?.toIso8601String(),
      'dureePrevueHeures': dureePrevueHeures,
      'statut': statut.name,
      'veloSerialNumber': veloSerialNumber,
      'stationDepartId': stationDepartId,
      'stationArriveeId': stationArriveeId,
      'userIdentifier': userIdentifier,
      'userType': userType,
      'fraisExploitation': fraisExploitation,
      'garantie': garantie,
      'carteCourteDuree': carteCourteDuree,
    };
  }

  factory LocationModel.fromMap(Map<String, dynamic> data, String id) {
    final rawStatus = (data['statut'] as String?)?.toLowerCase();
    final LocationStatus status;
    if (rawStatus == 'terminee' || rawStatus == 'terminée') {
      status = LocationStatus.terminee;
    } else if (rawStatus == 'annulee' || rawStatus == 'annulée') {
      status = LocationStatus.annulee;
    } else {
      status = LocationStatus.enCours;
    }

    return LocationModel(
      id: id,
      dateHeureDebut: DateTime.tryParse(data['dateHeureDebut'] as String? ?? '') ?? DateTime.now(),
      dateHeureFin: data['dateHeureFin'] != null
          ? DateTime.tryParse(data['dateHeureFin'] as String)
          : null,
      dureePrevueHeures: (data['dureePrevueHeures'] as num?)?.toInt() ?? 1,
      statut: status,
      veloSerialNumber: (data['veloSerialNumber'] as String?) ?? '',
      stationDepartId: (data['stationDepartId'] as String?) ?? '',
      stationArriveeId: data['stationArriveeId'] as String?,
      userIdentifier: (data['userIdentifier'] as String?) ?? '',
      userType: (data['userType'] as String?) ?? 'Abonné',
      fraisExploitation: (data['fraisExploitation'] as num?)?.toDouble() ?? 0.0,
      garantie: (data['garantie'] as num?)?.toDouble() ?? 0.0,
      carteCourteDuree: data['carteCourteDuree'] as String?,
    );
  }
}

class UsagerOccasionnelModel {
  final String id;
  final String nom;
  final String prenom;
  final String pieceIdentite; // CIN (8 chiffres)
  final String telephone; // 8 chiffres
  final String stationDestinationId;
  final int dureeHeures;
  final String numeroCarte; // CDD-XXXX
  final DateTime dateEnregistrement;

  UsagerOccasionnelModel({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.pieceIdentite,
    required this.telephone,
    required this.stationDestinationId,
    required this.dureeHeures,
    required this.numeroCarte,
    required this.dateEnregistrement,
  });

  String get fullName => '$prenom $nom';
}

class PaiementModel {
  final String id;
  final String locationId;
  final double fraisExploitation;
  final double garantie; // 50.0 DT
  final double montantTotal;
  final String modePaiement; // Carte bancaire, Virement, Borne
  final DateTime datePaiement;
  String statutGarantie; // 'Retenue', 'Remboursée'

  PaiementModel({
    required this.id,
    required this.locationId,
    required this.fraisExploitation,
    required this.garantie,
    required this.montantTotal,
    required this.modePaiement,
    required this.datePaiement,
    this.statutGarantie = 'Retenue',
  });
}

class CarteModel {
  final String numero;
  final String type; // 'Adhésion' ou 'Courte durée'
  final DateTime dateEmission;
  final DateTime dateExpiration;
  String etat; // 'Active', 'Expirée', 'Restituée'
  final String titulaireIdentifiant;

  CarteModel({
    required this.numero,
    required this.type,
    required this.dateEmission,
    required this.dateExpiration,
    this.etat = 'Active',
    required this.titulaireIdentifiant,
  });

  bool get isActive => etat == 'Active' && DateTime.now().isBefore(dateExpiration);
}

// ==========================================
// SYSTÈME DE NOTIFICATIONS EN TEMPS RÉEL
// ==========================================

enum NotificationType {
  urgent,   // Rouge : Sous-alimentation critique ou panne grave
  warning,  // Orange : Station sursaturée ou avertissement
  info,     // Bleu : Nouvelle mission, trajet ou info générale
  success,  // Vert : Validation, restitution ou réparation clôturée
}

class AppNotificationModel {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime timestamp;
  final String? routeTarget; // Route vers laquelle rediriger au clic
  final List<UserRole> targetRoles; // Rôles destinataires (vide = tous)
  bool isRead;

  AppNotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    this.routeTarget,
    this.targetRoles = const [],
    this.isRead = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'message': message,
      'type': type.name,
      'timestamp': timestamp.toIso8601String(),
      'routeTarget': routeTarget,
      'targetRoles': targetRoles.map((r) => r.name).toList(),
      'isRead': isRead,
    };
  }

  factory AppNotificationModel.fromMap(Map<String, dynamic> data, String id) {
    final rawType = (data['type'] as String?)?.toLowerCase();
    final NotificationType parsedType;
    switch (rawType) {
      case 'urgent':
        parsedType = NotificationType.urgent;
        break;
      case 'warning':
        parsedType = NotificationType.warning;
        break;
      case 'success':
        parsedType = NotificationType.success;
        break;
      default:
        parsedType = NotificationType.info;
    }

    final rawRoles = (data['targetRoles'] as List<dynamic>?) ?? const [];
    final parsedRoles = rawRoles
        .map((r) => UserRole.values.where((e) => e.name == r.toString()).firstOrNull)
        .whereType<UserRole>()
        .toList();

    return AppNotificationModel(
      id: id,
      title: (data['title'] as String?) ?? '',
      message: (data['message'] as String?) ?? '',
      type: parsedType,
      timestamp: DateTime.tryParse(data['timestamp'] as String? ?? '') ?? DateTime.now(),
      routeTarget: data['routeTarget'] as String?,
      targetRoles: parsedRoles,
      isRead: (data['isRead'] as bool?) ?? false,
    );
  }
}
