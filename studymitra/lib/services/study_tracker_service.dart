import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Study Time Tracker Service
/// 
/// Features:
/// - Background timer for active study sessions
/// - Auto-pause detection (no activity for 5 minutes)
/// - Save sessions to Firestore automatically
/// - Calculate daily and weekly totals
/// - Real-time session duration tracking
class StudyTrackerService extends ChangeNotifier {
  static final StudyTrackerService _instance = StudyTrackerService._internal();
  factory StudyTrackerService() => _instance;
  StudyTrackerService._internal();

  // Session state
  Timer? _timer;
  DateTime? _sessionStart;
  String? _currentSubject;
  String? _currentTopic;
  String? _sessionType; // lecture, practice, revision
  String? _userId;
  String? _currentSessionId;
  
  // Duration tracking
  int _elapsedSeconds = 0;
  
  // Activity tracking
  DateTime? _lastActivity;
  static const _autoPauseDuration = Duration(minutes: 5);
  bool _isPaused = false;

  // Getters
  bool get isActive => _timer != null && !_isPaused;
  bool get isPaused => _isPaused;
  Duration get duration => Duration(seconds: _elapsedSeconds);
  String? get currentSubject => _currentSubject;
  String? get currentTopic => _currentTopic;
  String? get sessionType => _sessionType;

  /// Start a new study session
  Future<void> startSession({
    required String userId,
    required String subject,
    required String topic,
    String type = 'practice',
  }) async {
    // End any existing session first
    if (isActive) {
      await endSession();
    }

    _userId = userId;
    _currentSubject = subject;
    _currentTopic = topic;
    _sessionType = type;
    _sessionStart = DateTime.now();
    _lastActivity = DateTime.now();
    _elapsedSeconds = 0;
    _isPaused = false;

    // Create session document in Firestore
    final sessionRef = FirebaseFirestore.instance
        .collection('study_sessions')
        .doc(userId)
        .collection('sessions')
        .doc();
    
    _currentSessionId = sessionRef.id;

    await sessionRef.set({
      'subject': subject,
      'topic': topic,
      'type': type,
      'start_time': FieldValue.serverTimestamp(),
      'end_time': null,
      'duration_seconds': 0,
      'is_active': true,
      'paused_count': 0,
    });

    // Start timer
    _timer = Timer.periodic(const Duration(seconds: 1), _onTick);
    
    notifyListeners();
    print('📚 Started study session: $subject - $topic');
  }

  /// Timer tick handler
  void _onTick(Timer timer) {
    if (!_isPaused) {
      _elapsedSeconds++;
      
      // Update Firestore every 30 seconds
      if (_elapsedSeconds % 30 == 0) {
        _updateFirestore();
      }

      // Check for auto-pause
      if (_lastActivity != null) {
        final inactiveDuration = DateTime.now().difference(_lastActivity!);
        if (inactiveDuration > _autoPauseDuration && !_isPaused) {
          pauseSession();
        }
      }

      notifyListeners();
    }
  }

  /// Record user activity (prevents auto-pause)
  void recordActivity() {
    _lastActivity = DateTime.now();
    
    // Auto-resume if paused
    if (_isPaused) {
      resumeSession();
    }
  }

  /// Manually pause session
  Future<void> pauseSession() async {
    if (!isActive) return;

    _isPaused = true;
    await _updateFirestore(incrementPauseCount: true);
    notifyListeners();
    print('⏸️ Session paused');
  }

  /// Resume paused session
  Future<void> resumeSession() async {
    if (!_isPaused) return;

    _isPaused = false;
    _lastActivity = DateTime.now();
    notifyListeners();
    print('▶️ Session resumed');
  }

  /// End current session
  Future<void> endSession() async {
    if (_timer == null || _currentSessionId == null || _userId == null) {
      return;
    }

    _timer?.cancel();
    _timer = null;

    final endTime = DateTime.now();
    final durationMinutes = _elapsedSeconds / 60;

    // Update Firestore with final data
    await FirebaseFirestore.instance
        .collection('study_sessions')
        .doc(_userId)
        .collection('sessions')
        .doc(_currentSessionId)
        .update({
      'end_time': FieldValue.serverTimestamp(),
      'duration_seconds': _elapsedSeconds,
      'duration_minutes': durationMinutes.round(),
      'is_active': false,
    });

    // Update daily totals
    await _updateDailyTotals(durationMinutes);

    // Update weekly totals
    await _updateWeeklyTotals(durationMinutes);

    print('✅ Session ended: ${durationMinutes.toStringAsFixed(1)} minutes');

    // Reset state
    _currentSubject = null;
    _currentTopic = null;
    _sessionType = null;
    _sessionStart = null;
    _currentSessionId = null;
    _elapsedSeconds = 0;
    _isPaused = false;

    notifyListeners();
  }

  /// Update Firestore with current progress
  Future<void> _updateFirestore({bool incrementPauseCount = false}) async {
    if (_currentSessionId == null || _userId == null) return;

    final updates = {
      'duration_seconds': _elapsedSeconds,
      'duration_minutes': (_elapsedSeconds / 60).round(),
      'last_updated': FieldValue.serverTimestamp(),
    };

    if (incrementPauseCount) {
      updates['paused_count'] = FieldValue.increment(1);
    }

    await FirebaseFirestore.instance
        .collection('study_sessions')
        .doc(_userId)
        .collection('sessions')
        .doc(_currentSessionId)
        .update(updates);
  }

  /// Update daily totals in Firestore
  Future<void> _updateDailyTotals(double durationMinutes) async {
    if (_userId == null) return;

    final today = DateTime.now();
    final dateKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final dailyRef = FirebaseFirestore.instance
        .collection('study_time')
        .doc(_userId);

    await dailyRef.set({
      'daily_totals': {
        dateKey: FieldValue.increment(durationMinutes.round()),
      },
      'last_updated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Update weekly totals
  Future<void> _updateWeeklyTotals(double durationMinutes) async {
    if (_userId == null) return;

    // Get current week's data
    final weeklyRef = FirebaseFirestore.instance
        .collection('study_time')
        .doc(_userId);

    final doc = await weeklyRef.get();
    final data = doc.data();
    
    List<double> weeklyTotals = List<double>.filled(7, 0.0);
    
    if (data != null && data['weekly_totals'] != null) {
      final existing = List<double>.from(data['weekly_totals']);
      weeklyTotals = existing.length == 7 ? existing : weeklyTotals;
    }

    // Add to today (last element = today)
    weeklyTotals[6] += durationMinutes;

    await weeklyRef.set({
      'weekly_totals': weeklyTotals,
      'last_updated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Get study statistics for a user
  static Future<Map<String, dynamic>> getStatistics(String userId) async {
    try {
      // Get all sessions
      final sessionsSnapshot = await FirebaseFirestore.instance
          .collection('study_sessions')
          .doc(userId)
          .collection('sessions')
          .where('is_active', isEqualTo: false)
          .orderBy('start_time', descending: true)
          .limit(50)
          .get();

      // Calculate stats
      int totalSessions = sessionsSnapshot.docs.length;
      int totalMinutes = 0;
      Map<String, int> subjectTime = {};

      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final minutes = data['duration_minutes'] ?? 0;
        final subject = data['subject'] ?? 'Unknown';

        totalMinutes += minutes as int;
        subjectTime[subject] = (subjectTime[subject] ?? 0) + (minutes as int);
      }

      // Get daily/weekly totals
      final timeDoc = await FirebaseFirestore.instance
          .collection('study_time')
          .doc(userId)
          .get();

      final timeData = timeDoc.data();

      return {
        'total_sessions': totalSessions,
        'total_hours': (totalMinutes / 60).toStringAsFixed(1),
        'total_minutes': totalMinutes,
        'subject_distribution': subjectTime,
        'daily_totals': timeData?['daily_totals'] ?? {},
        'weekly_totals': timeData?['weekly_totals'] ?? [0, 0, 0, 0, 0, 0, 0],
      };
    } catch (e) {
      print('Error getting statistics: $e');
      return {
        'total_sessions': 0,
        'total_hours': '0.0',
        'total_minutes': 0,
        'subject_distribution': {},
        'daily_totals': {},
        'weekly_totals': [0, 0, 0, 0, 0, 0, 0],
      };
    }
  }

  /// Get currently active session (if any)
  static Future<Map<String, dynamic>?> getActiveSession(String userId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('study_sessions')
          .doc(userId)
          .collection('sessions')
          .where('is_active', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.first.data();
      }
      return null;
    } catch (e) {
      print('Error getting active session: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
