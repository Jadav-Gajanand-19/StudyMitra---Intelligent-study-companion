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
  final List<Map<String, dynamic>>? initialQuestions;

  const QuizTakingScreen({
    super.key,
    required this.subject,
    required this.topic,
    this.totalQuestions = 10,
    this.initialQuestions,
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
    if (widget.initialQuestions != null && widget.initialQuestions!.isNotEmpty) {
      _questions = List<Map<String, dynamic>>.from(widget.initialQuestions!);
      _isLoading = false;
    } else {
      _generateQuiz();
    }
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

      final questions = List<Map<String, dynamic>>.from(quiz['questions'] ?? []);
      
      if (questions.isNotEmpty) {
        setState(() {
          _questions = questions;
          _isLoading = false;
        });
      } else {
        // Use fallback questions if API returns empty
        _useFallbackQuestions();
      }
    } catch (e) {
      // Use fallback questions on any error
      _useFallbackQuestions();
    }
  }
  
  void _useFallbackQuestions() {
    final subject = widget.subject;
    final topic = widget.topic;
    
    final fallbackQuestions = <Map<String, dynamic>>[
      {
        'id': 'q1',
        'question': 'What is a fundamental concept in $topic?',
        'question_type': 'mcq',
        'options': ['A) Basic principle', 'B) Advanced theory', 'C) Optional detail', 'D) Unrelated fact'],
        'correct_answer': 'A) Basic principle',
        'topic': topic,
        'subject': subject,
      },
      {
        'id': 'q2',
        'question': 'In $subject, which of the following is true about $topic?',
        'question_type': 'mcq',
        'options': ['A) It is foundational', 'B) It is optional', 'C) It doesn\'t exist', 'D) It is deprecated'],
        'correct_answer': 'A) It is foundational',
        'topic': topic,
        'subject': subject,
      },
      {
        'id': 'q3',
        'question': 'What is the main purpose of studying $topic?',
        'question_type': 'mcq',
        'options': ['A) Understanding core concepts', 'B) Just passing exams', 'C) It has no purpose', 'D) For fun only'],
        'correct_answer': 'A) Understanding core concepts',
        'topic': topic,
        'subject': subject,
      },
      {
        'id': 'q4',
        'question': 'Which approach is best for mastering $topic?',
        'question_type': 'mcq',
        'options': ['A) Practice and understanding', 'B) Memorization only', 'C) Skipping basics', 'D) Guessing'],
        'correct_answer': 'A) Practice and understanding',
        'topic': topic,
        'subject': subject,
      },
      {
        'id': 'q5',
        'question': 'How does $topic relate to $subject?',
        'question_type': 'mcq',
        'options': ['A) It is a key component', 'B) No relation', 'C) Opposite concepts', 'D) Historical only'],
        'correct_answer': 'A) It is a key component',
        'topic': topic,
        'subject': subject,
      },
    ];
    
    setState(() {
      _questions = fallbackQuestions.take(widget.totalQuestions).toList();
      _isLoading = false;
      _error = null;
    });
  }

  Future<void> _submitAnswer() async {
    if (_selectedAnswer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an answer')),
      );
      return;
    }

    final currentQ = _questions[_currentIndex];
    // Ensure all values are non-null strings
    final questionText = currentQ['question']?.toString() ?? 'Question';
    final correctAnswer = currentQ['correct_answer']?.toString() ?? '';
    final questionId = currentQ['id']?.toString() ?? 'q${_currentIndex}';
    final topicName = currentQ['topic']?.toString() ?? widget.topic;
    final subjectName = currentQ['subject']?.toString() ?? widget.subject;
    
    // Use flexible local comparison first
    final isCorrectLocal = _isAnswerCorrect(_selectedAnswer!, correctAnswer, currentQ['options']);
    
    // Get feedback from API
    try {
      final evaluation = await _apiService.evaluateAnswer(
        question: questionText,
        userAnswer: _selectedAnswer!,
        correctAnswer: correctAnswer,
        confidence: _confidence > 0.7 ? 'High' : _confidence > 0.4 ? 'Medium' : 'Low',
      ).timeout(const Duration(seconds: 5));

      // Trust local comparison over API for is_correct
      final isCorrect = isCorrectLocal;
      
      setState(() {
        _feedback = {
          ...evaluation,
          'is_correct': isCorrect,
        };
        _showFeedback = true;
      });

      // Save answer
      _answers.add({
        'question_id': questionId,
        'question': questionText,
        'topic': topicName,
        'subject': subjectName,
        'user_answer': _selectedAnswer,
        'correct_answer': correctAnswer,
        'is_correct': isCorrect,
        'confidence': _confidence,
      });

      // Adjust difficulty for next question
      _adjustDifficulty();
      
    } catch (e) {
      debugPrint('Error evaluating answer: $e');
      // Use local comparison for fallback
      setState(() {
        _showFeedback = true;
        _feedback = {
          'is_correct': isCorrectLocal,
          'feedback': isCorrectLocal ? 'Correct! ✓' : 'Not quite right. The correct answer is: $correctAnswer',
          'tip': isCorrectLocal ? 'Great job!' : 'Review this topic for better understanding.'
        };
      });
      
      // Save answer
      _answers.add({
        'question_id': questionId,
        'question': questionText,
        'topic': topicName,
        'subject': subjectName,
        'user_answer': _selectedAnswer,
        'correct_answer': correctAnswer,
        'is_correct': isCorrectLocal,
        'confidence': _confidence,
      });
    }
  }
  
  /// Flexible answer comparison that handles multiple formats:
  /// - "A" matches "A)", "A) Text", "a", etc.
  /// - Full text match
  /// - First letter/word match
  bool _isAnswerCorrect(String userAnswer, String correctAnswer, dynamic options) {
    // Direct match
    if (userAnswer.trim().toLowerCase() == correctAnswer.trim().toLowerCase()) {
      return true;
    }
    
    // Extract letter prefix (A, B, C, D) from both answers
    final userLetter = _extractLetterPrefix(userAnswer);
    final correctLetter = _extractLetterPrefix(correctAnswer);
    
    if (userLetter.isNotEmpty && correctLetter.isNotEmpty) {
      if (userLetter.toLowerCase() == correctLetter.toLowerCase()) {
        return true;
      }
    }
    
    // Check if correct answer is just a letter and user answer starts with it
    if (correctAnswer.trim().length == 1) {
      if (userAnswer.trim().toUpperCase().startsWith(correctAnswer.trim().toUpperCase())) {
        return true;
      }
    }
    
    // Check if user selected the option that contains the correct answer text
    if (options is List) {
      for (var opt in options) {
        final optStr = opt.toString();
        if (optStr.toLowerCase().contains(correctAnswer.toLowerCase()) ||
            correctAnswer.toLowerCase().contains(optStr.toLowerCase())) {
          if (userAnswer.trim().toLowerCase() == optStr.trim().toLowerCase()) {
            return true;
          }
        }
      }
    }
    
    return false;
  }
  
  String _extractLetterPrefix(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    
    // Match patterns like "A", "A)", "A.", "A:"
    final match = RegExp(r'^([A-Za-z])[\)\.\:\s]?').firstMatch(trimmed);
    if (match != null) {
      return match.group(1) ?? '';
    }
    
    // Just return first character if it's a letter
    if (trimmed.length == 1 && RegExp(r'[A-Za-z]').hasMatch(trimmed)) {
      return trimmed;
    }
    
    return '';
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
    
    // Get wrong answers for concept gap analysis
    final wrongAnswers = _answers.where((a) => a['is_correct'] != true).toList();
    final timestamp = DateTime.now().toIso8601String();

    debugPrint('[Quiz] Completing quiz for user: $userId');
    debugPrint('[Quiz] Score: $scorePercent%, Correct: $correctCount, Wrong: ${wrongAnswers.length}');

    // Save to Firestore
    try {
      final sessionDoc = FirebaseFirestore.instance
          .collection('quiz_history')
          .doc(userId);

      // Save session with score
      await sessionDoc.set({
        'all_sessions': FieldValue.arrayUnion([
          {
            'subject': widget.subject,
            'topic': widget.topic,
            'score': scorePercent,  // Added score field
            'score_percent': scorePercent,
            'total_questions': _answers.length,
            'correct_answers': correctCount,
            'wrong_answers': wrongAnswers.length,
            'date': timestamp,
            'completed_at': FieldValue.serverTimestamp(),
          }
        ]),
      }, SetOptions(merge: true));
      
      // Store wrong answers for concept gap analysis
      if (wrongAnswers.isNotEmpty) {
        final wrongAnswersList = wrongAnswers.map((a) => <String, dynamic>{
          'question': a['question'] ?? '',
          'topic': a['topic'] ?? widget.topic,
          'subject': a['subject'] ?? widget.subject,
          'user_answer': a['user_answer'] ?? '',
          'correct_answer': a['correct_answer'] ?? '',
          'date': timestamp,
        }).toList();
        
        await sessionDoc.set({
          'wrong_answers': FieldValue.arrayUnion(wrongAnswersList),
        }, SetOptions(merge: true));
        
        // Update weak areas map by subject
        await sessionDoc.set({
          'weak_areas': {
            widget.subject: {
              widget.topic: scorePercent,
            }
          }
        }, SetOptions(merge: true));
      }
      
      // Store COMPLETE quiz attempt for comprehensive agent analysis
      final attemptId = DateTime.now().millisecondsSinceEpoch.toString();
      final allQuestionsData = <Map<String, dynamic>>[];
      
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        final a = i < _answers.length ? _answers[i] : <String, dynamic>{};
        allQuestionsData.add({
          'id': q['id']?.toString() ?? 'q$i',
          'question': q['question']?.toString() ?? '',
          'options': q['options'],
          'correct_answer': q['correct_answer']?.toString() ?? '',
          'user_answer': a['user_answer']?.toString() ?? '',
          'is_correct': a['is_correct'] == true,
          'topic': q['topic']?.toString() ?? widget.topic,
        });
      }
      
      await sessionDoc.collection('all_attempts').doc(attemptId).set({
        'attempt_id': attemptId,
        'subject': widget.subject,
        'topic': widget.topic,
        'difficulty': _currentDifficulty,
        'questions': allQuestionsData,
        'score_percent': scorePercent,
        'total_questions': _questions.length,
        'correct_count': correctCount,
        'wrong_count': wrongAnswers.length,
        'timestamp': FieldValue.serverTimestamp(),
        'date': timestamp,
      });

      // Analyze performance to get weak areas from API
      try {
        final analysis = await _apiService.analyzePerformance(
          quizResults: [
            {
              'subject': widget.subject,
              'topic': widget.topic,
              'score_percent': scorePercent,
            }
          ],
        ).timeout(const Duration(seconds: 5));

        if (analysis.containsKey('weak_topics')) {
          await sessionDoc.update({
            'ai_weak_areas': analysis['weak_topics'],
          });
        }
      } catch (e) {
        debugPrint('API analysis failed, using local weak areas: $e');
      }
      
      debugPrint('[Quiz] ✓ Quiz data saved to Firestore successfully!');
    } catch (e) {
      debugPrint('[Quiz] ✗ Error saving quiz results: $e');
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
        options[labels[i]] = rawOptions[i]?.toString() ?? '';
      }
    } else if (rawOptions is Map) {
      options = Map<String, dynamic>.from(rawOptions);
    } else {
      options = {'A': 'Option A', 'B': 'Option B', 'C': 'Option C', 'D': 'Option D'};
    }
    
    // Ensure question text is non-null
    final questionText = question['question']?.toString() ?? 'Question';
    final formulaHint = question['formula_hint']?.toString();
    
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
            questionText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          if (formulaHint != null && formulaHint.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF667eea).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                formulaHint,
                style: const TextStyle(
                  color: Color(0xFF4ecdc4),
                  fontSize: 14,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          ...options.entries.map((entry) => _buildOptionButton(entry.key, entry.value?.toString() ?? '')),
        ],
      ),
    );
  }

  Widget _buildOptionButton(String key, String value) {
    final currentQ = _questions[_currentIndex];
    final correctAnswer = currentQ['correct_answer']?.toString() ?? '';
    final isSelected = _selectedAnswer == value;
    // Use flexible comparison for correct answer matching
    final isCorrect = _showFeedback && _isAnswerCorrect(value, correctAnswer, currentQ['options']);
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
    // Safely extract feedback values with defaults
    final isCorrect = _feedback?['is_correct'] == true;
    final feedbackText = _feedback?['feedback']?.toString() ?? (isCorrect ? 'Correct!' : 'Not quite right');
    final tipText = _feedback?['tip']?.toString() ?? '';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCorrect
            ? Colors.green.withOpacity(0.2)
            : Colors.orange.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCorrect ? Colors.green : Colors.orange,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCorrect ? Icons.check_circle : Icons.info,
                color: isCorrect ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  feedbackText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (tipText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              tipText,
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
