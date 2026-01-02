import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/api_service.dart';
import '../screens/planner/study_planner_screen.dart';
import '../screens/tutor/ai_tutor_screen.dart';
import '../screens/revision/revision_manager_screen.dart';

/// Proactive Recommendations Widget - AI-powered suggestions
/// 
/// Features:
/// - Analyzes user behavior patterns
/// - Suggests next study action
/// - Identifies weak areas needing attention
/// - Adapts to emotional state
class ProactiveRecommendationsWidget extends StatefulWidget {
  final String userId;

  const ProactiveRecommendationsWidget({
    super.key,
    required this.userId,
  });

  @override
  State<ProactiveRecommendationsWidget> createState() => _ProactiveRecommendationsWidgetState();
}

class _ProactiveRecommendationsWidgetState extends State<ProactiveRecommendationsWidget> {
  final ApiService _apiService = ApiService();
  List<Recommendation> _recommendations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    setState(() => _isLoading = true);

    try {
      final recommendations = <Recommendation>[];

      // Check burnout risk
      final burnout = await _apiService.checkBurnoutRisk(userId: widget.userId);
      if (burnout['success'] == true) {
        final riskLevel = burnout['risk_level'] ?? 'low';
        if (riskLevel == 'high') {
          recommendations.add(Recommendation(
            type: RecommendationType.wellness,
            title: 'Take a Break',
            description: 'You\'ve been studying hard! A 15-minute break will help you recharge.',
            actionLabel: 'Start Break',
            priority: 1,
            icon: Icons.spa,
            color: const Color(0xFF4ecdc4),
          ));
        }
      }

      // Check for weak topics from quiz history
      final quizDoc = await FirebaseFirestore.instance
          .collection('quiz_history')
          .doc(widget.userId)
          .get();

      if (quizDoc.exists) {
        final data = quizDoc.data();
        final weakTopics = (data?['weak_topics'] as List?)?.cast<String>() ?? [];
        
        if (weakTopics.isNotEmpty) {
          // Shuffle to show different topic each refresh
          final shuffledTopics = List<String>.from(weakTopics)..shuffle();
          final selectedTopic = shuffledTopics.first;
          
          recommendations.add(Recommendation(
            type: RecommendationType.revision,
            title: 'Strengthen Weak Areas',
            description: 'Focus on $selectedTopic - it needs more practice.',
            actionLabel: 'Start Revision',
            priority: 2,
            icon: Icons.psychology,
            color: const Color(0xFFffd93d),
            metadata: {'topic': selectedTopic},
          ));
        }
      }

      // Check study streak
      final streakDoc = await FirebaseFirestore.instance
          .collection('streaks')
          .doc(widget.userId)
          .get();

      if (streakDoc.exists) {
        final streakData = streakDoc.data();
        final currentStreak = streakData?['current_streak'] ?? 0;
        final lastStudy = (streakData?['last_study'] as Timestamp?)?.toDate();

        if (lastStudy != null) {
          final hoursSince = DateTime.now().difference(lastStudy).inHours;
          
          if (hoursSince > 20 && currentStreak > 0) {
            recommendations.insert(0, Recommendation(
              type: RecommendationType.streak,
              title: 'Keep Your Streak! 🔥',
              description: '$currentStreak day streak at risk! Study now to maintain it.',
              actionLabel: 'Study Now',
              priority: 0,
              icon: Icons.local_fire_department,
              color: const Color(0xFFe74c3c),
            ));
          }
        }
      }

      // Check study plan
      final planDoc = await FirebaseFirestore.instance
          .collection('study_plans')
          .doc(widget.userId)
          .get();

      if (!planDoc.exists || planDoc.data()?['current_plan'] == null) {
        recommendations.add(Recommendation(
          type: RecommendationType.plan,
          title: 'Create a Study Plan',
          description: 'Let AI generate a personalized study schedule for you.',
          actionLabel: 'Generate Plan',
          priority: 3,
          icon: Icons.calendar_today,
          color: const Color(0xFF667eea),
        ));
      }

      // Check unresolved doubts
      final doubtsDoc = await FirebaseFirestore.instance
          .collection('doubts')
          .doc(widget.userId)
          .get();

      if (doubtsDoc.exists) {
        final doubts = (doubtsDoc.data()?['doubts'] as List?)
            ?.where((d) => d['resolved'] != true)
            .toList() ?? [];
        
        if (doubts.length >= 3) {
          recommendations.add(Recommendation(
            type: RecommendationType.doubts,
            title: 'Clear Your Doubts',
            description: '${doubts.length} unanswered questions waiting. Get AI help now.',
            actionLabel: 'Review Doubts',
            priority: 2,
            icon: Icons.help_outline,
            color: const Color(0xFF764ba2),
          ));
        }
      }

      // Sort by priority, then shuffle items with same priority for variety
      recommendations.sort((a, b) => a.priority.compareTo(b.priority));

      // Default recommendations pool if none found
      if (recommendations.isEmpty) {
        final defaultRecs = [
          Recommendation(
            type: RecommendationType.study,
            title: 'Ready to Learn?',
            description: 'Start a focused study session with the Pomodoro timer.',
            actionLabel: 'Start Timer',
            priority: 5,
            icon: Icons.timer,
            color: const Color(0xFF4ecdc4),
          ),
          Recommendation(
            type: RecommendationType.study,
            title: 'Explore New Topics',
            description: 'Expand your knowledge by exploring a new subject.',
            actionLabel: 'Explore',
            priority: 5,
            icon: Icons.explore,
            color: const Color(0xFF667eea),
          ),
          Recommendation(
            type: RecommendationType.study,
            title: 'Take a Quick Quiz',
            description: 'Test your understanding with an AI-generated quiz.',
            actionLabel: 'Start Quiz',
            priority: 5,
            icon: Icons.quiz,
            color: const Color(0xFFffd93d),
          ),
          Recommendation(
            type: RecommendationType.study,
            title: 'Ask AI Tutor',
            description: 'Get instant help from your personal AI tutor.',
            actionLabel: 'Ask Now',
            priority: 5,
            icon: Icons.school,
            color: const Color(0xFF764ba2),
          ),
        ];
        defaultRecs.shuffle();
        recommendations.addAll(defaultRecs.take(2));
      }

      // Shuffle recommendations with same priority for variety on refresh
      if (recommendations.length > 3) {
        recommendations.shuffle();
      }

      if (mounted) {
        setState(() {
          _recommendations = recommendations.take(3).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _recommendations = [
            Recommendation(
              type: RecommendationType.study,
              title: 'Start Learning',
              description: 'Begin your study session now.',
              actionLabel: 'Start',
              priority: 5,
              icon: Icons.school,
              color: const Color(0xFF667eea),
            ),
          ];
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(Color(0xFF667eea)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome, color: Color(0xFFffd93d), size: 20),
            const SizedBox(width: 8),
            const Text(
              'AI Recommendations',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: _loadRecommendations,
              icon: Icon(Icons.refresh, color: Colors.white.withOpacity(0.5), size: 20),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._recommendations.map((rec) => _buildRecommendationCard(rec)),
      ],
    );
  }

  Widget _buildRecommendationCard(Recommendation rec) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [rec.color.withOpacity(0.2), rec.color.withOpacity(0.1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: rec.color.withOpacity(0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _handleRecommendationTap(rec),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: rec.color.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(rec.icon, color: rec.color, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rec.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rec.description,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: rec.color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    rec.actionLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleRecommendationTap(Recommendation rec) {
    debugPrint('Recommendation tapped: ${rec.type}');
    
    switch (rec.type) {
      case RecommendationType.plan:
        // Navigate to Study Planner
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StudyPlannerScreen()),
        );
        break;
        
      case RecommendationType.doubts:
        // Navigate to AI Tutor with context
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AITutorScreen()),
        );
        break;
        
      case RecommendationType.revision:
        // Navigate to Revision Manager if available, else Planner
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const RevisionManagerScreen()),
        );
        break;
        
      case RecommendationType.wellness:
      case RecommendationType.streak:
      case RecommendationType.study:
      default:
        // Default to Planner or Home
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StudyPlannerScreen()),
        );
        break;
    }
  }
}

enum RecommendationType {
  wellness,
  revision,
  streak,
  plan,
  doubts,
  study,
}

class Recommendation {
  final RecommendationType type;
  final String title;
  final String description;
  final String actionLabel;
  final int priority;
  final IconData icon;
  final Color color;
  final Map<String, dynamic>? metadata;

  Recommendation({
    required this.type,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.priority,
    required this.icon,
    required this.color,
    this.metadata,
  });
}
