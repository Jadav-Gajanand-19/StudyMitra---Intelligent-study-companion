import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

/// Authentication Service - Handles Firebase Authentication
/// 
/// Features:
/// - Google OAuth authentication (mobile only)
/// - Email/Password authentication
/// - Firebase integration
/// - State management with Provider
class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  GoogleSignIn? _googleSignIn;
  
  // Web OAuth Client ID (from Firebase console)
  static const String _webClientId = '1094637569339-mua1ut6omtpfdhgq2hes96veehertj1h.apps.googleusercontent.com';
  
  // Lazy initialize GoogleSignIn with proper config
  GoogleSignIn get googleSignIn {
    _googleSignIn ??= GoogleSignIn(
      clientId: kIsWeb ? _webClientId : null,
      scopes: ['email', 'profile'],
    );
    return _googleSignIn!;
  }
  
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
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      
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
      print('❌ CRITICAL SIGN-IN ERROR: $e');
      return null;
    }
  }
  
  /// Sign out from both Google and Firebase
  Future<void> signOut() async {
    try {
      // Sign out from Firebase first, then Google if initialized
      await _auth.signOut();
      if (_googleSignIn != null) {
        await _googleSignIn!.signOut();
      }
      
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
  
  /// Sign in with email and password
  Future<Map<String, dynamic>> signInWithEmail(String email, String password) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      
      if (kDebugMode) {
        print('✅ Signed in with email: ${userCredential.user?.email}');
      }
      
      notifyListeners();
      return {'success': true, 'user': userCredential.user};
      
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No account found with this email';
          break;
        case 'wrong-password':
          message = 'Incorrect password';
          break;
        case 'invalid-email':
          message = 'Invalid email format';
          break;
        case 'user-disabled':
          message = 'This account has been disabled';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try later';
          break;
        default:
          message = e.message ?? 'Sign-in failed';
      }
      if (kDebugMode) {
        print('❌ Email sign-in error: $e');
      }
      return {'success': false, 'error': message};
    } catch (e) {
      if (kDebugMode) {
        print('❌ Email sign-in error: $e');
      }
      return {'success': false, 'error': 'An unexpected error occurred'};
    }
  }
  
  /// Sign up with email and password
  Future<Map<String, dynamic>> signUpWithEmail(String email, String password, String? displayName) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      
      // Update display name if provided
      if (displayName != null && displayName.isNotEmpty) {
        await userCredential.user?.updateDisplayName(displayName);
      }
      
      if (kDebugMode) {
        print('✅ Signed up with email: ${userCredential.user?.email}');
      }
      
      notifyListeners();
      return {'success': true, 'user': userCredential.user};
      
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message = 'An account already exists with this email';
          break;
        case 'invalid-email':
          message = 'Invalid email format';
          break;
        case 'weak-password':
          message = 'Password is too weak (min 6 characters)';
          break;
        case 'operation-not-allowed':
          message = 'Email/password sign-up is not enabled';
          break;
        default:
          message = e.message ?? 'Sign-up failed';
      }
      if (kDebugMode) {
        print('❌ Email sign-up error: $e');
      }
      return {'success': false, 'error': message};
    } catch (e) {
      if (kDebugMode) {
        print('❌ Email sign-up error: $e');
      }
      return {'success': false, 'error': 'An unexpected error occurred'};
    }
  }
  
  /// Send password reset email
  Future<Map<String, dynamic>> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      
      if (kDebugMode) {
        print('✅ Password reset email sent to: $email');
      }
      
      return {'success': true};
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No account found with this email';
          break;
        case 'invalid-email':
          message = 'Invalid email format';
          break;
        default:
          message = e.message ?? 'Failed to send reset email';
      }
      return {'success': false, 'error': message};
    } catch (e) {
      return {'success': false, 'error': 'An unexpected error occurred'};
    }
  }
}
