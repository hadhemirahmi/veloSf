import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/utilisateur_model.dart';
import 'jwt_service.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UtilisateurModel? _currentUser;
  bool _isLoading = false;
  String? _jwtToken;

  UtilisateurModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;
  String? get jwtToken => _jwtToken ?? JwtService.instance.getActiveToken();

  /// Authentification avec Numéro de carte d'adhésion et Code secret
  /// Conforme à la spécification VELOSF Sprint 1 (Tableau 3.2 & Figure 3.6)
  Future<String?> seConnecter(String numeroCarte, String codeSecret) async {
    if (numeroCarte.trim().isEmpty || codeSecret.trim().isEmpty) {
      return "Veuillez saisir votre numéro de carte et votre code secret.";
    }

    _isLoading = true;
    notifyListeners();

    try {
      // 1. Chercher l'utilisateur associé au numéro de carte dans Firestore
      final querySnapshot = await _firestore
          .collection('utilisateurs')
          .where('numeroCarte', isEqualTo: numeroCarte.trim())
          .limit(1)
          .get();

      String email;
      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        email = doc.data()['email'] ?? '${numeroCarte.trim()}@velosf.tn';
      } else {
        // Fallback email conventionné pour VELOSF
        email = '${numeroCarte.trim()}@velosf.tn';
      }

      // 2. Authentification Firebase Authentication (Jeton JWT)
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: codeSecret.trim(),
      );

      final uid = userCredential.user?.uid;
      if (uid == null) {
        _isLoading = false;
        notifyListeners();
        return "Erreur d'authentification.";
      }

      // 3. Lecture du profil et du rôle dans Cloud Firestore
      final userDoc = await _firestore.collection('utilisateurs').doc(uid).get();

      if (userDoc.exists && userDoc.data() != null) {
        _currentUser = UtilisateurModel.fromMap(userDoc.data()!, userDoc.id);
      } else if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        _currentUser = UtilisateurModel.fromMap(doc.data(), doc.id);
      } else {
        // Création / fallback par défaut si profil non trouvé
        _currentUser = UtilisateurModel(
          id: uid,
          nom: 'Utilisateur',
          prenom: numeroCarte,
          email: email,
          numeroCarte: numeroCarte,
          role: 'Client',
        );
      }

      // 4. Génération ou récupération du Jeton JWT
      String? token;
      try {
        token = await userCredential.user?.getIdToken();
      } catch (_) {}

      if (token == null || token.isEmpty) {
        token = JwtService.instance.generateToken(
          userId: _currentUser!.id,
          name: '${_currentUser!.prenom} ${_currentUser!.nom}'.trim(),
          email: _currentUser!.email,
          role: _currentUser!.role,
          cardNumber: _currentUser!.numeroCarte,
        );
      }
      _jwtToken = token;
      await JwtService.instance.saveActiveToken(token);

      _isLoading = false;
      notifyListeners();
      return null; // Succès
    } on FirebaseAuthException catch (_) {
      _isLoading = false;
      notifyListeners();
      return "Carte ou code secret incorrect"; // Message spécifié dans le cahier des charges (E1)
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return "Erreur de connexion : ${e.toString()}";
    }
  }

  /// Déconnexion
  Future<void> seDeconnecter() async {
    await _auth.signOut();
    await JwtService.instance.clearActiveToken();
    _currentUser = null;
    _jwtToken = null;
    notifyListeners();
  }

  /// Méthode d'aide pour initialiser ou changer le rôle en mode démonstration/test
  void setDemonstrationUser(UtilisateurModel user) {
    _currentUser = user;
    final token = JwtService.instance.generateToken(
      userId: user.id,
      name: '${user.prenom} ${user.nom}'.trim(),
      email: user.email,
      role: user.role,
      cardNumber: user.numeroCarte,
    );
    _jwtToken = token;
    JwtService.instance.saveActiveToken(token);
    notifyListeners();
  }
}
