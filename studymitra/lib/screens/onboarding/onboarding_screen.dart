import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math' as math;
import '../../models/user_profile.dart';
import 'personality_selection_screen.dart';

/// Animated Onboarding screen - Exam selection
/// 
/// Beautiful animations with staggered card entrance
class OnboardingScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String userEmail;

  const OnboardingScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.userEmail,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  String? _selectedExam;
  bool _isLoading = false;

  late AnimationController _fadeController;
  late AnimationController _cardController;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _cardController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _headerFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );

    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );

    // Start animations
    Future.delayed(const Duration(milliseconds: 200), () {
      _fadeController.forward();
      _cardController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_selectedExam == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an exam')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userProfile = UserProfile(
        userId: widget.userId,
        name: widget.userName,
        email: widget.userEmail,
        examType: _selectedExam!,
        subjects: ExamType.getDefaultSubjects(_selectedExam!),
        createdAt: DateTime.now(),
        lastActive: DateTime.now(),
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .set(userProfile.toJson());

      if (mounted) {
        // Navigate to personality selection
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PersonalitySelectionScreen(
              userId: widget.userId,
              userName: widget.userName,
              userEmail: widget.userEmail,
              selectedExam: _selectedExam!,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animated header
                  SlideTransition(
                    position: _headerSlide,
                    child: FadeTransition(
                      opacity: _headerFade,
                      child: Column(
                        children: [
                          // Graduation cap icon
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: const Color(0xFF667eea).withOpacity(0.2),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFF667eea).withOpacity(0.3),
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.school,
                              size: 40,
                              color: Color(0xFF667eea),
                            ),
                          ),
                          const SizedBox(height: 32),
                          const Text(
                            'What are you',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.2,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const Text(
                            'preparing for?',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.2,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Let StudyMitra customize your path.',
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.white.withOpacity(0.6),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Animated exam cards
                  _buildAnimatedCard(
                    index: 0,
                    icon: Icons.engineering,
                    iconColor: Colors.blue.shade600,
                    examType: ExamType.JEE,
                    title: 'JEE (Engineering)',
                    subtitle: 'Build your future in engineering.',
                  ),
                  _buildAnimatedCard(
                    index: 1,
                    icon: Icons.healing,
                    iconColor: Colors.green.shade600,
                    examType: ExamType.NEET,
                    title: 'NEET (Medical)',
                    subtitle: 'Your journey to becoming a doctor.',
                  ),
                  _buildAnimatedCard(
                    index: 2,
                    icon: Icons.account_balance,
                    iconColor: Colors.orange.shade700,
                    examType: ExamType.UPSC,
                    title: 'UPSC (Civil Services)',
                    subtitle: 'Serve the nation with purpose.',
                  ),
                  _buildAnimatedCard(
                    index: 3,
                    icon: Icons.trending_up,
                    iconColor: Colors.purple.shade600,
                    examType: ExamType.CAT,
                    title: 'CAT (MBA)',
                    subtitle: 'Shape your leadership path.',
                  ),
                  _buildAnimatedCard(
                    index: 4,
                    icon: Icons.computer,
                    iconColor: Colors.cyan.shade600,
                    examType: ExamType.BOARD,
                    title: 'GATE (Postgraduate & PSU)',
                    subtitle: 'Advance your technical mastery.',
                    showBadge: false,
                  ),

                  const SizedBox(height: 24),

                  // Continue button
                  AnimatedBuilder(
                    animation: _cardController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _cardController.value,
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _completeOnboarding,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00d4aa),
                              foregroundColor: const Color(0xFF1a1a2e),
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        Color(0xFF1a1a2e),
                                      ),
                                    ),
                                  )
                                : const Text(
                                    'Continue',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // "Not sure yet" link
                  AnimatedBuilder(
                    animation: _cardController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _cardController.value * 0.7,
                        child: TextButton(
                          onPressed: () {
                            // Skip for now
                          },
                          child: Text(
                            'Not sure yet',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedCard({
    required int index,
    required IconData icon,
    required Color iconColor,
    required String examType,
    required String title,
    required String subtitle,
    bool showBadge = false,
  }) {
    final bool isSelected = _selectedExam == examType;

    return AnimatedBuilder(
      animation: _cardController,
      builder: (context, child) {
        // Staggered entrance
        final startDelay = index * 0.1;
        final progress = math.max(
            0.0, math.min(1.0, (_cardController.value - startDelay) / 0.3));

        return Transform.translate(
          offset: Offset(0, (1 - progress) * 30),
          child: Opacity(
            opacity: progress,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    setState(() => _selectedExam = examType);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF00d4aa).withOpacity(0.15)
                          : Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF00d4aa).withOpacity(0.5)
                            : Colors.white.withOpacity(0.1),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Icon container
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: iconColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            icon,
                            color: iconColor,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Text content
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  if (showBadge) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.shade700,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'PRIDE',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Selection indicator
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF00d4aa)
                                  : Colors.white.withOpacity(0.3),
                              width: 2,
                            ),
                            color: isSelected
                                ? const Color(0xFF00d4aa)
                                : Colors.transparent,
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  size: 14,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
