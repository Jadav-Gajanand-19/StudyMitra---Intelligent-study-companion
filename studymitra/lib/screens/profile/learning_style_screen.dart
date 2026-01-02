import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Enhanced Learning Style Screen - AI-powered adaptive learning
class LearningStyleScreen extends StatefulWidget {
  const LearningStyleScreen({super.key});

  @override
  State<LearningStyleScreen> createState() => _LearningStyleScreenState();
}

class _LearningStyleScreenState extends State<LearningStyleScreen> {
  final ApiService _apiService = ApiService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  bool _isLoading = true;
  double _visualScore = 0.33;
  double _auditoryScore = 0.33;
  double _kinestheticScore = 0.34;
  String _dominantStyle = 'Visual';
  int _totalInteractions = 0;
  Map<String, double> _subjectScores = {};
  List<String> _tips = [];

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
      // Analyze chat history for learning style
      int visual = 0, auditory = 0, kinesthetic = 0;
      
      final convSnapshot = await _firestore
          .collection('conversations')
          .where('user_id', isEqualTo: userId)
          .limit(5)
          .get();
      
      for (var conv in convSnapshot.docs) {
        final msgSnapshot = await _firestore
            .collection('conversations')
            .doc(conv.id)
            .collection('messages')
            .limit(30)
            .get();
        
        for (var msg in msgSnapshot.docs) {
          final content = (msg.data()['content'] ?? '').toString().toLowerCase();
          _totalInteractions++;
          
          if (content.contains('diagram') || content.contains('visual') || 
              content.contains('show') || content.contains('picture')) {
            visual++;
          }
          if (content.contains('explain') || content.contains('tell') || 
              content.contains('describe') || content.contains('say')) {
            auditory++;
          }
          if (content.contains('example') || content.contains('practice') || 
              content.contains('try') || content.contains('solve')) {
            kinesthetic++;
          }
        }
      }
      
      // Calculate percentages
      int total = visual + auditory + kinesthetic;
      if (total > 0) {
        _visualScore = visual / total;
        _auditoryScore = auditory / total;
        _kinestheticScore = kinesthetic / total;
      }
      
      // Find dominant
      if (_visualScore >= _auditoryScore && _visualScore >= _kinestheticScore) {
        _dominantStyle = 'Visual';
      } else if (_auditoryScore >= _kinestheticScore) {
        _dominantStyle = 'Auditory';
      } else {
        _dominantStyle = 'Kinesthetic';
      }
      
      // Get quiz performance by subject  
      final quizDoc = await _firestore.collection('quiz_history').doc(userId).get();
      if (quizDoc.exists) {
        final data = quizDoc.data() ?? {};
        final sessions = (data['all_sessions'] as List?) ?? [];
        
        Map<String, List<double>> subjectTotals = {};
        for (var s in sessions) {
          final sub = (s as Map)['subject'] ?? 'General';
          final score = ((s)['score'] ?? 0).toDouble();
          subjectTotals.putIfAbsent(sub, () => []).add(score);
        }
        
        for (var entry in subjectTotals.entries) {
          _subjectScores[entry.key] = entry.value.reduce((a, b) => a + b) / entry.value.length;
        }
      }
      
      // Generate tips
      _tips = _dominantStyle == 'Visual' ? [
        '📊 Use diagrams, charts, and mind maps',
        '🎥 Watch video tutorials',
        '📝 Color-code your notes',
        '🖼️ Create flashcards with images',
      ] : _dominantStyle == 'Auditory' ? [
        '🎧 Listen to educational podcasts',
        '🗣️ Read notes aloud',
        '👥 Discuss topics with study partners',
        '🎵 Use mnemonics and songs',
      ] : [
        '✍️ Practice with hands-on problems',
        '🧪 Do experiments and simulations',
        '📝 Write summaries yourself',
        '🎯 Take frequent practice quizzes',
      ];
      
      // Store learning style for dashboard and cross-agent usage
      await _firestore.collection('agent_responses').doc(userId)
        .collection('learning_style').doc('latest').set({
          'dominant_style': _dominantStyle,
          'visual_score': _visualScore,
          'auditory_score': _auditoryScore,
          'kinesthetic_score': _kinestheticScore,
          'total_interactions': _totalInteractions,
          'subject_scores': _subjectScores,
          'tips': _tips,
          'timestamp': FieldValue.serverTimestamp(),
      });
      
    } catch (e) {
      debugPrint('Error: $e');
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
                              _buildDominantCard(),
                              const SizedBox(height: 20),
                              _buildBreakdown(),
                              const SizedBox(height: 20),
                              if (_subjectScores.isNotEmpty) ...[
                                _buildSubjectPerformance(),
                                const SizedBox(height: 20),
                              ],
                              _buildTips(),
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
                Text('Learning Style', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                Text('AI-analyzed from your interactions', style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 14)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF667eea).withAlpha(51),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.psychology, color: Color(0xFF667eea)),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDominantCard() {
    final colors = {'Visual': const Color(0xFF667eea), 'Auditory': const Color(0xFF4ecdc4), 'Kinesthetic': const Color(0xFFffd93d)};
    final emojis = {'Visual': '👁️', 'Auditory': '👂', 'Kinesthetic': '✋'};
    final color = colors[_dominantStyle]!;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color.withAlpha(77), color.withAlpha(26)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(128)),
      ),
      child: Row(
        children: [
          Text(emojis[_dominantStyle]!, style: const TextStyle(fontSize: 50)),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your Dominant Style', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 4),
                Text('$_dominantStyle Learner', style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Based on $_totalInteractions interactions', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdown() {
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
          const Text('Learning Profile Breakdown', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          _buildBar('Visual', _visualScore, const Color(0xFF667eea), Icons.visibility),
          const SizedBox(height: 16),
          _buildBar('Auditory', _auditoryScore, const Color(0xFF4ecdc4), Icons.hearing),
          const SizedBox(height: 16),
          _buildBar('Kinesthetic', _kinestheticScore, const Color(0xFFffd93d), Icons.touch_app),
        ],
      ),
    );
  }

  Widget _buildBar(String label, double value, Color color, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text('${(value * 100).toInt()}%', style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 10,
            backgroundColor: Colors.white.withAlpha(26),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
  
  Widget _buildSubjectPerformance() {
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
              Icon(Icons.bar_chart, color: Color(0xFF667eea)),
              SizedBox(width: 12),
              Text('Subject Performance', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          ..._subjectScores.entries.take(5).map((e) {
            final color = e.value >= 70 ? const Color(0xFF4ecdc4) : e.value >= 50 ? const Color(0xFFffd93d) : const Color(0xFFff6b6b);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(e.key, style: const TextStyle(color: Colors.white)),
                      Text('${e.value.toStringAsFixed(0)}%', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: e.value / 100,
                      minHeight: 6,
                      backgroundColor: Colors.white.withAlpha(26),
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTips() {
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
              Icon(Icons.lightbulb, color: Color(0xFFffd93d)),
              SizedBox(width: 12),
              Text('Personalized Study Tips', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          ..._tips.map((tip) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('✓ ', style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 18)),
                Expanded(child: Text(tip, style: const TextStyle(color: Colors.white70, fontSize: 15))),
              ],
            ),
          )),
        ],
      ),
    );
  }
}
