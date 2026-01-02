import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';

/// Google Sign-In Button Widget
/// 
/// Uses renderButton on web (recommended) and regular signIn on mobile.
/// This is the proper way to implement Google Sign-In on Flutter Web.
class GoogleSignInButton extends StatefulWidget {
  final VoidCallback? onSignInComplete;
  final VoidCallback? onError;
  
  const GoogleSignInButton({
    super.key,
    this.onSignInComplete,
    this.onError,
  });

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  bool _isLoading = false;
  
  // Web client ID
  static const String _webClientId = '1094637569339-mua1ut6omtpfdhgq2hes96veehertj1h.apps.googleusercontent.com';
  
  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return _buildWebButton();
    } else {
      return _buildMobileButton();
    }
  }
  
  Widget _buildWebButton() {
    // For web, we use a simple button that triggers Firebase signInWithPopup
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isLoading ? null : _handleWebSignIn,
        icon: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Color(0xFF667eea)),
                ),
              )
            : Image.network(
                'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
                width: 20,
                height: 20,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.g_mobiledata,
                  size: 24,
                  color: Color(0xFF1a1a2e),
                ),
              ),
        label: Text(
          _isLoading ? 'Signing in...' : 'Continue with Google',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1a1a2e),
          padding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: 0,
        ),
      ),
    );
  }
  
  Widget _buildMobileButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isLoading ? null : _handleMobileSignIn,
        icon: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Color(0xFF667eea)),
                ),
              )
            : const Icon(
                Icons.g_mobiledata,
                size: 28,
                color: Color(0xFF1a1a2e),
              ),
        label: Text(
          _isLoading ? 'Signing in...' : 'Continue with Google',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1a1a2e),
          padding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: 0,
        ),
      ),
    );
  }
  
  Future<void> _handleWebSignIn() async {
    setState(() => _isLoading = true);
    
    try {
      // Use Firebase Auth's signInWithPopup directly for web
      // This is more reliable than google_sign_in on web
      final GoogleAuthProvider googleProvider = GoogleAuthProvider();
      googleProvider.addScope('email');
      googleProvider.addScope('profile');
      
      final userCredential = await FirebaseAuth.instance.signInWithPopup(googleProvider);
      
      if (userCredential.user != null) {
        debugPrint('✅ Signed in with Google (web): ${userCredential.user?.email}');
        
        // Create user document in Firestore if it doesn't exist
        final userService = UserService();
        await userService.createUserIfNotExists(userCredential.user!);
        
        widget.onSignInComplete?.call();
      }
    } catch (e) {
      debugPrint('❌ Google Sign-In error (web): $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sign-in failed: ${e.toString().split(']').last}'),
            backgroundColor: const Color(0xFFff6b6b),
          ),
        );
      }
      widget.onError?.call();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  
  Future<void> _handleMobileSignIn() async {
    setState(() => _isLoading = true);
    
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final result = await authService.signInWithGoogle();
      
      if (result?.user != null) {
        // Create user document in Firestore if it doesn't exist
        final userService = UserService();
        await userService.createUserIfNotExists(result!.user!);
        
        widget.onSignInComplete?.call();
      }
    } catch (e) {
      debugPrint('❌ Google Sign-In error (mobile): $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sign-in failed: ${e.toString().split(']').last}'),
            backgroundColor: const Color(0xFFff6b6b),
          ),
        );
      }
      widget.onError?.call();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
