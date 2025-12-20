import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Progress Analytics Screen - Dynamic data visualization
/// 
/// Features:
/// - Real-time mastery by subject from Firestore
/// - Study time distribution chart
/// - Weekly activity graph
/// - AI-generated insights
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final ApiService _apiService = ApiService();
  
  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userId = authService.currentUser?.uid ?? 'demo_user';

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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Weekly Study Time
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('study_time')
                            .doc(userId)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return _buildLoadingCard('Weekly Activity');
                          }
                          
                          final data = snapshot.data?.data() as Map<String, dynamic>?;
                          final weeklyTotals = List<double>.from(
                            data?['weekly_totals'] ?? [0, 0, 0, 0, 0, 0, 0]
                          );
                          
                          return _buildWeeklyChart(weeklyTotals);
                        },
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Subject Mastery
                      FutureBuilder<Map<String, dynamic>>(
                        future: _calculateSubjectMastery(userId),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return _buildLoadingCard('Subject Mastery');
                          }
                          return _buildMasteryCard(snapshot.data!);
                        },
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Time Distribution
                      FutureBuilder<Map<String, dynamic>>(
                        future: _getTimeDistribution(userId),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return _buildLoadingCard('Time Distribution');
                          }
                          return _buildDistributionCard(snapshot.data!);
                        },
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // AI Insights
                      FutureBuilder<Map<String, dynamic>>(
                        future: _apiService.getWeeklyReport(userId),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return _buildLoadingCard('AI Insights');
                          }
                          return _buildInsightsCard(snapshot.data!);
                        },
                      ),
                      
                      const SizedBox(height: 24),
                    ],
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
            child: Text(
              'Progress Analytics',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.share, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(List<double> weeklyData) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final totalHours = weeklyData.reduce((a, b) => a + b) / 60; // Convert to hours
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Weekly Activity',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${totalHours.toStringAsFixed(1)}h total',
                style: const TextStyle(
                  color: Color(0xFF4ecdc4),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          SizedBox(
            height: 180,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final hours = weeklyData[index] / 60;
                final maxHeight = 150.0;
                final maxValue = weeklyData.reduce((a, b) => a > b ? a : b);
                final barHeight = maxValue > 0 ? (weeklyData[index] / maxValue * maxHeight) : 0.0;
                
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (hours > 0)
                      Text(
                        '${hours.toStringAsFixed(1)}h',
                        style: const TextStyle(
                          color: Color(0xFF4ecdc4),
                          fontSize: 10,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Container(
                      width: 32,
                      height: barHeight.clamp(4.0, maxHeight),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            const Color(0xFF667eea),
                            const Color(0xFF4ecdc4),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      days[index],
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 11,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMasteryCard(Map<String, dynamic> mastery) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Subject Mastery',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          if (mastery.isEmpty)
            const Text(
              'No quiz data yet. Take quizzes to track mastery!',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            )
          else
            ...mastery.entries.map((entry) {
              final subject = entry.key;
              final percent = (entry.value as num).toDouble();
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          subject,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          '${percent.round()}%',
                          style: TextStyle(
                            color: percent >= 70
                                ? const Color(0xFF4ecdc4)
                                : percent >= 50
                                    ? const Color(0xFFffd93d)
                                    : const Color(0xFFff6b6b),
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: percent / 100,
                        backgroundColor: Colors.white.withOpacity(0.1),
                        valueColor: AlwaysStoppedAnimation(
                          percent >= 70
                              ? const Color(0xFF4ecdc4)
                              : percent >= 50
                                  ? const Color(0xFFffd93d)
                                  : const Color(0xFFff6b6b),
                        ),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  Widget _buildDistributionCard(Map<String, dynamic> distribution) {
    final lectures = (distribution['lectures'] ?? 0).toDouble();
    final practice = (distribution['practice'] ?? 0).toDouble();
    final revision = (distribution['revision'] ?? 0).toDouble();
    final total = lectures + practice + revision;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Time Distribution',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          if (total == 0)
            const Text(
              'Start studying to see your time distribution!',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _buildDistributionItem(
                        'Lectures',
                        lectures,
                        total,
                        const Color(0xFF667eea),
                      ),
                      const SizedBox(height: 12),
                      _buildDistributionItem(
                        'Practice',
                        practice,
                        total,
                        const Color(0xFF4ecdc4),
                      ),
                      const SizedBox(height: 12),
                      _buildDistributionItem(
                        'Revision',
                        revision,
                        total,
                        const Color(0xFFffd93d),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                SizedBox(
                  width: 100,
                  height: 100,
                  child: total > 0
                      ? CustomPaint(
                          painter: PieChartPainter(
                            lectures: lectures / total,
                            practice: practice / total,
                            revision: revision / total,
                          ),
                        )
                      : null,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildDistributionItem(String label, double value, double total, Color color) {
    final percent = total > 0 ? (value / total * 100) : 0.0;
    
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
        Text(
          '${percent.round()}%',
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildInsightsCard(Map<String, dynamic> report) {
    final insights = report['insights'] as List<dynamic>? ?? [];
    final suggestions = report['suggestions'] as List<dynamic>? ?? [];
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb, color: Color(0xFFffd93d), size: 20),
              const SizedBox(width: 8),
              const Text(
                'AI Insights',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (insights.isEmpty && suggestions.isEmpty)
            const Text(
              'Keep studying! Insights will appear as you make progress.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            )
          else ...[
            ...insights.map((insight) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 16)),
                  Expanded(
                    child: Text(
                      insight.toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                ],
              ),
            )),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Suggestions:',
                style: TextStyle(
                  color: Color(0xFFffd93d),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...suggestions.map((suggestion) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('→ ', style: TextStyle(color: Color(0xFFffd93d), fontSize: 14)),
                    Expanded(
                      child: Text(
                        suggestion.toString(),
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingCard(String title) {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Expanded(
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF4ecdc4)),
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _calculateSubjectMastery(String userId) async {
    try {
      final quizSnapshot = await FirebaseFirestore.instance
          .collection('quiz_history')
          .doc(userId)
          .get();

      if (!quizSnapshot.exists) return {};

      final data = quizSnapshot.data();
      final sessions = List<Map<String, dynamic>>.from(data?['all_sessions'] ?? []);

      if (sessions.isEmpty) return {};

      // Group by subject and calculate average
      final Map<String, List<double>> subjectScores = {};
      
      for (var session in sessions) {
        final subject = session['subject'] as String? ?? 'Unknown';
        final score = (session['score_percent'] as num?)?.toDouble() ?? 0.0;
        
        subjectScores.putIfAbsent(subject, () => []).add(score);
      }

      // Calculate averages
      final Map<String, dynamic> mastery = {};
      subjectScores.forEach((subject, scores) {
        final avg = scores.reduce((a, b) => a + b) / scores.length;
        mastery[subject] = avg;
      });

      return mastery;
    } catch (e) {
      return {};
    }
  }

  Future<Map<String, dynamic>> _getTimeDistribution(String userId) async {
    try {
      final sessionsSnapshot = await FirebaseFirestore.instance
          .collection('study_sessions')
          .doc(userId)
          .collection('sessions')
          .get();

      int lectures = 0;
      int practice = 0;
      int revision = 0;

      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final type = data['type'] as String? ?? 'practice';
        final minutes = data['duration_minutes'] as int? ?? 0;

        switch (type) {
          case 'lecture':
            lectures += minutes;
            break;
          case 'revision':
            revision += minutes;
            break;
          default:
            practice += minutes;
        }
      }

      return {
        'lectures': lectures,
        'practice': practice,
        'revision': revision,
      };
    } catch (e) {
      return {
        'lectures': 0,
        'practice': 0,
        'revision': 0,
      };
    }
  }
}

/// Custom painter for pie chart
class PieChartPainter extends CustomPainter {
  final double lectures;
  final double practice;
  final double revision;

  PieChartPainter({
    required this.lectures,
    required this.practice,
    required this.revision,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    double startAngle = -90 * (3.14159 / 180); // Start from top

    // Lectures
    if (lectures > 0) {
      final sweepAngle = lectures * 2 * 3.14159;
      final paint = Paint()
        ..color = const Color(0xFF667eea)
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );
      startAngle += sweepAngle;
    }

    // Practice
    if (practice > 0) {
      final sweepAngle = practice * 2 * 3.14159;
      final paint = Paint()
        ..color = const Color(0xFF4ecdc4)
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );
      startAngle += sweepAngle;
    }

    // Revision
    if (revision > 0) {
      final sweepAngle = revision * 2 * 3.14159;
      final paint = Paint()
        ..color = const Color(0xFFffd93d)
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
