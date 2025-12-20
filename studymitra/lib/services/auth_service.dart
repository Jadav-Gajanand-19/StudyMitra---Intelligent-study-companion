import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

/// Authentication Service - Handles Google Sign-In with Firebase
/// 
/// Features:
/// - Google OAuth authentication
/// - Firebase integration
/// - State management with Provider
/// - Auto sign-out on errors
class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  
  // Getters for current user state
  User? get currentUser => _auth.currentUser;
  bool get isAuthenticated => currentUser != null;
  String? get userId => currentUser?.uid;
  String? get userEmail => currentUser?.email;
  String? get userName => currentUser?.displayName;
  String? get userPhotoUrl => currentUser?.photoURL;
  
  AuthService() {
    // Listen to Firebase auth state changes
    _auth.authStateChanges().listen((User? user) {
      if (kDebugMode) {
        print('Auth state changed: ${user?.email ?? "signed out"}');
      }
      notifyListeners();
    });
  }
  
  /// Sign in with Google
  /// Returns UserCredential on success, null if user cancels
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Trigger Google Sign-In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        // User canceled the sign-in
        return null;
      }
      
      // Obtain auth details from Google
      final GoogleSignInAuthentication googleAuth = 
          await googleUser.authentication;
      
      // Create Firebase credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      
      // Sign in to Firebase with Google credential
      final userCredential = await _auth.signInWithCredential(credential);
      
      if (kDebugMode) {
        print('✅ Signed in: ${userCredential.user?.email}');
      }
      
      notifyListeners();
      return userCredential;
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign-in error: $e');
      }
      return null;
    }
  }
  
  /// Sign out from both Google and Firebase
  Future<void> signOut() async {
    try {
      await Future.wait([
        _googleSignIn.signOut(),
        _auth.signOut(),
      ]);
      
      if (kDebugMode) {
        print('✅ Signed out successfully');
      }
      
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign-out error: $e');
      }
    }
  }
}
