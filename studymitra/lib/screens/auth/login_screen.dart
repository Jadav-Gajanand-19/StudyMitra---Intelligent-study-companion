import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../onboarding/welcome_onboarding_screen.dart';
import '../home/dashboard_screen.dart';
import '../../services/auth_service.dart';
import '../../widgets/google_sign_in_button.dart';

/// Animated Login Screen - Full Authentication
/// 
/// Features:
/// - Dark blue gradient background
/// - Google Sign-In integration
/// - Email/Password authentication
/// - Sign Up mode toggle
/// - Password reset
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  // Animation controllers - initialized in initState
  AnimationController? _fadeController;
  AnimationController? _slideController;
  AnimationController? _buttonController;
  AnimationController? _glowController;

  // Animations - initialized in initState
  Animation<double>? _logoFade;
  Animation<double>? _logoScale;
  Animation<double>? _titleFade;
  Animation<Offset>? _titleSlide;
  Animation<double>? _subtitleFade;
  Animation<Offset>? _subtitleSlide;
  Animation<double>? _buttonFade;
  Animation<Offset>? _buttonSlide;
  Animation<double>? _glowPulse;

  // State
  bool _isLoading = false;
  bool _isSignUpMode = false;
  bool _obscurePassword = true;
  bool _initialized = false;
  
  // Controllers
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _glowController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    // Logo animations
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _fadeController!,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    _logoScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _fadeController!,
        curve: Curves.elasticOut,
      ),
    );

    // Title animations
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _slideController!,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _slideController!,
        curve: Curves.easeOut,
      ),
    );

    // Subtitle animations
    _subtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _slideController!,
        curve: const Interval(0.3, 0.8, curve: Curves.easeIn),
      ),
    );

    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _slideController!,
        curve: const Interval(0.2, 0.7, curve: Curves.easeOut),
      ),
    );

    // Button animations
    _buttonFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _buttonController!,
        curve: Curves.easeIn,
      ),
    );

    _buttonSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _buttonController!,
        curve: Curves.easeOut,
      ),
    );

    // Glow pulse
    _glowPulse = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _glowController!,
        curve: Curves.easeInOut,
      ),
    );

    _initialized = true;

    // Start animations
    _startAnimations();
  }

  void _startAnimations() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _fadeController?.forward();

    await Future.delayed(const Duration(milliseconds: 400));
    _slideController?.forward();

    await Future.delayed(const Duration(milliseconds: 300));
    _buttonController?.forward();
  }

  @override
  void dispose() {
    _fadeController?.dispose();
    _slideController?.dispose();
    _buttonController?.dispose();
    _glowController?.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignIn() async {
    
    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final result = await authService.signInWithGoogle();
      
      if (result != null && mounted) {
        final userId = result.user?.uid;
        bool hasSelectedExam = false;
        
        // Check if user has already selected an exam (the real indicator of completed onboarding)
        if (userId != null) {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();
          hasSelectedExam = userDoc.exists && userDoc.data()?['examType'] != null;
        }
        
        if (hasSelectedExam) {
          // Returning user with exam already selected - go to dashboard
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          );
        } else {
          // New user or no exam selected - show feature onboarding screens first
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const WelcomeOnboardingScreen()),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showError('Sign-in failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleEmailAuth() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    
    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      Map<String, dynamic> result;
      
      if (_isSignUpMode) {
        result = await authService.signUpWithEmail(
          _emailController.text,
          _passwordController.text,
          _nameController.text.isNotEmpty ? _nameController.text : null,
        );
      } else {
        result = await authService.signInWithEmail(
          _emailController.text,
          _passwordController.text,
        );
      }
      
      if (result['success'] == true && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const WelcomeOnboardingScreen()),
        );
      } else if (mounted) {
        _showError(result['error']?.toString() ?? 'Authentication failed');
      }
    } catch (e) {
      if (mounted) {
        _showError('An error occurred: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleForgotPassword() async {
    if (_emailController.text.isEmpty) {
      _showError('Please enter your email first');
      return;
    }
    
    final authService = Provider.of<AuthService>(context, listen: false);
    final result = await authService.sendPasswordResetEmail(_emailController.text);
    
    if (result['success'] == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset email sent! Check your inbox.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      _showError(result['error']?.toString() ?? 'Failed to send reset email');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFff6b6b),
      ),
    );
  }

  // Helper to safely get animation values
  double _getAnimValue(Animation<double>? anim, [double defaultValue = 1.0]) {
    return anim?.value ?? defaultValue;
  }

  Offset _getOffsetValue(Animation<Offset>? anim) {
    return anim?.value ?? Offset.zero;
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a1a2e),
              Color(0xFF16213e),
              Color(0xFF0f3460),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Floating book icons in background
              Positioned(
                top: 60,
                left: 20,
                child: Icon(Icons.menu_book_outlined, size: 50, color: Colors.white.withOpacity(0.1)),
              ),
              Positioned(
                top: 120,
                right: 50,
                child: Icon(Icons.auto_stories_outlined, size: 35, color: Colors.white.withOpacity(0.08)),
              ),
              Positioned(
                top: 200,
                right: 20,
                child: Icon(Icons.book_outlined, size: 28, color: Colors.white.withOpacity(0.06)),
              ),
              
              // Back arrow (top left)
              Positioned(
                top: 20,
                left: 16,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white.withOpacity(0.7)),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
              
              // Secure Login badge (top right)
              Positioned(
                top: 20,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 16,
                        color: Colors.white.withOpacity(0.7),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'SECURE LOGIN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withOpacity(0.7),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Main content
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Animated logo with glow
                        AnimatedBuilder(
                          animation: Listenable.merge([
                            _fadeController,
                            _glowController,
                          ].whereType<Listenable>().toList()),
                          builder: (context, child) {
                            return Opacity(
                              opacity: _getAnimValue(_logoFade, 0.0),
                              child: Transform.scale(
                                scale: _getAnimValue(_logoScale, 0.5),
                                child: Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFF667eea).withOpacity(0.8),
                                        const Color(0xFF764ba2).withOpacity(0.6),
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF667eea)
                                            .withOpacity(0.4 * _getAnimValue(_glowPulse, 0.5)),
                                        blurRadius: 40 * _getAnimValue(_glowPulse, 0.5),
                                        spreadRadius: 10 * _getAnimValue(_glowPulse, 0.5),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.school,
                                    size: 45,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 40),

                        // Title
                        AnimatedBuilder(
                          animation: _slideController ?? const AlwaysStoppedAnimation(1.0),
                          builder: (context, child) {
                            return SlideTransition(
                              position: _titleSlide ?? const AlwaysStoppedAnimation(Offset.zero),
                              child: Opacity(
                                opacity: _getAnimValue(_titleFade, 0.0),
                                child: Text(
                                  _isSignUpMode ? 'Create Account' : 'Welcome Back',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 12),

                        // Subtitle
                        AnimatedBuilder(
                          animation: _slideController ?? const AlwaysStoppedAnimation(1.0),
                          builder: (context, child) {
                            return SlideTransition(
                              position: _subtitleSlide ?? const AlwaysStoppedAnimation(Offset.zero),
                              child: Opacity(
                                opacity: _getAnimValue(_subtitleFade, 0.0),
                                  child: Text(
                                    _isSignUpMode 
                                        ? 'Join StudyMitra and start learning!'
                                        : 'Your personal AI tutor is ready.',
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: Colors.white.withOpacity(0.6),
                                      letterSpacing: 0.3,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 40),

                        // Google Sign-In button
                        AnimatedBuilder(
                            animation: _buttonController ?? const AlwaysStoppedAnimation(1.0),
                            builder: (context, child) {
                              return SlideTransition(
                                position: _buttonSlide ?? const AlwaysStoppedAnimation(Offset.zero),
                                child: Opacity(
                                  opacity: _getAnimValue(_buttonFade, 0.0),
                                  child: GoogleSignInButton(
                                    onSignInComplete: () async {
                                      // Check if user has exam selected
                                      final userId = FirebaseAuth.instance.currentUser?.uid;
                                      bool hasExam = false;
                                      if (userId != null) {
                                        final doc = await FirebaseFirestore.instance
                                            .collection('users').doc(userId).get();
                                        hasExam = doc.exists && doc.data()?['examType'] != null;
                                      }
                                      if (hasExam) {
                                        Navigator.of(context).pushReplacement(
                                          MaterialPageRoute(builder: (_) => const DashboardScreen()),
                                        );
                                      } else {
                                        Navigator.of(context).pushReplacement(
                                          MaterialPageRoute(builder: (_) => const WelcomeOnboardingScreen()),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              );
                            },
                        ),
                        const SizedBox(height: 24),
                        // OR divider
                        Opacity(
                          opacity: _getAnimValue(_buttonFade, 0.0) * 0.8,
                          child: Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  color: Colors.white.withOpacity(0.3),
                                  thickness: 1,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  'OR',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.5),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color: Colors.white.withOpacity(0.3),
                                  thickness: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Name field (only for sign up)
                        if (_isSignUpMode)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: TextFormField(
                              controller: _nameController,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                prefixIcon: Icon(
                                  Icons.person_outline,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                                hintText: 'Your name',
                                hintStyle: TextStyle(
                                  color: Colors.white.withOpacity(0.4),
                                  fontSize: 15,
                                ),
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.1),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 16,
                                ),
                              ),
                            ),
                          ),

                        // Email field
                        TextFormField(
                          controller: _emailController,
                          style: const TextStyle(color: Colors.white),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your email';
                            }
                            if (!value.contains('@')) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            prefixIcon: Icon(
                              Icons.email_outlined,
                              color: Colors.white.withOpacity(0.5),
                            ),
                            hintText: 'Email address',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                              fontSize: 15,
                            ),
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.1),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 16,
                            ),
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),

                        const SizedBox(height: 16),

                        // Password field
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: const TextStyle(color: Colors.white),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your password';
                            }
                            if (_isSignUpMode && value.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            prefixIcon: Icon(
                              Icons.lock_outline,
                              color: Colors.white.withOpacity(0.5),
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword 
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: Colors.white.withOpacity(0.5),
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            hintText: 'Password',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                              fontSize: 15,
                            ),
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.1),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 16,
                            ),
                          ),
                        ),

                        // Forgot password (only for sign in)
                        if (!_isSignUpMode)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _handleForgotPassword,
                              child: Text(
                                'Forgot Password?',
                                style: TextStyle(
                                  color: const Color(0xFF667eea).withOpacity(0.8),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),

                        const SizedBox(height: 16),

                        // Sign In / Sign Up button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleEmailAuth,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF667eea),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 24,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(Colors.white),
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _isSignUpMode ? 'Create Account' : 'Continue with Email',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.arrow_forward, size: 18),
                                    ],
                                  ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Toggle Sign In / Sign Up
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isSignUpMode 
                                  ? 'Already have an account? '
                                  : "Don't have an account? ",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.6),
                                fontSize: 14,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _isSignUpMode = !_isSignUpMode;
                                });
                              },
                              child: Text(
                                _isSignUpMode ? 'Sign In' : 'Sign Up',
                                style: const TextStyle(
                                  color: Color(0xFF667eea),
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // Terms and Privacy
                        Text.rich(
                          TextSpan(
                            text: 'By continuing, you agree to our ',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.5),
                            ),
                            children: [
                              TextSpan(
                                text: 'Terms',
                                style: TextStyle(
                                  decoration: TextDecoration.underline,
                                  color: Colors.white.withOpacity(0.7),
                                ),
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: TextStyle(
                                  decoration: TextDecoration.underline,
                                  color: Colors.white.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 16),

                        // Your data stays private
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.2),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.green,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.green,
                                size: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Your data stays private',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withOpacity(0.6),
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
