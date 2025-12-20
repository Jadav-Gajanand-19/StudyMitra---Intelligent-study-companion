import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Dynamic Quiz Taking Screen - Connected to Assessment Agent
/// 
/// Features:
/// - Loads questions from backend API
/// - Adaptive difficulty based on performance
/// - Saves results to Firestore
/// - Real-time feedback on answers
class QuizTakingScreen extends StatefulWidget {
  final String subject;
  final String topic;
  final int totalQuestions;

  const QuizTakingScreen({
    super.key,
    required this.subject,
    required this.topic,
    this.totalQuestions = 10,
  });

  @override
  State<QuizTakingScreen> createState() => _QuizTakingScreenState();
}

class _QuizTakingScreenState extends State<QuizTakingScreen> {
  final ApiService _apiService = ApiService();
  
  bool _isLoading = true;
  String? _error;
  
  List<Map<String, dynamic>> _questions = [];
  int _currentIndex = 0;
  String? _selectedAnswer;
  double _confidence = 0.5;
  bool _showFeedback = false;
  Map<String, dynamic>? _feedback;
  
  List<Map<String, dynamic>> _answers = [];
  String _currentDifficulty = 'medium';

  @override
  void initState() {
    super.initState();
    _generateQuiz();
  }

  Future<void> _generateQuiz() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final quiz = await _apiService.generateQuiz(
        subject: widget.subject,
        topic: widget.topic,
        numQuestions: widget.totalQuestions,
        difficulty: _currentDifficulty,
      );

      setState(() {
        _questions = List<Map<String, dynamic>>.from(quiz['questions'] ?? []);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _submitAnswer() async {
    if (_selectedAnswer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an answer')),
      );
      return;
    }

    final currentQ = _questions[_currentIndex];
    
    // Get feedback from API
    try {
      final evaluation = await _apiService.evaluateAnswer(
        question: currentQ['question'],
        userAnswer: _selectedAnswer!,
        correctAnswer: currentQ['correct_answer'],
        confidence: _confidence > 0.7 ? 'High' : _confidence > 0.4 ? 'Medium' : 'Low',
      );

      setState(() {
        _feedback = evaluation;
        _showFeedback = true;
      });

      // Save answer
      _answers.add({
        'question_id': currentQ['id'],
        'question': currentQ['question'],
        'user_answer': _selectedAnswer,
        'correct_answer': currentQ['correct_answer'],
        'is_correct': evaluation['is_correct'],
        'confidence': _confidence,
      });

      // Adjust difficulty for next question
      _adjustDifficulty();
      
    } catch (e) {
      print('Error evaluating answer: $e');
      // Continue without API feedback
      setState(() {
        _showFeedback = true;
        _feedback = {
          'is_correct': _selectedAnswer == currentQ['correct_answer'],
          'feedback': _selectedAnswer == currentQ['correct_answer'] 
              ? 'Correct!' 
              : 'Not quite right.',
          'tip': 'Keep practicing!'
        };
      });
    }
  }

  void _adjustDifficulty() {
    // Calculate performance
    if (_answers.isEmpty) return;
    
    final recentAnswers = _answers.length > 5 
        ? _answers.sublist(_answers.length - 5) 
        : _answers;
    
    final correctCount = recentAnswers.where((a) => a['is_correct'] == true).length;
    final accuracy = correctCount / recentAnswers.length;

    // Adjust difficulty
    if (accuracy > 0.8 && _currentDifficulty != 'hard') {
      _currentDifficulty = 'hard';
    } else if (accuracy < 0.5 && _currentDifficulty != 'easy') {
      _currentDifficulty = 'easy';
    } else if (accuracy >= 0.5 && accuracy <= 0.8 && _currentDifficulty != 'medium') {
      _currentDifficulty = 'medium';
    }
  }

  void _nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedAnswer = null;
        _confidence = 0.5;
        _showFeedback = false;
        _feedback = null;
      });
    } else {
      _completeQuiz();
    }
  }

  Future<void> _completeQuiz() async {
    // Calculate score
    final correctCount = _answers.where((a) => a['is_correct'] == true).length;
    final scorePercent = (correctCount / _answers.length * 100).round();

    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.currentUser?.uid ?? 'demo_user';

    // Save to Firestore
    try {
      final sessionDoc = FirebaseFirestore.instance
          .collection('quiz_history')
          .doc(userId);

      await sessionDoc.set({
        'all_sessions': FieldValue.arrayUnion([
          {
            'subject': widget.subject,
            'topic': widget.topic,
            'score_percent': scorePercent,
            'total_questions': _answers.length,
            'correct_answers': correctCount,
            'completed_at': FieldValue.serverTimestamp(),
          }
        ]),
      }, SetOptions(merge: true));

      // Analyze performance to get weak areas
      final analysis = await _apiService.analyzePerformance(
        quizResults: [
          {
            'subject': widget.subject,
            'topic': widget.topic,
            'score_percent': scorePercent,
          }
        ],
      );

      if (analysis.containsKey('weak_topics')) {
        await sessionDoc.update({
          'weak_areas': analysis['weak_topics'],
        });
      }
    } catch (e) {
      print('Error saving quiz results: $e');
    }

    // Navigate to results
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => QuizResultsScreen(
            subject: widget.subject,
            topic: widget.topic,
            score: scorePercent,
            totalQuestions: _answers.length,
            correctAnswers: correctCount,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                CircularProgressIndicator(color: Color(0xFF667eea)),
                SizedBox(height: 16),
                Text(
                  'Generating quiz questions...',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Error loading quiz',
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _generateQuiz,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
            ),
          ),
          child: Center(
            child: const Text(
              'No questions available',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ),
        ),
      );
    }

    final currentQ = _questions[_currentIndex];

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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildQuestionCard(currentQ),
                      const SizedBox(height: 24),
                      if (_showFeedback && _feedback != null)
                        _buildFeedbackCard(),
                      const SizedBox(height: 24),
                      _buildConfidenceSlider(),
                      const SizedBox(height: 32),
                      _buildActionButton(),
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
            icon: const Icon(Icons.close, color: Colors.white),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '${widget.subject} - ${widget.topic}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Question ${_currentIndex + 1}/${_questions.length}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _currentDifficulty == 'hard' 
                  ? Colors.red.withOpacity(0.3)
                  : _currentDifficulty == 'easy'
                      ? Colors.green.withOpacity(0.3)
                      : Colors.orange.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _currentDifficulty.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> question) {
    Map<String, dynamic> options;
    final dynamic rawOptions = question['options'];
    
    if (rawOptions is List) {
      // Backend returned list ["Option A", "Option B"...]
      // Convert to Map {"A": "Option A", "B": "Option B"...}
      final labels = ['A', 'B', 'C', 'D', 'E', 'F'];
      options = {};
      for (int i = 0; i < rawOptions.length && i < labels.length; i++) {
        options[labels[i]] = rawOptions[i].toString();
      }
    } else if (rawOptions is Map) {
      options = Map<String, dynamic>.from(rawOptions);
    } else {
      options = {};
    }
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question['question'],
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          if (question.containsKey('formula_hint')) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF667eea).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                question['formula_hint'],
                style: TextStyle(
                  color: const Color(0xFF4ecdc4),
                  fontSize: 14,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          ...options.entries.map((entry) => _buildOptionButton(entry.key, entry.value)),
        ],
      ),
    );
  }

  Widget _buildOptionButton(String key, String value) {
    final isSelected = _selectedAnswer == value;
    final isCorrect = _showFeedback && value == _questions[_currentIndex]['correct_answer'];
    final isWrong = _showFeedback && isSelected && !isCorrect;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _showFeedback ? null : () => setState(() => _selectedAnswer = value),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isCorrect
                  ? Colors.green.withOpacity(0.3)
                  : isWrong
                      ? Colors.red.withOpacity(0.3)
                      : isSelected
                          ? const Color(0xFF667eea).withOpacity(0.3)
                          : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCorrect
                    ? Colors.green
                    : isWrong
                        ? Colors.red
                        : isSelected
                            ? const Color(0xFF667eea)
                            : Colors.white.withOpacity(0.2),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isSelected || isCorrect || isWrong
                        ? Colors.white.withOpacity(0.2)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.5)),
                  ),
                  child: Center(
                    child: Text(
                      key,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (isCorrect)
                  const Icon(Icons.check_circle, color: Colors.green, size: 24),
                if (isWrong)
                  const Icon(Icons.cancel, color: Colors.red, size: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _feedback!['is_correct']
            ? Colors.green.withOpacity(0.2)
            : Colors.orange.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _feedback!['is_correct'] ? Colors.green : Colors.orange,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _feedback!['is_correct'] ? Icons.check_circle : Icons.info,
                color: _feedback!['is_correct'] ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 8),
              Text(
                _feedback!['feedback'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (_feedback!.containsKey('tip')) ...[
            const SizedBox(height: 8),
            Text(
              _feedback!['tip'],
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConfidenceSlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Confidence Level',
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 14,
          ),
        ),
        Slider(
          value: _confidence,
          onChanged: _showFeedback ? null : (value) => setState(() => _confidence = value),
          activeColor: const Color(0xFF667eea),
          inactiveColor: Colors.white.withOpacity(0.2),
        ),
        Text(
          _confidence > 0.7 ? 'High' : _confidence > 0.4 ? 'Medium' : 'Low',
          style: const TextStyle(
            color: Color(0xFF4ecdc4),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _showFeedback ? _nextQuestion : _submitAnswer,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF667eea),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        child: Text(
          _showFeedback
              ? (_currentIndex < _questions.length - 1 ? 'Next Question' : 'Finish Quiz')
              : 'Submit Answer',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

/// Quiz Results Screen
class QuizResultsScreen extends StatelessWidget {
  final String subject;
  final String topic;
  final int score;
  final int totalQuestions;
  final int correctAnswers;

  const QuizResultsScreen({
    super.key,
    required this.subject,
    required this.topic,
    required this.score,
    required this.totalQuestions,
    required this.correctAnswers,
  });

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
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.emoji_events,
                    color: Color(0xFFffd93d),
                    size: 80,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Quiz Complete!',
                    style: TextStyle(
                      color:Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 40),
                  Text(
                    '$score%',
                    style: const TextStyle(
                      color: Color(0xFF4ecdc4),
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '$correctAnswers correct out of $totalQuestions',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF667eea),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        'Back to Dashboard',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
