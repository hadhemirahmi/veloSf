# VELOSF — Sprint 1 (Flutter & Firebase)

Projet de Fin d'Études (PFE) : **Application multiplateforme de gestion d'un service de vélos en libre-service « VELOSF »**
ISET Sfax — Licence en Technologies de l'Informatique (DSI)

---

## 🎯 Objectifs réalisés du Sprint 1

| US | Histoire utilisateur | Écrans & Services associés | Statut |
|---|---|---|---|
| **US 1** | Authentification par carte d'adhésion & code secret | `LoginScreen`, `AuthService`, Firebase Authentication | ✅ Réalisé |
| **US 2** | Gestion CRUD des vélos (couleur, type, numéro de série) | `GestionVelosScreen`, `VeloService` | ✅ Réalisé |
| **US 3** | Affectation d'un vélo à une station et suivi de son état | `GestionVelosScreen`, `StationService` | ✅ Réalisé |
| **US 4** | Gestion CRUD des fournisseurs (nom, coordonnées) | `GestionFournisseursScreen`, `FournisseurService` | ✅ Réalisé |
| **US 5** | Liaison d'un nouveau vélo à son fournisseur (liste déroulante) | Dialogue d'ajout de vélo | ✅ Réalisé |
| **US 6** | Consultation des stations et des vélos disponibles | `ConsultationStationsScreen`, `StationService` | ✅ Réalisé |

---

## 📁 Architecture du projet Flutter

```text
sprint1/
├── lib/
│   ├── models/
│   │   ├── utilisateur_model.dart       # Profil & rôle (Admin, Technicien, Client)
│   │   ├── velo_model.dart              # N° série, couleur, type, état, station, fournisseur
│   │   ├── station_model.dart           # Nom, adresse, capacité, coordonnées
│   │   └── fournisseur_model.dart       # Nom, adresse, téléphone, email
│   ├── services/
│   │   ├── auth_service.dart            # Connexion carte + code, vérification rôle
│   │   ├── velo_service.dart            # CRUD vélos + unicité n° série
│   │   ├── fournisseur_service.dart     # CRUD fournisseurs + unicité nom
│   │   └── station_service.dart         # Liste stations + comptage vélos disponibles
│   ├── screens/
│   │   ├── auth/login_screen.dart       # Écran Authentification (Fig 3.2 / 3.10)
│   │   ├── admin/admin_dashboard_screen.dart # Accueil Responsable (Fig 3.11)
│   │   ├── client/client_home_screen.dart    # Accueil Abonné (Fig 3.11)
│   │   ├── velos/gestion_velos_screen.dart   # Gestion des vélos (Fig 3.3 / 3.12 / 3.13)
│   │   ├── fournisseurs/gestion_fournisseurs_screen.dart # Fournisseurs (Fig 3.4 / 3.14)
│   │   └── stations/consultation_stations_screen.dart    # Stations & dispo (Fig 3.5 / 3.15)
│   ├── widgets/
│   │   └── app_navbar.dart              # Barre de navigation par rôle
│   └── main.dart                        # Initialisation & routage
├── firestore.rules                      # Règles de sécurité Firestore par rôle
└── pubspec.yaml                         # Dépendances Flutter & Firebase
```

---

## 🚀 Guide d'exécution et de test

### 1. Installation des dépendances Flutter
Dans votre terminal :
```bash
flutter pub get
```

### 2. Configuration Firebase (Recommandé)
1. Installez FlutterFire CLI :
   ```bash
   dart pub global activate flutterfire_cli
   ```
2. Liez votre projet Firebase :
   ```bash
   flutterfire configure
   ```
3. Déployez les règles Firestore :
   ```bash
   firebase deploy --only firestore:rules
   ```

### 3. Lancer l'application
- **Sur navigateur Web (idéal pour les captures du rapport) :**
  ```bash
  flutter run -d chrome
  ```
- **Sur émulateur Android :**
  ```bash
  flutter run
  ```

---

## 📸 Correspondance des captures d'écran pour le rapport

| N° Figure | Titre dans le rapport | Écran dans l'application |
|---|---|---|
| **Figure 3.10** | Interface « Authentification » | Page `/login` |
| **Figure 3.11** | Interface « Accueil » (responsable / abonné) | Pages `/admin` et `/client` |
| **Figure 3.12** | Interface « Gestion des vélos » | Page `/velos` |
| **Figure 3.13** | Interface « Ajouter un vélo » | Dialogue d'ajout dans `/velos` |
| **Figure 3.14** | Interface « Gestion des fournisseurs » | Page `/fournisseurs` |
| **Figure 3.15** | Interface « Consultation des stations » | Page `/stations` avec sélection |
