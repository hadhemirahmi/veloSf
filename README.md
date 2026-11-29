# 🚲 VÉLOSF — Système Intelligent de Vélos en Libre-Service (Sfax Métropole)

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![JWT](https://img.shields.io/badge/Auth-JWT%20Tokens-black?logo=jsonwebtokens)](https://jwt.io)
[![License](https://img.shields.io/badge/License-Proprietary%20%2F%20PFE-blue.svg)](#)
[![ISET Sfax](https://img.shields.io/badge/ISET-Sfax%202026--2027-E65100.svg)](#)

> **Application multiplateforme (Mobile & Web)** conçue pour la gestion et l'exploitation d'un service de vélos partagés dans la métropole de Sfax.  
> Réalisée dans le cadre du **Projet de Fin d'Études (PFE)** à l'**Institut Supérieur des Études Technologiques de Sfax (ISET Sfax)** en partenariat avec la **Municipalité de Sfax**.

---

## 📋 Table des Matières
- [Aperçu du Projet](#-aperçu-du-projet)
- [Fonctionnalités Clés par Sprint](#-fonctionnalités-clés-par-sprint)
  - [Sprint 1 : Gestion de Base & Authentification](#sprint-1--gestion-de-base--authentification)
  - [Sprint 2 : Gestion des Locations & Restitution](#sprint-2--gestion-des-locations--restitution)
  - [Sprint 3 : Maintenance, Régulation & Abonnements](#sprint-3--maintenance-régulation--abonnements)
- [Sécurité & Contrôles des Données](#-sécurité--contrôles-des-données)
  - [Authentification JWT](#authentification-jwt)
  - [Contrôles de Saisie (Validators)](#contrôles-de-saisie-validators)
- [Identité Visuelle & Multilingue](#-identité-visuelle--multilingue)
- [Architecture Technique](#-architecture-technique)
- [Installation & Démarrage](#-installation--démarrage)
- [Auteur & Remerciements](#-auteur--remerciements)

---

## 🌟 Aperçu du Projet
**VÉLOSF** vise à promouvoir la mobilité urbaine douce, écologique et connectée au sein du Grand Sfax (Centre-Ville, Gare Centrale, Bab Diwan / Médina, Sakiet Ezzit Technopôle, CHU Habib Bourguiba, Port de Pêche).

L'application couvre l'ensemble des acteurs du système :
- **Responsable (Administrateur)** : pilotage global, gestion des parcs, fournisseurs et validation des adhésions.
- **Technicien de Régulation & Maintenance** : suivi d'état des totems/bornes, déclarations de pannes, planification des réparations en atelier et rééquilibrage du parc par camions.
- **Usager Abonné** : accès direct par carte d'adhésion `VS-2026-XXXX`, déverrouillage instantané et restitution automatique avec calcul géodésique.
- **Usager Occasionnel** : inscription simplifiée via CIN, paiement des frais d'exploitation + caution remboursable, attribution de badge `CDD-2026-XXXX` et remboursement instantané.

---

## 🚀 Fonctionnalités Clés par Sprint

### Sprint 1 : Gestion de Base & Authentification
- **Authentification Adhérent (US 1)** : Connexion sécurisée par numéro de carte d'adhésion et code secret à 4 chiffres.
- **Gestion du Parc de Vélos (US 2, 3, 5)** : Création, modification, déclassement et affectation dynamique des vélos aux différentes stations.
- **Gestion des Fournisseurs (US 4, 5)** : Répertoire des partenaires fabricants avec coordonnées, téléphones tunisiens et adresses email.
- **Consultation des Stations (US 6)** : Carte et liste des stations avec indicateurs en temps réel (taux de disponibilité, bornes occupées et libres).

### Sprint 2 : Gestion des Locations & Restitution
- **Location pour Abonné (US 7)** :
  - Authentification par jeton JWT vérifié.
  - Sélection de la station de départ et du vélo disponible.
  - Déverrouillage instantané de la borne d'attache et enregistrement du mouvement de départ.
- **Pass Usager Occasionnel (US 8, 9, 10)** :
  - **Formulaire d'identité (US 8)** : Contrôle du CIN tunisien (8 chiffres), du téléphone et sélection de l'itinéraire (station départ/destination).
  - **Calculateur de facturation (US 9)** : Calcul automatique des frais d'exploitation (`4 DT / heure`) et intégration de la garantie de sécurité (`50 DT` de caution remboursable).
  - **Attribution Carte Courte Durée & Déverrouillage (US 10)** : Émission de la carte `CDD-2026-XXXX` et déverrouillage de la borne.
- **Restitution & Dépôt avec Recommandation GPS (US 11)** :
  - Simulation de position GPS (Sfax Métropole).
  - **Algorithme de Haversine** : calcul de distance en temps réel et recommandation de la station libre la plus proche disposant de bornes d'attache disponibles (`availableSlots > 0`).
  - Clôture de la location active et réintégration du vélo dans la station d'arrivée.

### Sprint 3 : Maintenance, Régulation & Abonnements
- **Bloc A — Restitution & Vélo Défectueux** :
  - **US 12** : Restitution par usager occasionnel, désactivation de la carte CDD et déblocage immédiat de la caution de `50 DT`.
  - **US 29** : Signalement d'un vélo défectueux avec diagnostic technique et échange instantané contre un vélo fonctionnel.
- **Bloc B — Maintenance du Parc de Vélos** :
  - **US 13 & 28** : Contrôle journalier des totems et stations par les techniciens.
  - **US 14** : Déclaration de réclamations techniques avec niveaux de gravité (*Critique*, *Avertissement*, *Mineur*).
  - **US 15 & 16** : Planification et clôture des interventions de réparation en atelier.
  - **US 17** : Mise hors service définitive de vélos (accidentés ou amortis).
- **Bloc C — Régulation & Itinéraires** :
  - **US 19 & 20** : Définition des itinéraires inter-stations et assignation de la flotte de camions.
  - **US 21 & 22** : Ordres de mission de rééquilibrage et de rapatriement de vélos.
  - **US 23 & 24** : Exécution de mission avec mise à jour automatique des stocks des stations source et destination.
  - **US 25** : Taux de remplissage des stations avec alertes visuelles (*Critique Vide < 15%*, *Critique Plein > 85%*).
- **Bloc D — Inscription & Suivi des Mouvements** :
  - **US 26** : Formulaire de demande d'adhésion en ligne (Mensuel, Annuel, Pass).
  - **US 27** : Interface d'instruction administrative : acceptation avec génération de carte `VS-2026-XXXX` ou rejet.
  - **US 18** : Suivi chronologique de l'ensemble des mouvements de départs et d'arrivées par station.

---

## 🔒 Sécurité & Contrôles des Données

### Authentification JWT
- Implémentation du service [JwtService](file:///c:/Users/hadhe/StudioProjects/veloSf/lib/services/jwt_service.dart) conforme à la spécification RFC 7519.
- Extraction des rôles et contrôle d'expiration (`exp`, `iat`, `role`).
- Stockage chiffré dans [PrefsService](file:///c:/Users/hadhe/StudioProjects/veloSf/lib/services/prefs_service.dart) (`SharedPreferences`).

### Contrôles de Saisie (Validators)
La classe [Validators](file:///c:/Users/hadhe/StudioProjects/veloSf/lib/utils/validators.dart) valide l'intégrité de toutes les données saisies :
- **CIN Tunisienne** : exactement 8 chiffres (`^[0-9]{8}$`).
- **Téléphone Tunisien** : 8 chiffres avec indicatif optionnel `+216` / `00216`.
- **Code PIN** : exactement 4 chiffres (`^[0-9]{4}$`).
- **Email** : validation conforme RFC standard.
- **Série Vélo** : respect du format `SF-XXXX` ou `VL-XXXX`.
- **Durée** : entier positif compris entre 1 et 24 heures.

---

## 🎨 Identité Visuelle & Multilingue

Conçue en accord avec la charte graphique officielle du projet :
- **Bleu Nuit / Marine** : `#0F2A5C` (Stabilité, confiance institutionnelle)
- **Bleu Roi** : `#1D4ED8` (Interactions et actions secondaires)
- **Orange Sfaxien** : `#EA6A10` (Dynamisme, énergie et visibilité)
- **Fond Doux** : `#F4F7FC`

### 🌍 Support Trilingue (i18n)
L'application propose une traduction dynamique intégrale accessible depuis l'AppBar :
1. **Français (FR)** 🇫🇷 : Langue principale du rapport PFE.
2. **Arabe (AR)** 🇹🇳 : Langue locale avec support complet **RTL (Right-to-Left)**.
3. **Anglais (EN)** 🇬🇧 : Langue internationale.

---

## 🏗 Architecture Technique

```
lib/
├── firebase_options.dart      # Configuration Firebase multiplateforme
├── main.dart                  # Point d'entrée de l'application & routage
├── l10n/
│   └── app_translations.dart  # Système de traduction FR / AR (RTL) / EN
├── models/
│   ├── app_models.dart        # Modèles de domaine (Location, Station, Vélo, Carte, etc.)
│   ├── fournisseur_model.dart # Modèle Fournisseur (Sprint 1)
│   ├── station_model.dart     # Modèle Station (Sprint 1)
│   ├── utilisateur_model.dart # Modèle Utilisateur / Authentification
│   └── velo_model.dart        # Modèle Vélo (Sprint 1)
├── screens/
│   ├── home_screen.dart       # Tableau de bord principal & sélecteurs
│   ├── rental_screen.dart     # Sprint 2 (Locations US 7 à 11)
│   ├── return_bike_screen.dart # Sprint 3 Bloc A (Restitution & Échange)
│   ├── maintenance_screen.dart # Sprint 3 Bloc B (Maintenance & Réclamations)
│   ├── routes_and_missions_screen.dart # Sprint 3 Bloc C (Régulation)
│   ├── subscriptions_and_movements_screen.dart # Sprint 3 Bloc D
│   ├── admin/                 # Écrans d'administration (Sprint 1)
│   ├── auth/                  # Écran de connexion (Login)
│   ├── client/                # Espace usager adhérent
│   ├── fournisseurs/          # Gestion du répertoire fournisseurs
│   ├── stations/              # Consultation des stations
│   └── velos/                 # Gestion du parc de vélos
├── services/
│   ├── auth_service.dart      # Authentification Firebase & JWT
│   ├── data_service.dart      # Gestionnaire central d'état et règles métiers
│   ├── firebase_service.dart  # Persistance Cloud Firestore
│   ├── jwt_service.dart       # Service de génération & validation JWT
│   └── prefs_service.dart     # SharedPreferences (Session, Langue, Rôle)
├── theme/
│   └── app_theme.dart         # Thème Material 3 (Bleu & Orange)
└── utils/
    └── validators.dart        # Contrôles et règles de validation de saisie
```

---

## ⚡ Installation & Démarrage

### Prérequis
- [Flutter SDK](https://flutter.dev/docs/get-started/install) (version 3.13 ou supérieure)
- [Dart SDK](https://dart.dev/get-dart)
- Android Studio / VS Code avec extensions Flutter & Dart
- Émulateur Android, iOS ou navigateur Chrome (Web)

### Étapes d'exécution
1. **Cloner le dépôt :**
   ```bash
   git clone https://github.com/hadhe/veloSf.git
   cd veloSf
   ```

2. **Installer les dépendances :**
   ```bash
   flutter pub get
   ```

3. **Lancer l'application :**
   ```bash
   # Sur émulateur ou appareil connecté :
   flutter run

   # Ou sur navigateur Web :
   flutter run -d chrome
   ```

4. **Vérification du code :**
   ```bash
   flutter analyze
   ```

---

## 👤 Auteur & Remerciements
- **Développeur & Concepteur** : **Hadhemi RAHMI**  
- **Établissement** : Institut Supérieur des Études Technologiques de Sfax (**ISET Sfax**)  
- **Département** : Technologies de l'Informatique (TI)  
- **Année Universitaire** : 2026 - 2027  
- **Partenaire** : Municipalité de Sfax (CycloSfaxcity / Métropole de Sfax)
