import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../assessment/quiz_taking_screen.dart';

/// Exam Predictor Screen - RAG-based exam question prediction
/// 
/// Features:
/// - Analyzes past exam papers using RAG
/// - Predicts high-probability questions
/// - Generates mock tests
/// - Shows topic frequency analysis
class ExamPredictorScreen extends StatefulWidget {
  const ExamPredictorScreen({super.key});

  @override
  State<ExamPredictorScreen> createState() => _ExamPredictorScreenState();
}

class _ExamPredictorScreenState extends State<ExamPredictorScreen> {
  final ApiService _apiService = ApiService();
  
  String _selectedSubject = 'Physics';
  String _selectedExamType = 'JEE Main';
  bool _isAnalyzing = false;
  bool _isGeneratingTest = false;
  Map<String, dynamic>? _predictions;
  
  // Exam types with their valid subjects
  final Map<String, List<String>> _examSubjects = {
    'JEE Main': ['Physics', 'Chemistry', 'Mathematics'],
    'JEE Advanced': ['Physics', 'Chemistry', 'Mathematics'],
    'NEET': ['Physics', 'Chemistry', 'Biology'],
    'GATE': ['Physics', 'Chemistry', 'Mathematics', 'Computer Science'],
    'SAT': ['Mathematics', 'Reading', 'Writing'],
    'ACT': ['Mathematics', 'Science', 'English', 'Reading'],
    'CBSE 12th': ['Physics', 'Chemistry', 'Mathematics', 'Biology', 'Computer Science'],
    'ISC 12th': ['Physics', 'Chemistry', 'Mathematics', 'Biology', 'Computer Science'],
    'General': ['Physics', 'Chemistry', 'Mathematics', 'Biology', 'Computer Science'],
  };
  
  List<String> get _examTypes => _examSubjects.keys.toList();
  
  List<String> get _availableSubjects => _examSubjects[_selectedExamType] ?? ['Physics', 'Chemistry'];
  
  void _onExamTypeChanged(String newExamType) {
    setState(() {
      _selectedExamType = newExamType;
      // Reset subject to first available if current is not valid
      if (!_availableSubjects.contains(_selectedSubject)) {
        _selectedSubject = _availableSubjects.first;
      }
      _predictions = null; // Clear previous predictions
    });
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSelectionCard(),
                      const SizedBox(height: 20),
                      _buildActionButtons(userId),
                      const SizedBox(height: 24),
                      if (_predictions != null) _buildPredictionsCard(),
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
                Text(
                  'Exam Predictor',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'AI-powered question prediction',
                  style: TextStyle(
                    color: Color(0xFF4ecdc4),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF667eea).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.psychology, color: Color(0xFF667eea)),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionCard() {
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
            'Select Exam Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          // Step 1: Exam type selector (First)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF667eea).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('1', style: TextStyle(color: Color(0xFF667eea), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              const Text(
                'Exam Type',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
            ),
            child: DropdownButton<String>(
              value: _selectedExamType,
              isExpanded: true,
              dropdownColor: const Color(0xFF16213e),
              style: const TextStyle(color: Colors.white, fontSize: 16),
              underline: const SizedBox(),
              icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF667eea)),
              items: _examTypes.map((exam) {
                return DropdownMenuItem(
                  value: exam,
                  child: Text(exam),
                );
              }).toList(),
              onChanged: (value) => _onExamTypeChanged(value!),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Step 2: Subject selector (filtered by exam type)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4ecdc4).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('2', style: TextStyle(color: Color(0xFF4ecdc4), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Subject',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Subjects for $_selectedExamType',
                      style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF4ecdc4).withOpacity(0.3)),
            ),
            child: DropdownButton<String>(
              value: _selectedSubject,
              isExpanded: true,
              dropdownColor: const Color(0xFF16213e),
              style: const TextStyle(color: Colors.white, fontSize: 16),
              underline: const SizedBox(),
              icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF4ecdc4)),
              items: _availableSubjects.map((subject) {
                return DropdownMenuItem(
                  value: subject,
                  child: Text(subject),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => _selectedSubject = value!);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(String userId) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isAnalyzing ? null : () => _analyzePredictions(userId),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF667eea),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: _isAnalyzing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.analytics, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Predict Exam Questions',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _isGeneratingTest ? null : () => _generateMockTest(userId),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF4ecdc4),
              side: const BorderSide(color: Color(0xFF4ecdc4)),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: _isGeneratingTest
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Color(0xFF4ecdc4)),
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.quiz, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Generate Mock Test',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPredictionsCard() {
    final predictions = List<Map<String, dynamic>>.from(
      _predictions?['predictions'] ?? []
    );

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
              const Icon(Icons.psychology, color: Color(0xFFffd93d)),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Predicted Questions',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: _isAnalyzing 
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFffd93d)),
                      )
                    : const Icon(Icons.refresh, color: Color(0xFFffd93d)),
                onPressed: _isAnalyzing ? null : () {
                  final authService = Provider.of<AuthService>(context, listen: false);
                  _analyzePredictions(authService.currentUser?.uid ?? 'demo_user');
                },
                tooltip: 'Refresh Predictions',
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (predictions.isEmpty)
            const Text(
              'No predictions available yet',
              style: TextStyle(color: Colors.white70),
            )
          else
            ...predictions.map((question) => _buildQuestionCard(question)),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> questionData) {
    final questionText = questionData['question'] ?? 'Unknown Question';
    final topic = questionData['topic'] ?? 'General';
    final probability = questionData['probability'] ?? 0.5;
    final importance = questionData['importance'] ?? 'medium';
    final sourceExams = List<String>.from(questionData['source_exams'] ?? []);
    
    Color importanceColor = importance.toLowerCase() == 'high' 
        ? const Color(0xFFff6b6b)
        : importance.toLowerCase() == 'medium'
            ? const Color(0xFFffd93d)
            : const Color(0xFF4ecdc4);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: importanceColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Topic and Probability
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  topic,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: importanceColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: importanceColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_graph, size: 14, color: importanceColor),
                    const SizedBox(width: 4),
                    Text(
                      '${(probability * 100).toInt()}% likely',
                      style: TextStyle(
                        color: importanceColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Question Text
          Text(
            questionText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          
          // Footer: Source and Importance
          Row(
            children: [
              if (sourceExams.isNotEmpty) ...[
                Icon(Icons.history, size: 14, color: Colors.white.withOpacity(0.5)),
                const SizedBox(width: 4),
                Text(
                  'Seen in: ${sourceExams.first}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
              ],
              Text(
                'High Priority',
                style: TextStyle(
                  color: importanceColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _analyzePredictions(String userId) async {
    setState(() => _isAnalyzing = true);
    
    try {
      final response = await _apiService.predictExam(
        userId: userId,
        subject: _selectedSubject,
        examType: _selectedExamType,
      );
      
      if (mounted) {
        setState(() {
          _predictions = response;
          _isAnalyzing = false;
        });
        
        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Predictions generated successfully!'),
              backgroundColor: Color(0xFF4ecdc4),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAnalyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFff6b6b),
          ),
        );
      }
    }
  }

  Future<void> _generateMockTest(String userId) async {
    setState(() => _isGeneratingTest = true);
    
    try {
      final response = await _apiService.generateMockTest(
        userId: userId,
        subject: _selectedSubject,
        numQuestions: 10,
      );
      
      if (mounted) {
        setState(() => _isGeneratingTest = false);
        
        if (response['success'] == true) {
          // Get the generated questions
          final List<Map<String, dynamic>> mockQuestions = 
              List<Map<String, dynamic>>.from(response['mock_test'] ?? []);

          // Navigate to quiz screen with generated questions
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => QuizTakingScreen(
                subject: _selectedSubject,
                topic: '$_selectedExamType Mock Test',
                totalQuestions: mockQuestions.length > 0 
                    ? mockQuestions.length 
                    : (response['total_questions'] ?? 10),
                initialQuestions: mockQuestions,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isGeneratingTest = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFff6b6b),
          ),
        );
      }
    }
  }
}
