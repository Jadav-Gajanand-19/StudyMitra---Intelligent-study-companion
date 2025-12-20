import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';
import '../tutor/ai_tutor_screen.dart';
import '../revision/revision_manager_screen.dart';
import '../assessment/quiz_taking_screen.dart';
import '../motivation/motivation_screen.dart';
import '../progress/progress_analytics_screen.dart';
import '../settings/settings_screen.dart';
import '../exam/exam_predictor_screen.dart';
import '../wellness/wellness_dashboard_screen.dart';
import '../profile/learning_style_screen.dart';
import '../analysis/concept_gap_screen.dart';
import '../timer/study_timer_screen.dart';
import '../doubt/doubt_manager_screen.dart';
import '../reflection/study_reflection_screen.dart';
import '../planner/study_planner_screen.dart';
import '../../widgets/proactive_recommendations_widget.dart';
import '../../widgets/emotional_intelligence_widget.dart';

/// Dashboard Screen - Main hub matching reference design
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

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
          child: _currentIndex == 0
              ? const _HomeTab()
              : _getSelectedTab(),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1a1a2e),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(Icons.home, 'Home', 0),
                _buildNavItem(Icons.school, 'Learn', 1),
                _buildAIButton(),
                _buildNavItem(Icons.bar_chart, 'Stats', 3),
                _buildNavItem(Icons.person, 'Me', 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final bool isSelected = _currentIndex == index;
    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? const Color(0xFF667eea) : Colors.white54,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF667eea) : Colors.white54,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAIButton() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF667eea).withOpacity(0.5),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AITutorScreen()),
            );
          },
          customBorder: const CircleBorder(),
          child: const Icon(
            Icons.psychology,
            color: Colors.white,
            size: 28,
          ),
        ),
      ),
    );
  }

  Widget _getSelectedTab() {
    switch (_currentIndex) {
      case 1:
        return const _LearnTab();
      case 3:
        return const _StatsTab();
      case 4:
        return const SettingsScreen();
      default:
        return const _HomeTab();
    }
  }
}

/// Home Tab - Main dashboard content
class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userId = authService.currentUser?.uid ?? 'demo_user';
    final userName = authService.userName?.split(' ')[0] ?? 'Alex Learner';

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                // User avatar
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF667eea),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      userName.substring(0, 2).toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Greeting
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good Morning,',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        userName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // Notification bell
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.notifications, color: Colors.white),
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // AI Tutor Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AITutorScreen()),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // AI avatar
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFF667eea).withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.psychology,
                          color: Color(0xFF667eea),
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Text
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI TUTOR',
                              style: TextStyle(
                                color: const Color(0xFF667eea),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'What do you want to learn today?',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Message icon
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFF667eea),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.chat_bubble,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Stats cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const MotivationScreen(),
                        ),
                      );
                    },
                    child: StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('streaks')
                          .doc(userId)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return _buildStatCard(
                            '-',
                            'Day Streak',
                            Icons.local_fire_department,
                            const Color(0xFFe74c3c),
                          );
                        }
                        final streak = snapshot.data?.data() as Map<String, dynamic>?;
                        final currentStreak = streak?['current_streak'] ?? 0;
                        return _buildStatCard(
                          currentStreak.toString(),
                          'Day Streak',
                          Icons.local_fire_department,
                          const Color(0xFFe74c3c),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ProgressAnalyticsScreen(),
                        ),
                      );
                    },
                    child: FutureBuilder<Map<String, dynamic>>(
                      future: _calculateOverallMastery(userId),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return _buildStatCard(
                            '-',
                            'Overall Mastery',
                            Icons.pie_chart,
                            const Color(0xFF4ecdc4),
                          );
                        }
                        final mastery = snapshot.data!['average_mastery'] ?? 0;
                        return _buildStatCard(
                          '${mastery.round()}%',
                          'Overall Mastery',
                          Icons.pie_chart,
                          const Color(0xFF4ecdc4),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // AI Emotional Intelligence Widget
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: EmotionalIntelligenceWidget(userId: userId),
          ),

          const SizedBox(height: 24),

          // AI Proactive Recommendations
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ProactiveRecommendationsWidget(userId: userId),
          ),

          const SizedBox(height: 32),

          // Today's Plan section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Today\'s Plan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const RevisionManagerScreen(),
                      ),
                    );
                  },
                  child: Text(
                    'View All',
                    style: TextStyle(
                      color: const Color(0xFF667eea),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Today's plan cards - Dynamic from Firestore
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('study_plans')
                  .doc(userId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return _buildEmptyTodaysPlan(context);
                }

                final data = snapshot.data!.data() as Map<String, dynamic>?;
                final plan = data?['current_plan'] as List<dynamic>? ?? [];

                if (plan.isEmpty) {
                  return _buildEmptyTodaysPlan(context);
                }

                // Get today's day name
                final dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
                final todayName = dayNames[DateTime.now().weekday - 1];

                // Filter today's items
                final todayItems = plan.where((item) {
                  final itemDay = (item as Map<String, dynamic>)['day']?.toString().toLowerCase() ?? '';
                  return itemDay.toLowerCase().contains(todayName.toLowerCase());
                }).toList();

                // If no items for today, show first 2 items
                final displayItems = todayItems.isNotEmpty ? todayItems : plan.take(2).toList();

                return Column(
                  children: displayItems.map((item) {
                    final itemMap = item as Map<String, dynamic>;
                    final subject = itemMap['subject']?.toString().toUpperCase() ?? 'SUBJECT';
                    final topic = itemMap['topic']?.toString() ?? 'Topic';
                    final time = itemMap['time']?.toString() ?? '10:00 AM';
                    final color = _getSubjectColor(subject);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildPlanCard(
                        null,
                        subject,
                        topic,
                        time,
                        color,
                        false,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => QuizTakingScreen(
                                subject: itemMap['subject']?.toString() ?? 'General',
                                topic: topic,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),

          const SizedBox(height: 32),

          // Jump Back In section
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Jump Back In',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Jump back in card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildJumpBackInCard(),
          ),

          const SizedBox(height: 32),

          // Advanced AI Features
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Advanced AI Features',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: [
                _buildAdvancedFeatureCard(
                  title: 'Exam Predictor',
                  subtitle: 'AI predictions',
                  icon: Icons.psychology,
                  color: const Color(0xFF667eea),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ExamPredictorScreen(),
                      ),
                    );
                  },
                ),
                _buildAdvancedFeatureCard(
                  title: 'Wellness Check',
                  subtitle: 'Burnout monitor',
                  icon: Icons.favorite,
                  color: const Color(0xFF4ecdc4),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WellnessDashboardScreen(),
                      ),
                    );
                  },
                ),
                _buildAdvancedFeatureCard(
                  title: 'Learning Style',
                  subtitle: 'Personalize study',
                  icon: Icons.school,
                  color: const Color(0xFFffd93d),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LearningStyleScreen(),
                      ),
                    );
                  },
                ),
                _buildAdvancedFeatureCard(
                  title: 'Analyze Gaps',
                  subtitle: 'Knowledge map',
                  icon: Icons.account_tree,
                  color: const Color(0xFFff6b6b),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ConceptGapScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildEmptyTodaysPlan(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Icon(Icons.calendar_today, size: 40, color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text(
            'No plan for today',
            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 16),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RevisionManagerScreen()),
              );
            },
            child: const Text('Generate Study Plan →'),
          ),
        ],
      ),
    );
  }

  Color _getSubjectColor(String subject) {
    switch (subject.toLowerCase()) {
      case 'mathematics':
      case 'math':
        return const Color(0xFF667eea);
      case 'physics':
        return const Color(0xFF4ecdc4);
      case 'chemistry':
        return const Color(0xFFff6b6b);
      case 'biology':
        return const Color(0xFF6bcf63);
      default:
        return const Color(0xFFffd93d);
    }
  }

  Widget _buildStatCard(
      String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(
    String? progress,
    String subject,
    String title,
    String subtitle,
    Color color,
    bool hasProgress, {
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Left side - progress or icon
              if (hasProgress && progress != null)
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color,
                      width: 3,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      progress,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.functions, color: color, size: 26),
                ),
              const SizedBox(width: 16),

              // Text content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // Action button
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasProgress ? Icons.play_arrow : Icons.arrow_forward,
                  color: const Color(0xFF1a1a2e),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJumpBackInCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF4ecdc4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.adjust, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'IN PROGRESS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bookmark,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Organic Chemistry',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Chapter 4: Reaction Mechanisms',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1a1a2e),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.play_arrow, size: 20),
              label: const Text(
                'Resume',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Calculate overall mastery from quiz history
  Future<Map<String, dynamic>> _calculateOverallMastery(String userId) async {
    try {
      // Get quiz history
      final quizSnapshot = await FirebaseFirestore.instance
          .collection('quiz_history')
          .doc(userId)
          .get();

      if (!quizSnapshot.exists) {
        return {'average_mastery': 0};
      }

      final data = quizSnapshot.data();
      final sessions = data?['all_sessions'] as List<dynamic>? ?? [];

      if (sessions.isEmpty) {
        return {'average_mastery': 0};
      }

      // Calculate average score
      double totalScore = 0;
      for (var session in sessions) {
        totalScore += (session['score_percent'] ?? 0) as num;
      }

      final avgMastery = totalScore / sessions.length;

      return {
        'average_mastery': avgMastery,
        'total_quizzes': sessions.length,
      };
    } catch (e) {
      print('Error calculating mastery: $e');
      return {'average_mastery': 0};
    }
  }
  
  // Generate today's plan using Planner Agent
  Future<void> _generateTodaysPlan(String userId) async {
    try {
      final apiService = ApiService();
      
      // Get weak topics from quiz history
      final quizSnapshot = await FirebaseFirestore.instance
          .collection('quiz_history')
          .doc(userId)
          .get();
      
      final weakTopics = List<String>.from(
        quizSnapshot.data()?['weak_areas'] ?? []
      );
      
      // Call Planner Agent API
      final response = await apiService.createStudyPlan(
        subjects: ['Physics', 'Mathematics', 'Chemistry'],
        examDates: {},
        userId: userId,
      );
      
      if (response['success'] == true) {
        // Save to Firestore
        await FirebaseFirestore.instance
            .collection('study_plans')
            .doc(userId)
            .set({
          'todays_sessions': response['todays_sessions'] ?? [],
          'generated_at': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Error generating plan: $e');
    }
  }
  
  // Helper to get icon based on session type
  IconData _getIconForType(String type) {
    switch (type) {
      case 'lecture':
        return Icons.book;
      case 'practice':
        return Icons.fitness_center;
      case 'revision':
        return Icons.repeat;
      case 'quiz':
        return Icons.quiz;
      default:
        return Icons.school;
    }
  }
  
  // Helper to get color based on subject
  Color _getColorForSubject(String subject) {
    final colors = {
      'Physics': const Color(0xFF667eea),
      'Mathematics': const Color(0xFF4ecdc4),
      'Chemistry': const Color(0xFFff6b6b),
      'Biology': const Color(0xFF68d391),
    };
    return colors[subject] ?? const Color(0xFF667eea);
  }
  
  // Build advanced feature card
  Widget _buildAdvancedFeatureCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 10,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Learn Tab - Learning Hub with all study features
class _LearnTab extends StatelessWidget {
  const _LearnTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            const Text(
              'Learning Hub',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your personalized study resources',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 24),

            // Quick Actions
            const Text(
              'Quick Actions',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildQuickAction(
                    context,
                    icon: Icons.psychology,
                    label: 'Ask AI Tutor',
                    color: const Color(0xFF667eea),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AITutorScreen()),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickAction(
                    context,
                    icon: Icons.quiz,
                    label: 'Quick Quiz',
                    color: const Color(0xFF4ecdc4),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const QuizTakingScreen(
                          subject: 'General',
                          topic: 'Quick Test',
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickAction(
                    context,
                    icon: Icons.refresh,
                    label: 'Revise',
                    color: const Color(0xFFffd93d),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RevisionManagerScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Subject Categories
            const Text(
              'Study by Subject',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            _buildSubjectCard(context, 'Mathematics', Icons.calculate, const Color(0xFF667eea)),
            const SizedBox(height: 12),
            _buildSubjectCard(context, 'Physics', Icons.science, const Color(0xFF4ecdc4)),
            const SizedBox(height: 12),
            _buildSubjectCard(context, 'Chemistry', Icons.biotech, const Color(0xFFff6b6b)),
            const SizedBox(height: 12),
            _buildSubjectCard(context, 'Biology', Icons.eco, const Color(0xFF6bcf63)),
            const SizedBox(height: 32),

            // AI Features Section
            const Text(
              'AI-Powered Learning',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            _buildAIFeatureCard(
              context,
              title: 'Exam Predictor',
              subtitle: 'AI predicts important questions from past papers',
              icon: Icons.trending_up,
              color: const Color(0xFF667eea),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ExamPredictorScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildAIFeatureCard(
              context,
              title: 'Concept Gap Analyzer',
              subtitle: 'Identify and fill knowledge gaps',
              icon: Icons.account_tree,
              color: const Color(0xFFff6b6b),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ConceptGapScreen()),
              ),
            ),
            const SizedBox(height: 32),

            // Study Tools Section
            const Text(
              'Study Tools',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            _buildAIFeatureCard(
              context,
              title: 'Study Timer',
              subtitle: 'Pomodoro focus mode with session tracking',
              icon: Icons.timer,
              color: const Color(0xFF4ecdc4),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StudyTimerScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildAIFeatureCard(
              context,
              title: 'Doubt Manager',
              subtitle: 'Track and consolidate your questions',
              icon: Icons.help_outline,
              color: const Color(0xFFffd93d),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DoubtManagerScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildAIFeatureCard(
              context,
              title: 'Study Planner',
              subtitle: 'AI-generated personalized study schedule',
              icon: Icons.calendar_today,
              color: const Color(0xFF764ba2),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StudyPlannerScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildAIFeatureCard(
              context,
              title: 'Reflect & Review',
              subtitle: 'Post-session reflection for better retention',
              icon: Icons.sentiment_satisfied_alt,
              color: const Color(0xFF6bcf63),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StudyReflectionScreen()),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectCard(BuildContext context, String subject, IconData icon, Color color) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => QuizTakingScreen(subject: subject, topic: 'General'),
          ),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap to take a quiz',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.white.withOpacity(0.5), size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAIFeatureCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.2), color.withOpacity(0.1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.white.withOpacity(0.5), size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stats Tab - Progress Analytics and Insights
class _StatsTab extends StatelessWidget {
  const _StatsTab();

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userId = authService.currentUser?.uid ?? 'demo_user';

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Your Stats',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProgressAnalyticsScreen()),
                  ),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('View Full Report'),
                  style: TextButton.styleFrom(foregroundColor: const Color(0xFF667eea)),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Quick Stats Grid
            Row(
              children: [
                Expanded(
                  child: StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('streaks')
                        .doc(userId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final streak = snapshot.data?.data() as Map<String, dynamic>?;
                      return _buildStatCard(
                        value: '${streak?['current_streak'] ?? 0}',
                        label: 'Day Streak',
                        icon: Icons.local_fire_department,
                        color: const Color(0xFFe74c3c),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('quiz_history')
                        .doc(userId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final data = snapshot.data?.data() as Map<String, dynamic>?;
                      final sessions = (data?['all_sessions'] as List?) ?? [];
                      return _buildStatCard(
                        value: '${sessions.length}',
                        label: 'Quizzes Taken',
                        icon: Icons.quiz,
                        color: const Color(0xFF4ecdc4),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('study_sessions')
                        .doc(userId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final data = snapshot.data?.data() as Map<String, dynamic>?;
                      final totalMinutes = data?['total_minutes'] ?? 0;
                      final hours = (totalMinutes / 60).toStringAsFixed(1);
                      return _buildStatCard(
                        value: '${hours}h',
                        label: 'Study Time',
                        icon: Icons.timer,
                        color: const Color(0xFF667eea),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    value: '📈',
                    label: 'Improving',
                    icon: Icons.trending_up,
                    color: const Color(0xFF6bcf63),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Insights Section
            const Text(
              'AI Insights',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            _buildInsightCard(
              context,
              title: 'Wellness Check',
              subtitle: 'Monitor burnout risk & study balance',
              icon: Icons.favorite,
              color: const Color(0xFF4ecdc4),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WellnessDashboardScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildInsightCard(
              context,
              title: 'Learning Style',
              subtitle: 'Discover how you learn best',
              icon: Icons.school,
              color: const Color(0xFFffd93d),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LearningStyleScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildInsightCard(
              context,
              title: 'Motivation Boost',
              subtitle: 'Track your achievements & streaks',
              icon: Icons.emoji_events,
              color: const Color(0xFFe74c3c),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MotivationScreen()),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.white.withOpacity(0.5), size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
