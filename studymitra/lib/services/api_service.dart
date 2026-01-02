import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'ai/json_manager.dart';

/// API Service - Communicates with StudyMitra Pro Advanced Backend
/// 
/// Handles all HTTP requests to the 15 AI agent endpoints:
/// **Core Agents (6):**
/// - Planner Agent: Study schedule generation, spaced repetition
/// - Tutor Agent: Multi-level explanations, emotional adaptation
/// - Assessment Agent: Adaptive quizzes, weak topic tracking
/// - Motivation Agent: Streak maintenance, burnout prevention
/// - Progress Agent: Analytics, trend analysis, insights
/// - Exam Predictor Agent: RAG-based prediction, mock tests
/// 
/// **Support Agents (8):**
/// - Concept Gap Detector, Revision Optimizer, Procrastination Pattern
/// - Burnout Prevention, Confidence Builder, Learning Style Profiler
/// - Doubt Consolidation, Study Session Reflection
/// 
/// **Advanced Features:**
/// - Central orchestrator for multi-agent flows
/// - Emotional intelligence layer
/// - Agent-to-agent communication
class ApiService {
  // Backend URL configuration
  // For Android Emulator: use 10.0.2.2 instead of localhost
  // For physical device: use your computer's IP address
  // For production: use deployed Cloud Run URL
  // PRODUCTION: Your Render deployment URL
  static const String _renderUrl = 'https://studymitra-agents-prod.onrender.com';
  static const bool _useRender = true;  // ✅ Using Render in production
  
  static String get baseUrl {
    if (_useRender) return _renderUrl;
    return kIsWeb
        ? 'http://localhost:8000'  // Web (Chrome) - local development
        : 'http://10.0.2.2:8000';  // Android Emulator - local development
  }
  
  // Timeout duration for all requests
  static const Duration timeout = Duration(seconds: 30);
  
  // JsonManager instance for AI context
  final JsonManager _jsonManager = JsonManager();
  
  // ========== PLANNER AGENT ==========
  
  /// Generate weekly study plan
  /// 
  /// Parameters:
  /// - subjects: List of subjects to include
  /// - examDates: Map of subject -> exam date (YYYY-MM-DD)
  /// - userId: Current user ID
  /// - dailyHours: Available study hours per day (2-10)
  /// - preferredSlots: Preferred time slots (morning, afternoon, evening, night)
  Future<Map<String, dynamic>> createStudyPlan({
    required List<String> subjects,
    required Map<String, String> examDates,
    required String userId,
    int dailyHours = 4,
    List<String>? preferredSlots,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/planner/create-plan'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'subjects': subjects,
              'exam_dates': examDates,
              'user_id': userId,
              'daily_hours': dailyHours,
              'preferred_slots': preferredSlots ?? ['morning', 'evening'],
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'error': 'Server error: ${response.statusCode}'
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Connection error: $e'};
    }
  }
  
  // ========== TUTOR AGENT ==========
  
  /// Ask AI Tutor a question
  /// 
  /// Parameters:
  /// - question: Student's question
  /// - context: Optional context (previous conversation, weak topics)
  /// - userId: Current user ID
  /// - fileSessionId: Optional file session ID for file-based Q&A
  Future<Map<String, dynamic>> askTutor({
    required String question,
    String context = '',
    required String userId,
    String? fileSessionId,
  }) async {
    try {
      // Get agent-specific context slice
      final agentContext = _jsonManager.getAgentContext('tutor_agent');
      
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/tutor/ask'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'question': question,
              'context': {...agentContext, 'additional': context},
              'user_id': userId,
              if (fileSessionId != null) 'file_session_id': fileSessionId,
            }),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        // Merge memory updates from agent
        if (result['memory_updates'] != null) {
          _jsonManager.mergeMemoryUpdates('tutor_agent', result['memory_updates']);
        }
        return result;
      } else {
        return {'success': false, 'error': 'Server error'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Connection error: $e'};
    }
  }
  
  /// Upload file for AI analysis
  /// 
  /// Parameters:
  /// - fileBytes: File content as bytes
  /// - fileName: Original filename with extension
  /// - userId: Current user ID
  /// 
  /// Returns session_id for subsequent Q&A about the file
  Future<Map<String, dynamic>> uploadFileForAnalysis({
    required List<int> fileBytes,
    required String fileName,
    required String userId,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/tutor/upload-file'),
      );
      
      request.fields['user_id'] = userId;
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
      ));
      
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['error'] ?? 'Upload failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Upload error: $e'};
    }
  }
  

  // ========== ASSESSMENT AGENT ==========
  
  /// Generate adaptive quiz
  /// 
  /// Parameters:
  /// - subject: Subject name (e.g., "Physics")
  /// - topic: Specific topic (e.g., "Newton's Laws")
  /// - numQuestions: Number of questions (3-10)
  /// - difficulty: "easy", "medium", or "hard"
  /// - fromSchedule: If true, uses today's topics from planner schedule
  /// - userId: User ID for schedule-based generation
  Future<Map<String, dynamic>> generateQuiz({
    required String subject,
    required String topic,
    int numQuestions = 5,
    String difficulty = 'medium',
    bool fromSchedule = false,
    String userId = '',
  }) async {
    try {
      // Get assessment-specific context slice
      final agentContext = _jsonManager.getAgentContext('assessment_agent');
      
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/assessment/generate-quiz'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'subject': subject,
              'topic': topic,
              'num_questions': numQuestions,
              'difficulty': difficulty,
              'from_schedule': fromSchedule,
              'user_id': userId,
              'context': agentContext,
            }),
          )
          .timeout(const Duration(seconds: 35)); // Increased for Gemini LLM

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        // Merge memory updates from agent
        if (result['memory_updates'] != null) {
          _jsonManager.mergeMemoryUpdates('assessment_agent', result['memory_updates']);
        }
        return result;
      } else {
        return {'success': false, 'error': 'Server error: ${response.statusCode}'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Connection error: $e'};
    }
  }
  
  /// Evaluate quiz submission
  Future<Map<String, dynamic>> evaluateQuiz({
    required String quizId,
    required List<String> userAnswers,
    required String userId,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/assessment/evaluate'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'quiz_id': quizId,
              'user_answers': userAnswers,
              'user_id': userId,
            }),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Evaluate single answer with AI feedback
  Future<Map<String, dynamic>> evaluateAnswer({
    required String question,
    required String userAnswer,
    required String correctAnswer,
    required String confidence,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/assessment/evaluate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'question': question,
          'user_answer': userAnswer,
          'correct_answer': correctAnswer,
          'confidence': confidence,
        }),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['evaluation'] ?? data;
      } else {
        return {
          'is_correct': userAnswer == correctAnswer,
          'feedback': 'Answer recorded',
          'tip': 'Keep practicing!'
        };
      }
    } catch (e) {
      return {
        'is_correct': userAnswer == correctAnswer,
        'feedback': userAnswer == correctAnswer ? 'Correct!' : 'Not quite',
        'tip': 'Review the topic'
      };
    }
  }
  
  /// Analyze performance to find weak areas
  Future<Map<String, dynamic>> analyzePerformance({
    required List<Map<String, dynamic>> quizResults,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/assessment/analyze-performance'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'quiz_results': quizResults,
        }),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['analysis'] ?? data;
      } else {
        return {'weak_topics': []};
      }
    } catch (e) {
      return {'weak_topics': []};
    }
  }
  
  // ========== MOTIVATION AGENT ==========
  
  /// Get daily motivational message
  Future<Map<String, dynamic>> getDailyMotivation(String userId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/motivation/daily-message/$userId'),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false, 'message': '💪 Keep pushing forward!'};
      }
    } catch (e) {
      return {'success': false, 'message': '🎯 Stay focused today!'};
    }
  }
  
  /// Get mood-based feedback from AI
  Future<Map<String, dynamic>> getMoodFeedback({
    required String userId,
    required String mood,
    required int streak,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/motivation/mood-feedback'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'mood': mood,
          'streak': streak,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['feedback'];
      } else {
        return {
          'message': 'Thanks for sharing!',
          'tip': 'Keep up the great work!',
          'emoji': '✨'
        };
      }
    } catch (e) {
      return {
        'message': 'Thanks for sharing!',
        'tip': 'Keep going!',
        'emoji': '✨'
      };
    }
  }
  
  /// Check burnout risk
  Future<Map<String, dynamic>> checkBurnout(String userId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/motivation/check-burnout/$userId'),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  // ========== PROGRESS AGENT ==========
  
  /// Get subject mastery percentages
  Future<Map<String, dynamic>> getSubjectMastery(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/progress/mastery/$userId'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['mastery'] ?? {};
      } else {
        return {};
      }
    } catch (e) {
      return {};
    }
  }
  
  /// Get time distribution (lectures, practice, revision)
  Future<Map<String, dynamic>> getTimeDistribution(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/progress/time-distribution/$userId'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['distribution'] ?? {};
      } else {
        return {
          'lectures': 0,
          'practice': 0,
          'revision': 0,
        };
      }
    } catch (e) {
      return {
        'lectures': 0,
        'practice': 0,
        'revision': 0,
      };
    }
  }
  
  /// Get weekly progress report
  Future<Map<String, dynamic>> getWeeklyReport(String userId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/progress/weekly-report/$userId'),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Get analytics data for charts
  Future<Map<String, dynamic>> getAnalytics(String userId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/progress/analytics/$userId'),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  // ========== REVISION AGENT ==========
  
  /// Generate revision plan based on weak topics
  Future<Map<String, dynamic>> generateRevisionPlan({
    required String userId,
    required List<String> weakTopics,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/revision/generate-plan'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'weak_topics': weakTopics,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  // ========== EXAM PREDICTOR AGENT ==========
  
  /// Predict exam questions based on past papers
  Future<Map<String, dynamic>> predictExam({
    required String userId,
    required String subject,
    required String examType,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/exam-predict'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'subject': subject,
          'exam_type': examType,
        }),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Generate mock test
  Future<Map<String, dynamic>> generateMockTest({
    required String userId,
    required String subject,
    int numQuestions = 10,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/exam-predict'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'subject': subject,
          'num_predictions': numQuestions,
          'generate_mock_test': true,
        }),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  // ========== ORCHESTRATOR (MULTI-AGENT FLOWS) ==========
  
  /// Unified orchestrator for multi-agent requests
  Future<Map<String, dynamic>> orchestrateRequest({
    required String userId,
    required String action,
    String? message,
    Map<String, dynamic>? context,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orchestrate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'action': action,
          'message': message,
          'context': context,
        }),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  // ========== SUPPORT AGENTS ==========
  
  /// Analyze concept gaps with wrong answer data for Gemini analysis
  Future<Map<String, dynamic>> analyzeConceptGaps({
    required String userId,
    String? subject,
    List<Map<String, dynamic>>? wrongAnswers,
  }) async {
    try {
      // Get concept gap context slice
      final agentContext = _jsonManager.getAgentContext('concept_gap_agent');
      
      final body = <String, dynamic>{
        'user_id': userId,
        'context': agentContext,
      };
      if (subject != null && subject.isNotEmpty) {
        body['subject'] = subject;
      }
      if (wrongAnswers != null && wrongAnswers.isNotEmpty) {
        body['wrong_answers'] = wrongAnswers;
      }
      
      final response = await http.post(
        Uri.parse('$baseUrl/support/analyze-gaps'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30)); // Increased for Gemini

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['memory_updates'] != null) {
          _jsonManager.mergeMemoryUpdates('concept_gap_agent', result['memory_updates']);
        }
        return result;
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Check procrastination patterns
  Future<Map<String, dynamic>> checkProcrastination({
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/support/detect-procrastination'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId}),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Get progress analytics
  Future<Map<String, dynamic>> getProgress({
    required String userId,
    String period = 'weekly',
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/progress/$userId?period=$period&include_recommendations=true'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false, 'message': 'Failed to load progress'};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }

  /// Check burnout risk
  Future<Map<String, dynamic>> checkBurnoutRisk({
    required String userId,
  }) async {
    try {
      // Get burnout prevention context slice
      final agentContext = _jsonManager.getAgentContext('burnout_prevention_agent');
      
      final response = await http.post(
        Uri.parse('$baseUrl/support/check-burnout'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'context': agentContext,
        }),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        // Update behavioral traits with burnout risk
        if (result['risk_score'] != null) {
          _jsonManager.updateBehavioralTraits({
            'burnout_risk': result['risk_score'],
          });
        }
        return result;
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Build confidence with achievements
  Future<Map<String, dynamic>> buildConfidence({
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/support/build-confidence'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId}),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Profile learning style
  Future<Map<String, dynamic>> profileLearningStyle({
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/support/profile-learning-style'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId}),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Consolidate doubts
  Future<Map<String, dynamic>> consolidateDoubts({
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/support/consolidate-doubts'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId}),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Reflect on study session
  Future<Map<String, dynamic>> reflectSession({
    required String userId,
    required Map<String, dynamic> sessionData,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/support/reflect-session'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'session_data': sessionData,
        }),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  /// Optimize revision
  Future<Map<String, dynamic>> optimizeRevision({
    required String userId,
    required List<String> topics,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/support/optimize-revision'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'topics': topics,
        }),
      ).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'success': false};
      }
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
  
  // ========== HEALTH CHECK ==========
  
  /// Check if backend API is reachable
  Future<bool> isBackendHealthy() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Backend unreachable: $e');
      }
      return false;
    }
  }
  // ========== YOUTUBE SEARCH ==========
  
  /// Search for the best YouTube video for a topic
  /// 
  /// Returns direct video URL if YouTube API key is configured,
  /// otherwise returns search URL sorted by view count.
  Future<Map<String, dynamic>> searchYouTubeVideo({
    required String subject,
    required String topic,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/youtube/search?subject=${Uri.encodeComponent(subject)}&topic=${Uri.encodeComponent(topic)}'),
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      
      return {'success': false, 'error': 'HTTP ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'error': '$e'};
    }
  }
}
