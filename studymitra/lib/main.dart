import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/dashboard_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/splash/animated_splash_screen.dart';

void main() async {
  // Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase with platform-specific options
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Run app
  runApp(const StudyMitraApp());
}

class StudyMitraApp extends StatefulWidget {
  const StudyMitraApp({super.key});

  @override
  State<StudyMitraApp> createState() => _StudyMitraAppState();
}

class _StudyMitraAppState extends State<StudyMitraApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Authentication state management
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: MaterialApp(
        title: 'StudyMitra',
        debugShowCheckedModeBanner: false,
        
        // Material Design 3 Theme
        theme: ThemeData(
          useMaterial3: true,
          
          // Color scheme - Purple gradient inspired
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF667eea),
            brightness: Brightness.light,
          ),
          
          // Typography with Google Fonts
          textTheme: GoogleFonts.poppinsTextTheme(),
          
          // App bar theme
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            elevation: 0,
          ),
          
          // Card theme
          cardTheme: CardThemeData(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          
          // Button themes
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          
          // Input decoration theme
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        
        // Show splash screen first, then main app
        home: _showSplash
            ? AnimatedSplashScreen(
                onAnimationComplete: () {
                  setState(() {
                    _showSplash = false;
                  });
                },
              )
            : Consumer<AuthService>(
                builder: (context, authService, _) {
                  // Show dashboard if authenticated, otherwise login
                  if (authService.isAuthenticated) {
                    // Check if user has completed onboarding
                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance
                          .collection('users')
                          .doc(authService.userId)
                          .get(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Scaffold(
                            body: Center(child: CircularProgressIndicator()),
                          );
                        }

                        // If user profile doesn't exist, show onboarding
                        if (!snapshot.hasData || !snapshot.data!.exists) {
                          return OnboardingScreen(
                            userId: authService.userId ?? '',
                            userName: authService.userName ?? 'Student',
                            userEmail: authService.userEmail ?? '',
                          );
                        }

                        // User profile exists, go to dashboard
                        return const DashboardScreen();
                      },
                    );
                  } else {
                    return const LoginScreen();
                  }
                },
              ),
      ),
    );
  }
}
