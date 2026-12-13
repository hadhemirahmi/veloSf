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

enum SubscriptionDurationType {
  courteDuree,
  longueDuree,
}

/// Règles métier d'attribution des rôles selon la durée d'abonnement :
/// - Courte durée -> Utilisateur Occasionnel (carte CDD)
/// - Longue durée -> Utilisateur Abonné (carte VS)
class SubscriptionPlans {
  static const List<String> shortTermFormulas = [
    'Pass Courte Durée 24h - 5 DT',
    'Pass Courte Durée 7 jours - 15 DT',
    'Pass Journalier - 4 DT',
  ];

  static const List<String> longTermFormulas = [
    'Abonnement Mensuel - 35 DT',
    'Abonnement Annuel - 45 DT',
    'Abonnement Étudiant - 30 DT',
  ];

  static List<String> get allFormulas => [
        ...shortTermFormulas,
        ...longTermFormulas,
      ];

  static bool isShortTermFormula(String formula) {
    final f = formula.trim().toLowerCase();
    return f.contains('courte') ||
        f.contains('pass') ||
        f.contains('journalier') ||
        f.contains('24h') ||
        f.contains('7 j') ||
        f.contains('hebdo') ||
        f.contains('cdd');
  }

  static SubscriptionDurationType durationTypeForFormula(String formula) {
    return isShortTermFormula(formula)
        ? SubscriptionDurationType.courteDuree
        : SubscriptionDurationType.longueDuree;
  }

  static UserRole roleForFormula(String formula) {
    return isShortTermFormula(formula) ? UserRole.occasional : UserRole.subscriber;
  }

  static String roleNameForFormula(String formula) {
    return isShortTermFormula(formula) ? 'Occasionnel' : 'Abonné';
  }

  static String cardPrefixForFormula(String formula) {
    return isShortTermFormula(formula) ? 'CDD-2026-' : 'VS-2026-';
  }

  static String durationLabel(SubscriptionDurationType type) {
    return type == SubscriptionDurationType.courteDuree
        ? 'Courte durée'
        : 'Longue durée';
  }
}

/// Classe TypeVélo (Diagramme de classes : codeType, libellé)
class TypeVeloModel {
  final String codeType;
  final String libelle;

  const TypeVeloModel({
    required this.codeType,
    required this.libelle,
  });

  static const List<TypeVeloModel> defaultTypes = [
    TypeVeloModel(codeType: 'TYP-VIL', libelle: 'Ville'),
    TypeVeloModel(codeType: 'TYP-VTT', libelle: 'VTT'),
    TypeVeloModel(codeType: 'TYP-ELEC', libelle: 'Électrique'),
    TypeVeloModel(codeType: 'TYP-CRG', libelle: 'Cargo'),
  ];

  static String inferCodeType(String libelle) {
    final l = libelle.trim().toLowerCase();
    if (l.contains('vtt')) return 'TYP-VTT';
    if (l.contains('élec') || l.contains('elec')) return 'TYP-ELEC';
    if (l.contains('cargo')) return 'TYP-CRG';
    return 'TYP-VIL';
  }

  static String inferLibelle(String codeType) {
    return defaultTypes
            .where((t) => t.codeType.toUpperCase() == codeType.toUpperCase())
            .map((t) => t.libelle)
            .firstOrNull ??
        'Ville';
  }

  Map<String, dynamic> toMap() {
    return {
      'codeType': codeType,
      'libelle': libelle,
    };
  }

  factory TypeVeloModel.fromMap(Map<String, dynamic> data, String id) {
    return TypeVeloModel(
      codeType: (data['codeType'] as String?) ?? id,
      libelle: (data['libelle'] as String?) ?? (data['label'] as String?) ?? 'Ville',
    );
  }
}

DateTime _parseFlexibleDate(dynamic d) {
  if (d is DateTime) return d;
  if (d is String) return DateTime.tryParse(d) ?? DateTime.now();
  if (d != null) {
    try {
      final dynamic converted = (d as dynamic).toDate();
      if (converted is DateTime) return converted;
    } catch (_) {}
  }
  return DateTime.now();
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

  // Alias conformes au diagramme de classes (Station : idStation, adresse, capacité)
  String get idStation => id;
  String get adresse => address;
  int get capacite => capacity;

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
  final String typeCode; // Référence TypeVélo.codeType
  final String type; // Ville, VTT, Électrique, Cargo
  final String fournisseurId; // Référence Fournisseur.idFournisseur
  final String supplier;
  final DateTime dateAcquisition;
  String stationId; // 0..1 Station (vide si loué / hors station)
  BikeStatus status;
  String? decommissionReason; // Amorti, Accidenté

  BikeModel({
    required this.id,
    required this.serialNumber,
    required this.color,
    String? typeCode,
    required this.type,
    this.fournisseurId = '',
    required this.supplier,
    DateTime? dateAcquisition,
    required this.stationId,
    this.status = BikeStatus.disponible,
    this.decommissionReason,
  })  : typeCode = typeCode ?? TypeVeloModel.inferCodeType(type),
        dateAcquisition = dateAcquisition ?? DateTime.now();

  // Alias conformes au diagramme de classes (Vélo : numSérie, couleur, état, dateAcquisition)
  String get numSerie => serialNumber;
  String get couleur => color;
  BikeStatus get etat => status;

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

    final parsedType = (data['type'] as String?) ?? 'Ville';
    return BikeModel(
      id: id,
      serialNumber: (data['serialNumber'] as String?) ?? (data['numeroSerie'] as String?) ?? id,
      color: (data['color'] as String?) ?? (data['couleur'] as String?) ?? '',
      typeCode: (data['codeType'] as String?) ??
          (data['typeCode'] as String?) ??
          TypeVeloModel.inferCodeType(parsedType),
      type: parsedType,
      fournisseurId: (data['fournisseurId'] as String?) ?? '',
      supplier: (data['supplier'] as String?) ?? (data['fournisseurNom'] as String?) ?? '',
      dateAcquisition: _parseFlexibleDate(data['dateAcquisition'] ?? data['dateAjout']),
      // Accept all possible Firestore field names for the 0..1 station reference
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
  final String technicianId; // Référence Technicien.idTechnicien
  final String technicianName;
  final String diagnostic;
  final String severity; // Critique, Avertissement, Mineur
  final DateTime date;
  ComplaintStatus status;

  ComplaintModel({
    required this.id,
    required this.bikeId,
    this.technicianId = '',
    required this.technicianName,
    required this.diagnostic,
    required this.severity,
    required this.date,
    this.status = ComplaintStatus.ouverte,
  });

  // Alias conformes au diagramme (Réclamation : numRéclamation, dateRéclamation, diagnostic)
  String get numReclamation => id;
  DateTime get dateReclamation => date;

  Map<String, dynamic> toMap() {
    return {
      'numReclamation': id,
      'bikeId': bikeId,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'diagnostic': diagnostic,
      'severity': severity,
      'date': date.toIso8601String(),
      'status': status.name,
    };
  }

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

    return ComplaintModel(
      id: id,
      bikeId: (data['bikeId'] as String?) ?? (data['veloId'] as String?) ?? '',
      technicianId: (data['technicianId'] as String?) ?? (data['idTechnicien'] as String?) ?? '',
      technicianName: (data['technicianName'] as String?) ?? (data['nomTechnicien'] as String?) ?? '',
      diagnostic: (data['diagnostic'] as String?) ?? '',
      severity: (data['severity'] as String?) ?? (data['gravite'] as String?) ?? 'Avertissement',
      date: _parseFlexibleDate(data['date']),
      status: parseStatus(data['status'] as String?),
    );
  }
}

class RepairModel {
  final String id;
  final String complaintId; // 1 Réclamation -> 0..1 Réparation
  final String bikeId;
  final String technicianId;
  final String technicianName;
  final DateTime scheduledDate;
  final String description; // Diagramme : Réparation.description
  final String workshop;
  RepairStatus status;
  DateTime? closedDate;
  String? notes;

  RepairModel({
    required this.id,
    required this.complaintId,
    required this.bikeId,
    this.technicianId = '',
    required this.technicianName,
    required this.scheduledDate,
    this.description = '',
    required this.workshop,
    this.status = RepairStatus.planifiee,
    this.closedDate,
    this.notes,
  });

  // Alias conformes au diagramme (Réparation : numRéparation, datePlanifiée, description)
  String get numReparation => id;
  DateTime get datePlanifiee => scheduledDate;

  Map<String, dynamic> toMap() {
    return {
      'numReparation': id,
      'complaintId': complaintId,
      'bikeId': bikeId,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'scheduledDate': scheduledDate.toIso8601String(),
      'description': description,
      'workshop': workshop,
      'status': status.name,
      if (closedDate != null) 'closedDate': closedDate!.toIso8601String(),
      if (notes != null) 'notes': notes,
    };
  }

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

    return RepairModel(
      id: id,
      complaintId: (data['complaintId'] as String?) ?? (data['reclamationId'] as String?) ?? '',
      bikeId: (data['bikeId'] as String?) ?? (data['veloId'] as String?) ?? '',
      technicianId: (data['technicianId'] as String?) ?? (data['idTechnicien'] as String?) ?? '',
      technicianName: (data['technicianName'] as String?) ?? (data['nomTechnicien'] as String?) ?? '',
      scheduledDate: _parseFlexibleDate(data['scheduledDate']),
      description: (data['description'] as String?) ?? (data['notes'] as String?) ?? '',
      workshop: (data['workshop'] as String?) ?? (data['atelier'] as String?) ?? '',
      status: parseStatus(data['status'] as String?),
      closedDate: data['closedDate'] != null ? _parseFlexibleDate(data['closedDate']) : null,
      notes: data['notes'] as String?,
    );
  }
}

class TruckModel {
  final String id;
  final String plateNumber; // Diagramme : Camion.matricule
  final String modelName;
  final int capacity; // Diagramme : Camion.capacité
  int currentLoad;

  TruckModel({
    required this.id,
    required this.plateNumber,
    required this.modelName,
    required this.capacity,
    this.currentLoad = 0,
  });

  String get matricule => plateNumber;
  int get capacite => capacity;

  Map<String, dynamic> toMap() {
    return {
      'matricule': plateNumber,
      'modelName': modelName,
      'capacite': capacity,
      'currentLoad': currentLoad,
    };
  }

  factory TruckModel.fromMap(Map<String, dynamic> data, String id) {
    return TruckModel(
      id: id,
      plateNumber: (data['matricule'] as String?) ?? (data['plateNumber'] as String?) ?? id,
      modelName: (data['modelName'] as String?) ?? 'Camion Régulateur',
      capacity: ((data['capacite'] ?? data['capacity']) as num?)?.toInt() ?? 18,
      currentLoad: (data['currentLoad'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Classe Étape (Diagramme : ordre, nbVélosÀPrélever, nbVélosÀDéposer ; passe par 1 Station)
class EtapeModel {
  final int ordre;
  final String stationId;
  final int nbVelosAPrelever;
  final int nbVelosADeposer;

  const EtapeModel({
    required this.ordre,
    required this.stationId,
    this.nbVelosAPrelever = 0,
    this.nbVelosADeposer = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'ordre': ordre,
      'stationId': stationId,
      'nbVelosAPrelever': nbVelosAPrelever,
      'nbVelosADeposer': nbVelosADeposer,
    };
  }

  factory EtapeModel.fromMap(Map<String, dynamic> data) {
    return EtapeModel(
      ordre: (data['ordre'] as num?)?.toInt() ?? 1,
      stationId: (data['stationId'] as String?) ?? '',
      nbVelosAPrelever: (data['nbVelosAPrelever'] as num?)?.toInt() ?? 0,
      nbVelosADeposer: (data['nbVelosADeposer'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Classe Itinéraire (Diagramme : numItinéraire, dateÉdition ; comprend 2..* Étape)
class RouteModel {
  final String id;
  final String name;
  final DateTime dateEdition;
  final List<EtapeModel> etapes; // 2..* Étapes
  final String sourceStationId;
  final String destStationId;
  final String truckId;
  final double distanceKm;
  final int estimatedMinutes;

  RouteModel({
    required this.id,
    required this.name,
    DateTime? dateEdition,
    List<EtapeModel>? etapes,
    required this.sourceStationId,
    required this.destStationId,
    required this.truckId,
    required this.distanceKm,
    required this.estimatedMinutes,
  })  : dateEdition = dateEdition ?? DateTime.now(),
        etapes = (etapes != null && etapes.length >= 2)
            ? etapes
            : [
                EtapeModel(ordre: 1, stationId: sourceStationId, nbVelosAPrelever: 5, nbVelosADeposer: 0),
                EtapeModel(ordre: 2, stationId: destStationId, nbVelosAPrelever: 0, nbVelosADeposer: 5),
              ];

  String get numItineraire => id;

  Map<String, dynamic> toMap() {
    return {
      'numItineraire': id,
      'name': name,
      'dateEdition': dateEdition.toIso8601String(),
      'etapes': etapes.map((e) => e.toMap()).toList(),
      'sourceStationId': etapes.isNotEmpty ? etapes.first.stationId : sourceStationId,
      'destStationId': etapes.isNotEmpty ? etapes.last.stationId : destStationId,
      'truckId': truckId,
      'distanceKm': distanceKm,
      'estimatedMinutes': estimatedMinutes,
    };
  }

  factory RouteModel.fromMap(Map<String, dynamic> data, String id) {
    final rawEtapes = data['etapes'] as List<dynamic>?;
    final parsedEtapes = rawEtapes
            ?.whereType<Map>()
            .map((e) => EtapeModel.fromMap(Map<String, dynamic>.from(e)))
            .toList()
          ?..sort((a, b) => a.ordre.compareTo(b.ordre));

    final src = (data['sourceStationId'] as String?) ??
        (data['stationDepartId'] as String?) ??
        (data['source'] as String?) ??
        (parsedEtapes != null && parsedEtapes.isNotEmpty ? parsedEtapes.first.stationId : '');
    final dst = (data['destStationId'] as String?) ??
        (data['stationArriveeId'] as String?) ??
        (data['dest'] as String?) ??
        (parsedEtapes != null && parsedEtapes.isNotEmpty ? parsedEtapes.last.stationId : '');

    return RouteModel(
      id: id,
      name: (data['name'] as String?) ?? (data['nom'] as String?) ?? '',
      dateEdition: data['dateEdition'] != null ? _parseFlexibleDate(data['dateEdition']) : DateTime.now(),
      etapes: parsedEtapes,
      sourceStationId: src,
      destStationId: dst,
      truckId: (data['truckId'] as String?) ?? (data['camionId'] as String?) ?? '',
      distanceKm: ((data['distanceKm'] ?? data['distance']) as num?)?.toDouble() ?? 0.0,
      estimatedMinutes: ((data['estimatedMinutes'] ?? data['dureeEstimee']) as num?)?.toInt() ?? 0,
    );
  }
}

/// Classe OrdreMission (Diagramme : numOrdre, dateMission ; exécuté par 1 Technicien, utilise 1 Camion, suit 1 Itinéraire)
class MissionModel {
  final String id;
  final String routeId;
  final String truckId;
  final String technicianId;
  final String technicianName;
  final String type; // Rééquilibrage, Rapatriement
  final DateTime date;
  MissionStatus status;
  int bikesMoved;

  MissionModel({
    required this.id,
    required this.routeId,
    required this.truckId,
    this.technicianId = '',
    required this.technicianName,
    required this.type,
    required this.date,
    this.status = MissionStatus.affectee,
    this.bikesMoved = 0,
  });

  String get numOrdre => id;
  DateTime get dateMission => date;

  Map<String, dynamic> toMap() {
    return {
      'numOrdre': id,
      'routeId': routeId,
      'truckId': truckId,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'type': type,
      'date': date.toIso8601String(),
      'status': status.name,
      'bikesMoved': bikesMoved,
    };
  }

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

    return MissionModel(
      id: id,
      routeId: (data['routeId'] as String?) ?? '',
      truckId: (data['truckId'] as String?) ?? '',
      technicianId: (data['technicianId'] as String?) ?? (data['idTechnicien'] as String?) ?? '',
      technicianName: (data['technicianName'] as String?) ?? (data['nomTechnicien'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'Rééquilibrage des stations',
      date: _parseFlexibleDate(data['date']),
      status: parseStatus(data['status'] as String?),
      bikesMoved: ((data['bikesMoved'] ?? data['velosDeplaces']) as num?)?.toInt() ?? 0,
    );
  }
}

class SubscriptionApplicationModel {
  final String id;
  final String? userId;
  final String fullName;
  final String cin;
  final String email;
  final String phone;
  final String formula;
  final SubscriptionDurationType durationType;
  final String desiredPin;
  final DateTime applicationDate;
  SubscriptionStatus status;
  String? generatedCardNumber;

  SubscriptionApplicationModel({
    required this.id,
    this.userId,
    required this.fullName,
    required this.cin,
    required this.email,
    required this.phone,
    required this.formula,
    SubscriptionDurationType? durationType,
    required this.desiredPin,
    required this.applicationDate,
    this.status = SubscriptionStatus.enAttente,
    this.generatedCardNumber,
  }) : durationType = durationType ?? SubscriptionPlans.durationTypeForFormula(formula);

  bool get isShortTerm => durationType == SubscriptionDurationType.courteDuree;
  UserRole get targetRole => isShortTerm ? UserRole.occasional : UserRole.subscriber;
  String get targetRoleName => isShortTerm ? 'Occasionnel' : 'Abonné';

  Map<String, dynamic> toMap() {
    return {
      if (userId != null) 'userId': userId,
      'fullName': fullName,
      'cin': cin,
      'email': email,
      'phone': phone,
      'formula': formula,
      'durationType': durationType.name,
      'applicationDate': applicationDate.toIso8601String(),
      'status': status.name,
      'generatedCardNumber': generatedCardNumber,
    };
  }

  /// Reconstruit un SubscriptionApplicationModel depuis un document Firestore
  factory SubscriptionApplicationModel.fromMap(Map<String, dynamic> data, String id) {
    SubscriptionStatus parseStatus(String? s) {
      switch (s) {
        case 'acceptee': return SubscriptionStatus.acceptee;
        case 'refusee': return SubscriptionStatus.refusee;
        default: return SubscriptionStatus.enAttente;
      }
    }

    final formula = (data['formula'] as String?) ?? '';
    final rawDuration = data['durationType'] as String?;
    final parsedDuration = rawDuration == SubscriptionDurationType.courteDuree.name
        ? SubscriptionDurationType.courteDuree
        : (rawDuration == SubscriptionDurationType.longueDuree.name
            ? SubscriptionDurationType.longueDuree
            : SubscriptionPlans.durationTypeForFormula(formula));

    return SubscriptionApplicationModel(
      id: id,
      userId: data['userId'] as String?,
      fullName: (data['fullName'] as String?) ?? '',
      cin: (data['cin'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      formula: formula,
      durationType: parsedDuration,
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
  final String? utilisateurId; // Référence Utilisateur.idUtilisateur (effectuée par 1 Utilisateur)
  final String userIdentifier; // Numéro carte ou CIN
  final String userType; // 'Abonné' ou 'Occasionnel'
  final double fraisExploitation;
  final double garantie; // 50 DT pour occasionnel, 0 pour abonné
  final String? carteCourteDuree; // 0..1 CarteCourteDurée utilisée pour la location

  LocationModel({
    required this.id,
    required this.dateHeureDebut,
    this.dateHeureFin,
    required this.dureePrevueHeures,
    this.statut = LocationStatus.enCours,
    required this.veloSerialNumber,
    required this.stationDepartId,
    this.stationArriveeId,
    this.utilisateurId,
    required this.userIdentifier,
    required this.userType,
    required this.fraisExploitation,
    this.garantie = 0.0,
    this.carteCourteDuree,
  });

  String get numLocation => id;
  double get montantTotal => fraisExploitation + garantie;
  bool get isEnCours => statut == LocationStatus.enCours;

  Map<String, dynamic> toMap() {
    return {
      'numLocation': id,
      'dateHeureDebut': dateHeureDebut.toIso8601String(),
      'dateHeureFin': dateHeureFin?.toIso8601String(),
      'dureePrevueHeures': dureePrevueHeures,
      'statut': statut.name,
      'veloSerialNumber': veloSerialNumber,
      'stationDepartId': stationDepartId,
      'stationArriveeId': stationArriveeId,
      if (utilisateurId != null) 'utilisateurId': utilisateurId,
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
      utilisateurId: data['utilisateurId'] as String?,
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

/// Classe Carte / CarteCourteDurée
/// (Diagramme : numCarte, durée, fraisExploitation, montantGarantie)
class CarteModel {
  final String numero;
  final String type; // 'Adhésion' ou 'Courte durée'
  final DateTime dateEmission;
  final DateTime dateExpiration;
  final int dureeHeures;
  final double fraisExploitation;
  final double montantGarantie;
  String etat; // 'Active', 'Expirée', 'Restituée'
  final String titulaireIdentifiant;
  final String? locationId; // 0..1 CarteCourteDurée utilisée pour 1 Location

  CarteModel({
    required this.numero,
    required this.type,
    required this.dateEmission,
    required this.dateExpiration,
    this.dureeHeures = 24,
    this.fraisExploitation = 0.0,
    this.montantGarantie = 0.0,
    this.etat = 'Active',
    required this.titulaireIdentifiant,
    this.locationId,
  });

  String get numCarte => numero;
  int get duree => dureeHeures;
  bool get isActive => etat == 'Active' && DateTime.now().isBefore(dateExpiration);

  Map<String, dynamic> toMap() {
    return {
      'numCarte': numero,
      'type': type,
      'dateEmission': dateEmission.toIso8601String(),
      'dateExpiration': dateExpiration.toIso8601String(),
      'duree': dureeHeures,
      'fraisExploitation': fraisExploitation,
      'montantGarantie': montantGarantie,
      'etat': etat,
      'titulaireIdentifiant': titulaireIdentifiant,
      if (locationId != null) 'locationId': locationId,
    };
  }

  factory CarteModel.fromMap(Map<String, dynamic> data, String id) {
    return CarteModel(
      numero: (data['numCarte'] as String?) ?? (data['numero'] as String?) ?? id,
      type: (data['type'] as String?) ?? 'Courte durée',
      dateEmission: _parseFlexibleDate(data['dateEmission']),
      dateExpiration: _parseFlexibleDate(data['dateExpiration']),
      dureeHeures: ((data['duree'] ?? data['dureeHeures']) as num?)?.toInt() ?? 24,
      fraisExploitation: (data['fraisExploitation'] as num?)?.toDouble() ?? 0.0,
      montantGarantie: (data['montantGarantie'] as num?)?.toDouble() ?? 0.0,
      etat: (data['etat'] as String?) ?? 'Active',
      titulaireIdentifiant: (data['titulaireIdentifiant'] as String?) ?? '',
      locationId: data['locationId'] as String?,
    );
  }
}

typedef CarteCourteDureeModel = CarteModel;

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
