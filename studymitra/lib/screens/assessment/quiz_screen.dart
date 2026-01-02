import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import 'quiz_taking_screen.dart';

/// Quiz/Assessment Screen - Generate and take quizzes
/// 
/// Features:
/// - Quiz generator form with subject/topic selection
/// - Difficulty levels
/// - Dynamic quiz history from Firestore
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  String _selectedSubject = 'Mathematics';
  String _topic = '';
  int _numQuestions = 5;
  String _difficulty = 'medium';
  
  final List<String> _subjects = [
    'Mathematics', 'Physics', 'Chemistry', 'Biology', 'Computer Science'
  ];

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userId = authService.currentUser?.uid ?? 'demo_user';
    
    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1a1a2e),
        title: const Text('Quick Quiz', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Quiz generator card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Color(0xFFffd93d)),
                    SizedBox(width: 12),
                    Text(
                      'Generate New Quiz',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                
                // Subject dropdown
                _buildDropdownField(
                  label: 'Subject',
                  value: _selectedSubject,
                  items: _subjects,
                  onChanged: (v) => setState(() => _selectedSubject = v!),
                ),
                const SizedBox(height: 16),
                
                // Topic input
                TextField(
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Topic (optional)',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                    hintText: 'e.g., Calculus, Thermodynamics',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF667eea)),
                    ),
                  ),
                  onChanged: (v) => _topic = v,
                ),
                const SizedBox(height: 16),
                
                // Questions and difficulty row
                Row(
                  children: [
                    Expanded(
                      child: _buildDropdownField(
                        label: 'Questions',
                        value: _numQuestions.toString(),
                        items: ['3', '5', '10'],
                        onChanged: (v) => setState(() => _numQuestions = int.parse(v!)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDropdownField(
                        label: 'Difficulty',
                        value: _difficulty,
                        items: ['easy', 'medium', 'hard'],
                        onChanged: (v) => setState(() => _difficulty = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Generate button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start Quiz', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF667eea),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizTakingScreen(
                            subject: _selectedSubject,
                            topic: _topic.isNotEmpty ? _topic : 'General',
                            totalQuestions: _numQuestions,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Recent quizzes section
          const Text(
            'Recent Quizzes',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          
          // Dynamic quiz history from Firestore
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('quiz_history')
                .doc(userId)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || !snapshot.data!.exists) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Text(
                      'No quizzes taken yet. Start your first quiz above!',
                      style: TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              
              final data = snapshot.data!.data() as Map<String, dynamic>;
              final sessions = List<Map<String, dynamic>>.from(data['all_sessions'] ?? []);
              
              if (sessions.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Text(
                      'No quizzes taken yet. Start your first quiz above!',
                      style: TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              
              // Show last 5 sessions
              final recentSessions = sessions.reversed.take(5).toList();
              
              return Column(
                children: recentSessions.map((session) => _QuizHistoryCard(
                  subject: session['subject'] ?? 'General',
                  topic: session['topic'] ?? 'Quiz',
                  score: '${session['correct_answers'] ?? 0}/${session['total_questions'] ?? 0}',
                  percentage: session['score_percent'] ?? 0,
                  date: _formatDate(session['completed_at']),
                )).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
  
  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF667eea)),
        ),
      ),
      dropdownColor: const Color(0xFF1a1a2e),
      style: const TextStyle(color: Colors.white),
      items: items.map((item) => DropdownMenuItem(
        value: item,
        child: Text(item.toUpperCase()),
      )).toList(),
      onChanged: onChanged,
    );
  }
  
  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Just now';
    try {
      final date = (timestamp as Timestamp).toDate();
      final now = DateTime.now();
      final diff = now.difference(date);
      
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Recently';
    }
  }
}

class _QuizHistoryCard extends StatelessWidget {
  final String subject;
  final String topic;
  final String score;
  final int percentage;
  final String date;
  
  const _QuizHistoryCard({
    required this.subject,
    required this.topic,
    required this.score,
    required this.percentage,
    required this.date,
  });
  
  Color _getScoreColor() {
    if (percentage >= 80) return const Color(0xFF4ecdc4);
    if (percentage >= 60) return const Color(0xFFffd93d);
    return const Color(0xFFff6b6b);
  }
  
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _getScoreColor().withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _getScoreColor().withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$percentage%',
                style: TextStyle(
                  color: _getScoreColor(),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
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
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '$topic • $date',
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            score,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
