import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Enhanced Concept Gap Analyzer - AI-powered knowledge gap detection
class ConceptGapScreen extends StatefulWidget {
  const ConceptGapScreen({super.key});

  @override
  State<ConceptGapScreen> createState() => _ConceptGapScreenState();
}

class _ConceptGapScreenState extends State<ConceptGapScreen> {
  final ApiService _apiService = ApiService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String _selectedSubject = 'All Subjects';
  bool _isAnalyzing = false;
  bool _hasAnalyzed = false;
  
  int _totalQuestions = 0;
  int _confusionCount = 0;
  int _wrongAnswerCount = 0;
  int _totalQuizQuestions = 0;  // Total questions attempted across all quizzes
  int _correctQuizAnswers = 0;   // Total correct answers
  Map<String, double> _weakAreas = {};
  Map<String, int> _wrongAnswersByTopic = {};  // Topic -> wrong answer count
  List<Map<String, String>> _confusionMessages = [];
  List<Map<String, dynamic>> _wrongAnswerDetails = [];  // Actual wrong answers from Firestore
  List<Map<String, String>> _gaps = [];
  List<String> _learningPath = [];
  
  final List<String> _subjects = ['All Subjects', 'Physics', 'Chemistry', 'Mathematics', 'Biology', 'Computer Science'];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }
  
  Future<void> _loadInitialData() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.currentUser?.uid ?? 'demo_user';
    
    try {
      // Get weak areas from quiz history
      final quizDoc = await _firestore.collection('quiz_history').doc(userId).get();
      if (quizDoc.exists) {
        final data = quizDoc.data() ?? {};
        final sessions = (data['all_sessions'] as List?) ?? [];
        
        Map<String, List<double>> subjectScores = {};
        for (var s in sessions) {
          final sub = (s as Map)['subject'] ?? 'General';
          final score = ((s)['score'] ?? 0).toDouble();
          subjectScores.putIfAbsent(sub, () => []).add(score);
        }
        
        for (var entry in subjectScores.entries) {
          final avg = entry.value.reduce((a, b) => a + b) / entry.value.length;
          if (avg < 70) _weakAreas[entry.key] = avg;
        }
        
        // Load wrong answers for concept gap analysis
        final wrongAnswers = (data['wrong_answers'] as List?) ?? [];
        _wrongAnswerCount = wrongAnswers.length;
        
        for (var wa in wrongAnswers) {
          if (wa is Map) {
            final topic = wa['topic']?.toString() ?? 'General';
            _wrongAnswersByTopic[topic] = (_wrongAnswersByTopic[topic] ?? 0) + 1;
            
            // Store recent wrong answers for display
            if (_wrongAnswerDetails.length < 10) {
              _wrongAnswerDetails.add({
                'question': wa['question']?.toString() ?? '',
                'topic': topic,
                'subject': wa['subject']?.toString() ?? '',
                'user_answer': wa['user_answer']?.toString() ?? '',
                'correct_answer': wa['correct_answer']?.toString() ?? '',
                'date': wa['date']?.toString() ?? '',
              });
            }
          }
        }
      }
      
      // Read from all_attempts for total quiz performance
      final attemptsSnapshot = await _firestore
          .collection('quiz_history')
          .doc(userId)
          .collection('all_attempts')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .get();
      
      for (var doc in attemptsSnapshot.docs) {
        final attemptData = doc.data();
        final questions = (attemptData['questions'] as List?) ?? [];
        _totalQuizQuestions += questions.length;
        _correctQuizAnswers += (attemptData['correct_count'] as int?) ?? 0;
        
        // Add more detailed wrong answers from attempts
        for (var q in questions) {
          if (q is Map && q['is_correct'] == false) {
            final topic = q['topic']?.toString() ?? 'General';
            if (!_wrongAnswersByTopic.containsKey(topic)) {
              _wrongAnswersByTopic[topic] = 0;
            }
          }
        }
      }
      
      // Analyze chat for confusion patterns
      final confusionKeywords = ['don\'t understand', 'confused', 'what is', 'why does', 'help me', 'struggling'];
      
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
            .limit(50)
            .get();
        
        for (var msg in msgSnapshot.docs) {
          final content = (msg.data()['content'] ?? '').toString().toLowerCase();
          final isUser = msg.data()['is_user'] ?? true;
          
          if (isUser) {
            _totalQuestions++;
            for (var kw in confusionKeywords) {
              if (content.contains(kw)) {
                _confusionCount++;
                if (_confusionMessages.length < 5) {
                  _confusionMessages.add({
                    'text': content.length > 60 ? '${content.substring(0, 60)}...' : content,
                    'keyword': kw,
                  });
                }
                break;
              }
            }
          }
        }
      }
      
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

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
                      _buildStats(),
                      const SizedBox(height: 16),
                      _buildSubjectSelector(),
                      const SizedBox(height: 16),
                      _buildAnalyzeButton(userId),
                      const SizedBox(height: 24),
                      if (_weakAreas.isNotEmpty) ...[
                        _buildWeakAreas(),
                        const SizedBox(height: 20),
                      ],
                      if (_confusionMessages.isNotEmpty) ...[
                        _buildConfusionPatterns(),
                        const SizedBox(height: 20),
                      ],
                      if (_hasAnalyzed) ...[
                        _buildDetectedGaps(),
                        const SizedBox(height: 20),
                        _buildLearningPath(),
                      ],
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Concept Gap Analyzer', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                Text('AI-detected knowledge gaps', style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 14)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFffd93d).withAlpha(51),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.account_tree, color: Color(0xFFffd93d)),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStats() {
    return Row(
      children: [
        _buildMiniStat('$_totalQuizQuestions', 'Total Qs', Icons.quiz, const Color(0xFF667eea)),
        const SizedBox(width: 12),
        _buildMiniStat('$_correctQuizAnswers', 'Correct', Icons.check_circle, const Color(0xFF4ecdc4)),
        const SizedBox(width: 12),
        _buildMiniStat('$_wrongAnswerCount', 'Incorrect', Icons.cancel, const Color(0xFFff6b6b)),
      ],
    );
  }
  
  Widget _buildMiniStat(String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withAlpha(38),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(77)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label, style: TextStyle(color: Colors.white.withAlpha(153), fontSize: 9)),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectSelector() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Focus Subject', style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(13),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(26)),
            ),
            child: DropdownButton<String>(
              value: _selectedSubject,
              isExpanded: true,
              dropdownColor: const Color(0xFF16213e),
              style: const TextStyle(color: Colors.white),
              underline: const SizedBox(),
              items: _subjects.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _selectedSubject = v!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzeButton(String userId) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isAnalyzing ? null : () => _analyze(userId),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF667eea),
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: _isAnalyzing
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.analytics, size: 20),
                  SizedBox(width: 8),
                  Text('Analyze Concept Gaps', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
      ),
    );
  }
  
  Widget _buildWeakAreas() {
    final sorted = _weakAreas.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFffd93d).withAlpha(77)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.trending_down, color: Color(0xFFffd93d)),
              SizedBox(width: 12),
              Text('Weak Areas from Quizzes', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          ...sorted.take(5).map((e) {
            final color = e.value >= 50 ? const Color(0xFFffd93d) : const Color(0xFFff6b6b);
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withAlpha(26), borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  Icon(e.value < 50 ? Icons.error : Icons.warning, color: color, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.key, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        Text(e.value < 50 ? 'Needs significant improvement' : 'Needs practice', 
                          style: TextStyle(color: Colors.white.withAlpha(153), fontSize: 12)),
                      ],
                    ),
                  ),
                  Text('${e.value.toStringAsFixed(0)}%', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
  
  Widget _buildConfusionPatterns() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFff6b6b).withAlpha(77)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology, color: Color(0xFFff6b6b)),
              SizedBox(width: 12),
              Expanded(child: Text('Confusion in Chats', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
            ],
          ),
          const SizedBox(height: 12),
          Text('Questions where you struggled:', style: TextStyle(color: Colors.white.withAlpha(153), fontSize: 13)),
          const SizedBox(height: 12),
          ..._confusionMessages.take(4).map((m) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFff6b6b).withAlpha(26), borderRadius: BorderRadius.circular(8)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('"${m['text']}"', style: const TextStyle(color: Colors.white70, fontSize: 13, fontStyle: FontStyle.italic)),
                const SizedBox(height: 4),
                Text('Keyword: ${m['keyword']}', style: TextStyle(color: const Color(0xFFff6b6b).withAlpha(204), fontSize: 11)),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildDetectedGaps() {
    if (_gaps.isEmpty) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFff6b6b).withAlpha(77)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber, color: Color(0xFFff6b6b)),
              SizedBox(width: 12),
              Text('AI-Identified Concept Gaps', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          ..._gaps.map((g) {
            final severity = g['severity'] ?? 'moderate';
            final color = severity == 'critical' ? const Color(0xFFff6b6b) : severity == 'moderate' ? const Color(0xFFffd93d) : const Color(0xFF4ecdc4);
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: color.withAlpha(26), borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                        child: Text(severity.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(g['topic'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(g['description'] ?? '', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLearningPath() {
    if (_learningPath.isEmpty) return const SizedBox.shrink();
    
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
              Icon(Icons.route, color: Color(0xFF4ecdc4)),
              SizedBox(width: 12),
              Text('Personalized Learning Path', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          ..._learningPath.asMap().entries.map((e) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28, height: 28,
                  decoration: const BoxDecoration(color: Color(0xFF4ecdc4), shape: BoxShape.circle),
                  child: Center(child: Text('${e.key + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white.withAlpha(13), borderRadius: BorderRadius.circular(8)),
                    child: Text(e.value, style: const TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Future<void> _analyze(String userId) async {
    setState(() => _isAnalyzing = true);
    
    try {
      // Pass wrong_answers to Gemini for detailed analysis
      final response = await _apiService.analyzeConceptGaps(
        userId: userId,
        subject: _selectedSubject == 'All Subjects' ? null : _selectedSubject,
        wrongAnswers: _wrongAnswerDetails,
      ).timeout(const Duration(seconds: 35));
      
      if (mounted && response['success'] == true) {
        final gapsList = (response['gaps'] as List?) ?? [];
        final pathList = (response['suggested_path'] as List?) ?? 
                         (response['recommendations_for_planner'] as List?) ?? [];
        
        _gaps = gapsList.map((g) => Map<String, String>.from({
          'topic': (g as Map)['topic']?.toString() ?? (g)['gap']?.toString() ?? '',
          'description': (g)['description']?.toString() ?? (g)['evidence']?.toString() ?? '',
          'severity': (g)['severity']?.toString() ?? 'moderate',
        })).toList();
        _learningPath = pathList.map((p) => p.toString()).toList();
        
        // Add suggested actions as learning path if available
        for (var g in gapsList) {
          final action = (g as Map)['suggested_action']?.toString();
          if (action != null && action.isNotEmpty && !_learningPath.contains(action)) {
            _learningPath.add(action);
          }
        }
        
        // Store analysis results for dashboard and cross-agent usage
        await _firestore.collection('agent_responses').doc(userId)
          .collection('concept_gaps').doc('latest').set({
            'gaps': _gaps,
            'learning_path': _learningPath,
            'wrong_answers_analyzed': _wrongAnswerDetails.length,
            'gaps_count': _gaps.length,
            'critical_count': _gaps.where((g) => g['severity'] == 'critical').length,
            'timestamp': FieldValue.serverTimestamp(),
            'subject': _selectedSubject,
        });
      } else {
        _generateFallbackAnalysis();
        // Store fallback results too
        await _firestore.collection('agent_responses').doc(userId)
          .collection('concept_gaps').doc('latest').set({
            'gaps': _gaps,
            'learning_path': _learningPath,
            'wrong_answers_analyzed': _wrongAnswerDetails.length,
            'gaps_count': _gaps.length,
            'source': 'fallback',
            'timestamp': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Concept gap analysis error: $e');
      _generateFallbackAnalysis();
    }
    
    if (mounted) {
      setState(() {
        _hasAnalyzed = true;
        _isAnalyzing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✓ Analysis complete: ${_gaps.length} gaps found'), backgroundColor: const Color(0xFF4ecdc4)),
      );
    }
  }
  
  void _generateFallbackAnalysis() {
    _gaps = [];
    _learningPath = [];
    
    // Sort topics by wrong answer count (most wrong first)
    final sortedTopics = _wrongAnswersByTopic.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    // Generate gaps from wrong answers with severity
    for (var e in sortedTopics.take(5)) {
      final topic = e.key;
      final wrongCount = e.value;
      
      // Calculate severity based on wrong answer count
      String severity;
      String description;
      if (wrongCount >= 3) {
        severity = 'critical';
        description = 'You answered $wrongCount questions wrong in $topic. This requires immediate attention.';
      } else if (wrongCount == 2 || (_weakAreas[topic] ?? 100) < 60) {
        severity = 'moderate';
        description = 'You have $wrongCount wrong answers in $topic. Focus on understanding core concepts.';
      } else {
        severity = 'minor';
        description = 'Minor gap in $topic with $wrongCount incorrect answer. Quick review recommended.';
      }
      
      _gaps.add({
        'topic': topic,
        'description': description,
        'severity': severity,
      });
      _learningPath.add('Review $topic fundamentals');
    }
    
    // Add gaps from weak areas (low quiz scores) if not already covered
    for (var e in _weakAreas.entries.take(3)) {
      if (!_gaps.any((g) => g['topic'] == e.key)) {
        _gaps.add({
          'topic': e.key,
          'description': 'Your quiz average (${e.value.toStringAsFixed(0)}%) in ${e.key} needs improvement.',
          'severity': e.value < 40 ? 'critical' : e.value < 60 ? 'moderate' : 'minor',
        });
        _learningPath.add('Practice ${e.key} with more quizzes');
      }
    }
    
    // Add confusion-based gap if detected
    if (_confusionCount > 0 && _gaps.length < 5) {
      _gaps.add({
        'topic': 'Conceptual Clarity',
        'description': 'Detected $_confusionCount confusion signals in your chats. Review unclear topics.',
        'severity': _confusionCount > 3 ? 'moderate' : 'minor',
      });
    }
    
    // Sort gaps by severity for display
    final severityOrder = {'critical': 0, 'moderate': 1, 'minor': 2};
    _gaps.sort((a, b) => (severityOrder[a['severity']] ?? 2).compareTo(severityOrder[b['severity']] ?? 2));
    
    // Generate learning path if empty
    if (_learningPath.isEmpty) {
      _learningPath = ['Start with foundational concepts', 'Practice basic problems', 'Take quizzes regularly', 'Review your mistakes'];
    } else {
      _learningPath = _learningPath.take(4).toList();
      _learningPath.add('Test your understanding with quizzes');
    }
  }
}
