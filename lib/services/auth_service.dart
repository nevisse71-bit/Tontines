import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'firestore_service.dart';
import 'cycle_service.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestoreService = FirestoreService();
  final CycleService _cycleService = CycleService();

  User? get currentUser => _auth.currentUser;
  bool get isAuthenticated => currentUser != null;
  bool _isLoading = false;
  String? _errorMessage;
  String _userRole = 'user'; // Default role
  
  String get userRole => _userRole;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
    required Function(String error) onError,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      // حمّل الـ role بعد تسجيل الدخول بنجاح
      await _loadUserRole();
      _isLoading = false;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _getErrorMessage(e.code);
      notifyListeners();
      onError(_errorMessage!);
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Une erreur est survenue. Veuillez reessayer.';
      notifyListeners();
      onError(_errorMessage!);
    }
  }
  
  // تحميل الـ role من Firestore
  Future<void> _loadUserRole() async {
    try {
      final user = currentUser;
      if (user != null) {
        final member = await _firestoreService.getMember(user.uid);
        _userRole = member?.role ?? 'user';
        print('👤 User role loaded: $_userRole');
        notifyListeners();
      }
    } catch (e) {
      print('⚠️ Error loading user role: $e');
      _userRole = 'user';
    }
  }

  Future<void> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
    required Function(String error) onError,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update display name
      await userCredential.user?.updateDisplayName(displayName);
      await userCredential.user?.reload();

      final userId = userCredential.user!.uid;

      // Create member record in Firestore
      await _firestoreService.createOrUpdateMember(
        id: userId,
        email: email,
        displayName: displayName,
      );


      _isLoading = false;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _getErrorMessage(e.code);
      notifyListeners();
      onError(_errorMessage!);
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Une erreur est survenue. Veuillez reessayer.';
      notifyListeners();
      onError(_errorMessage!);
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Aucun compte trouve avec cet email.';
      case 'wrong-password':
        return 'Mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Cet email est deja utilise.';
      case 'weak-password':
        return 'Le mot de passe est trop faible.';
      case 'invalid-email':
        return 'Adresse email invalide.';
      case 'too-many-requests':
        return 'Trop de tentatives. Veuillez reessayer plus tard.';
      default:
        return 'Une erreur est survenue. Veuillez reessayer.';
    }
  }
}


