import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'json_manager.dart';

/// FirebaseSyncService - The Bridge between Firebase and AI Layer
/// 
/// One-way sync: Firebase → JsonManager
/// 
/// Responsibilities:
/// - Listen to Firestore streams
/// - Normalize data for AI consumption
/// - Update JsonManager on changes
/// 
/// Forbidden:
/// - No bidirectional sync
/// - No writes to Firebase from this service
class FirebaseSyncService {
  static final FirebaseSyncService _instance = FirebaseSyncService._internal();
  factory FirebaseSyncService() => _instance;
  FirebaseSyncService._internal();

  final JsonManager _jsonManager = JsonManager();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  final List<StreamSubscription> _subscriptions = [];
  bool _isInitialized = false;

  /// Initialize listeners for a user
  Future<void> initialize(String userId) async {
    if (_isInitialized) {
      await dispose(); // Clean up old subscriptions
    }
    
    // Load existing local context first
    await _jsonManager.load();
    
    // Update identity
    _jsonManager.updateIdentity(userId: userId);
    
    // Start listening to Firebase
    _listenToProfile(userId);
    _listenToQuizHistory(userId);
    _listenToStudyPlans(userId);
    _listenToStreaks(userId);
    
    _isInitialized = true;
    debugPrint('✅ FirebaseSyncService initialized for $userId');
  }

  /// Listen to user profile changes
  void _listenToProfile(String userId) {
    final sub = _firestore
        .collection('user_profile')
        .doc(userId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        
        // Update identity
        _jsonManager.updateIdentity(
          userId: userId,
          name: data['display_name'] ?? data['name'],
          email: data['email'],
        );
        
        // Update goals
        _jsonManager.updateGoals({
          'target_exam': data['target_exam'],
          'exam_date': data['exam_date'],
          'target_score': data['target_score'],
        });
        
        // Update behavioral traits
        _jsonManager.updateBehavioralTraits({
          'learning_style': data['learning_style'] ?? 'unknown',
          'preferred_slots': data['preferred_slots'] ?? ['morning', 'evening'],
        });
        
        // Update subjects
        if (data['subjects'] != null) {
          _jsonManager.updateAcademicState({
            'subjects': List<String>.from(data['subjects'] ?? []),
          });
        }
        
        debugPrint('📥 Synced profile for $userId');
      }
    }, onError: (e) {
      debugPrint('❌ Profile sync error: $e');
    });
    
    _subscriptions.add(sub);
  }

  /// Listen to quiz history changes
  void _listenToQuizHistory(String userId) {
    final sub = _firestore
        .collection('quiz_history')
        .doc(userId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        final sessions = data['all_sessions'] as List? ?? [];
        
        // Calculate recent scores
        final recentScores = sessions
            .take(10)
            .map((s) => (s['score_percent'] ?? s['score'] ?? 0).toDouble())
            .toList();
        
        // Calculate average
        final avgScore = recentScores.isNotEmpty
            ? recentScores.reduce((a, b) => a + b) / recentScores.length
            : 0.0;
        
        // Extract weak areas
        final weakAreas = List<String>.from(data['weak_areas'] ?? []);
        
        // Extract strong areas
        final strongAreas = List<String>.from(data['strong_areas'] ?? []);
        
        _jsonManager.updateAcademicState({
          'recent_scores': recentScores,
          'total_quizzes': sessions.length,
          'average_score': avgScore,
          'weak_areas': weakAreas,
          'strong_areas': strongAreas,
        });
        
        debugPrint('📥 Synced quiz history: ${sessions.length} quizzes, avg: ${avgScore.toStringAsFixed(1)}%');
      }
    }, onError: (e) {
      debugPrint('❌ Quiz history sync error: $e');
    });
    
    _subscriptions.add(sub);
  }

  /// Listen to study plans changes
  void _listenToStudyPlans(String userId) {
    final sub = _firestore
        .collection('study_plans')
        .doc(userId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        
        _jsonManager.mergeMemoryUpdates('planner_agent', {
          'active_plan_id': doc.id,
          'plan_generated_at': (data['generated_at'] as Timestamp?)?.toDate().toIso8601String(),
          'todays_sessions_count': (data['todays_sessions'] as List?)?.length ?? 0,
        });
        
        debugPrint('📥 Synced study plan');
      }
    }, onError: (e) {
      debugPrint('❌ Study plans sync error: $e');
    });
    
    _subscriptions.add(sub);
  }

  /// Listen to streak data
  void _listenToStreaks(String userId) {
    final sub = _firestore
        .collection('streaks')
        .doc(userId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        
        _jsonManager.updateBehavioralTraits({
          'streak_days': data['current_streak'] ?? 0,
          'longest_streak': data['longest_streak'] ?? 0,
        });
        
        debugPrint('📥 Synced streaks: ${data['current_streak']} days');
      }
    }, onError: (e) {
      debugPrint('❌ Streaks sync error: $e');
    });
    
    _subscriptions.add(sub);
  }

  /// Manually trigger sync (for pull-to-refresh scenarios)
  Future<void> forceSync(String userId) async {
    try {
      // Fetch profile
      final profileDoc = await _firestore.collection('user_profile').doc(userId).get();
      if (profileDoc.exists) {
        final data = profileDoc.data()!;
        _jsonManager.updateIdentity(
          userId: userId,
          name: data['display_name'] ?? data['name'],
          email: data['email'],
        );
        _jsonManager.updateGoals({
          'target_exam': data['target_exam'],
          'exam_date': data['exam_date'],
        });
      }
      
      // Fetch quiz history
      final quizDoc = await _firestore.collection('quiz_history').doc(userId).get();
      if (quizDoc.exists) {
        final data = quizDoc.data()!;
        final sessions = data['all_sessions'] as List? ?? [];
        final recentScores = sessions
            .take(10)
            .map((s) => (s['score_percent'] ?? 0).toDouble())
            .toList();
        
        _jsonManager.updateAcademicState({
          'recent_scores': recentScores,
          'total_quizzes': sessions.length,
          'weak_areas': List<String>.from(data['weak_areas'] ?? []),
        });
      }
      
      // Fetch streaks
      final streakDoc = await _firestore.collection('streaks').doc(userId).get();
      if (streakDoc.exists) {
        _jsonManager.updateBehavioralTraits({
          'streak_days': streakDoc.data()?['current_streak'] ?? 0,
        });
      }
      
      debugPrint('✅ Force sync completed for $userId');
    } catch (e) {
      debugPrint('❌ Force sync error: $e');
    }
  }

  /// Dispose all listeners
  Future<void> dispose() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
    _isInitialized = false;
    debugPrint('🧹 FirebaseSyncService disposed');
  }
}
