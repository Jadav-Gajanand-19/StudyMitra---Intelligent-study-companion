import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Enhanced Wellness Dashboard - AI-powered burnout prevention
class WellnessDashboardScreen extends StatefulWidget {
  const WellnessDashboardScreen({super.key});

  @override
  State<WellnessDashboardScreen> createState() => _WellnessDashboardScreenState();
}

class _WellnessDashboardScreenState extends State<WellnessDashboardScreen> {
  final ApiService _apiService = ApiService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  bool _isLoading = true;
  double _avgStudyHours = 0;
  int _totalQuizzes = 0;
  double _avgScore = 0;
  String _burnoutLevel = 'Low';
  double _burnoutScore = 0.25;
  List<String> _suggestions = [];
  List<Map<String, dynamic>> _achievements = [];
  List<double> _weeklyHours = [0, 0, 0, 0, 0, 0, 0];

  @override
  void initState() {
    super.initState();
    _loadData();
  }


  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.currentUser?.uid ?? 'demo_user';
    
    try {
      // 1. Check Burnout Risk (Wellness/Motivation Agent)
      final burnoutData = await _apiService.checkBurnoutRisk(userId: userId);
      
      // 2. Get Progress Stats (Progress Agent)
      final progressData = await _apiService.getProgress(userId: userId);
      
      // 3. Direct Firestore fallback for reliable quiz stats
      int firestoreQuizCount = 0;
      double firestoreAvgScore = 0;
      try {
        debugPrint('[Wellness] Fetching quiz_history for userId: $userId');
        final quizDoc = await _firestore.collection('quiz_history').doc(userId).get();
        debugPrint('[Wellness] Quiz doc exists: ${quizDoc.exists}');
        
        if (quizDoc.exists) {
          final data = quizDoc.data()!;
          debugPrint('[Wellness] Quiz data keys: ${data.keys.toList()}');
          final sessions = data['all_sessions'] as List? ?? [];
          firestoreQuizCount = sessions.length;
          debugPrint('[Wellness] Found ${sessions.length} quiz sessions');
          
          if (sessions.isNotEmpty) {
            double totalScore = 0;
            for (var session in sessions) {
              final score = (session['score_percent'] ?? session['score'] ?? 0).toDouble();
              debugPrint('[Wellness] Session score: $score');
              totalScore += score;
            }
            firestoreAvgScore = totalScore / sessions.length;
            debugPrint('[Wellness] Average score: $firestoreAvgScore');
          }
        } else {
          debugPrint('[Wellness] No quiz_history document found for user');
        }
      } catch (e) {
        debugPrint('[Wellness] Firestore quiz fetch error: $e');
      }
      
      if (mounted) {
        setState(() {
          // Update Burnout UI
          if (burnoutData['success'] == true) {
            _burnoutLevel = burnoutData['risk_level'] ?? 'Low';
            _burnoutScore = (burnoutData['risk_score'] ?? 0.2).toDouble();
            _suggestions = List<String>.from(burnoutData['recommendations'] ?? []);
          }
          
          // Update Stats UI - prefer Firestore data for quizzes
          final apiQuizzes = progressData['stats']?['total_quizzes'] ?? 0;
          final apiScore = (progressData['stats']?['average_score'] ?? 0).toDouble();
          
          _totalQuizzes = firestoreQuizCount > 0 ? firestoreQuizCount : apiQuizzes;
          _avgScore = firestoreAvgScore > 0 ? firestoreAvgScore : apiScore;
          _avgStudyHours = (progressData['stats']?['daily_average_hours'] ?? 0).toDouble();
          
          // Weekly Activity
          if (progressData['success'] == true) {
            final weekly = List<dynamic>.from(progressData['weekly_activity'] ?? []);
            _weeklyHours = weekly.map((e) => (e as num).toDouble()).toList();
            while (_weeklyHours.length < 7) _weeklyHours.add(0);
          }
          
          // Update Achievements based on real data
          _achievements = [];
          if (_totalQuizzes >= 1) _achievements.add({'title': 'First Quiz Completed'});
          if (_totalQuizzes >= 10) _achievements.add({'title': 'Quiz Master: 10+ Quizzes'});
          if (_avgScore >= 80) _achievements.add({'title': 'High Performer: 80%+ Average'});
          if (_avgStudyHours >= 2) _achievements.add({'title': 'Consistent Learner: 2h/day'});
          if (_burnoutLevel == 'Low') _achievements.add({'title': 'Wellness Balanced'});
        });
      }
      
    } catch (e) {
      debugPrint('Error loading wellness data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Failed to load wellness data: $e')),
        );
      }
    }
    
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFF667eea)))
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              _buildStats(),
                              const SizedBox(height: 20),
                              _buildWeeklyActivity(),
                              const SizedBox(height: 20),
                              _buildBurnoutMeter(),
                              const SizedBox(height: 20),
                              _buildAchievements(),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Wellness Dashboard',
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                Text('AI-powered mental health insights',
                  style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 14)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF4ecdc4).withAlpha(51),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.favorite, color: Color(0xFF4ecdc4)),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStats() {
    return Row(
      children: [
        _buildStatCard('${_avgStudyHours.toStringAsFixed(1)}h', 'Avg Daily', Icons.access_time, const Color(0xFF667eea)),
        const SizedBox(width: 12),
        _buildStatCard('$_totalQuizzes', 'Quizzes', Icons.quiz, const Color(0xFF4ecdc4)),
        const SizedBox(width: 12),
        _buildStatCard('${_avgScore.toStringAsFixed(0)}%', 'Avg Score', Icons.trending_up, const Color(0xFFffd93d)),
      ],
    );
  }
  
  Widget _buildStatCard(String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withAlpha(38),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withAlpha(77)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label, style: TextStyle(color: Colors.white.withAlpha(179), fontSize: 11)),
          ],
        ),
      ),
    );
  }
  
  Widget _buildWeeklyActivity() {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final today = DateTime.now().weekday - 1;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calendar_view_week, color: Color(0xFF667eea)),
              SizedBox(width: 12),
              Text('Weekly Activity', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (i) {
              final isToday = i == today;
              return Column(
                children: [
                  Text(days[i], style: TextStyle(
                    color: isToday ? const Color(0xFF4ecdc4) : Colors.white70,
                    fontSize: 12,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                  )),
                  const SizedBox(height: 8),
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: _weeklyHours[i] > 0 ? const Color(0xFF4ecdc4).withAlpha(102) : Colors.white.withAlpha(26),
                      borderRadius: BorderRadius.circular(8),
                      border: isToday ? Border.all(color: const Color(0xFF4ecdc4), width: 2) : null,
                    ),
                    child: Center(
                      child: Text(
                        _weeklyHours[i] > 0 ? '${_weeklyHours[i].toStringAsFixed(1)}' : '-',
                        style: TextStyle(color: _weeklyHours[i] > 0 ? Colors.white : Colors.white54, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBurnoutMeter() {
    final color = _burnoutLevel == 'High' 
        ? const Color(0xFFff6b6b) 
        : _burnoutLevel == 'Medium' 
            ? const Color(0xFFffd93d) 
            : const Color(0xFF4ecdc4);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(77)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department, color: color, size: 30),
              const SizedBox(width: 12),
              const Expanded(child: Text('Burnout Risk Analysis',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: color.withAlpha(51), borderRadius: BorderRadius.circular(12)),
                child: Text(_burnoutLevel, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _burnoutScore,
              minHeight: 12,
              backgroundColor: Colors.white.withAlpha(26),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 16),
          const Text('💡 AI Recommendations:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ..._suggestions.map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(color: Colors.white70)),
                Expanded(child: Text(s, style: const TextStyle(color: Colors.white70, fontSize: 14))),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildAchievements() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.emoji_events, color: Color(0xFFffd93d), size: 30),
              SizedBox(width: 12),
              Expanded(child: Text('Your Achievements',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
            ],
          ),
          const SizedBox(height: 16),
          if (_achievements.isEmpty)
            const Text('Complete activities to unlock achievements!', style: TextStyle(color: Colors.white70))
          else
            ..._achievements.map((a) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFffd93d).withAlpha(26),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(a['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                ],
              ),
            )),
        ],
      ),
    );
  }
}
