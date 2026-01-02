import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Streak Service - Handles activity tracking and streak computation
/// 
/// Features:
/// - Log daily activities (tutor, quiz, study session, etc.)
/// - Compute current and longest streaks
/// - Generate calendar-accurate heatmap data
/// - Timezone-safe date handling
class StreakService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Get streak document reference for a user
  DocumentReference<Map<String, dynamic>> _streakDoc(String userId) =>
      _firestore.collection('users').doc(userId).collection('streaks').doc('activity_log');
  
  /// Activity types that count toward streaks
  static const Set<String> validActivities = {
    'tutor_question',
    'study_session',
    'quiz_completed',
    'topic_reviewed',
    'document_analyzed',
    'habit_completed',
  };
  
  /// Log an activity for today
  /// Returns true if this was the first activity of the day (streak increment)
  Future<bool> logActivity(String userId, String activityType) async {
    if (!validActivities.contains(activityType)) {
      debugPrint('⚠️ Invalid activity type: $activityType');
      return false;
    }
    
    final today = _getTodayKey();
    
    try {
      final docRef = _streakDoc(userId);
      final doc = await docRef.get();
      
      Map<String, dynamic> calendar = {};
      Map<String, dynamic>? todayData;
      bool isFirstActivityToday = false;
      
      if (doc.exists) {
        final data = doc.data()!;
        calendar = Map<String, dynamic>.from(data['calendar'] ?? {});
        todayData = calendar[today] != null 
            ? Map<String, dynamic>.from(calendar[today]) 
            : null;
      }
      
      if (todayData == null) {
        // First activity today!
        isFirstActivityToday = true;
        todayData = {
          'active': true,
          'activities': [activityType],
          'timestamp': DateTime.now().toIso8601String(),
        };
      } else {
        // Add activity to today's list if not already present
        final activities = List<String>.from(todayData['activities'] ?? []);
        if (!activities.contains(activityType)) {
          activities.add(activityType);
          todayData['activities'] = activities;
        }
      }
      
      calendar[today] = todayData;
      
      // Compute streaks
      final streakData = _computeStreaks(calendar);
      
      await docRef.set({
        'calendar': calendar,
        'currentStreak': streakData['currentStreak'],
        'longestStreak': streakData['longestStreak'],
        'totalActiveDays': streakData['totalActiveDays'],
        'lastActiveDate': today,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      if (kDebugMode) {
        print('🔥 Activity logged: $activityType (streak: ${streakData['currentStreak']})');
      }
      
      return isFirstActivityToday;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error logging activity: $e');
      }
      return false;
    }
  }
  
  /// Get streak data for a user
  Future<StreakData> getStreakData(String userId) async {
    try {
      final doc = await _streakDoc(userId).get();
      
      if (!doc.exists) {
        return StreakData.empty();
      }
      
      final data = doc.data()!;
      return StreakData(
        currentStreak: data['currentStreak'] ?? 0,
        longestStreak: data['longestStreak'] ?? 0,
        totalActiveDays: data['totalActiveDays'] ?? 0,
        lastActiveDate: data['lastActiveDate'],
        calendar: Map<String, dynamic>.from(data['calendar'] ?? {}),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting streak data: $e');
      }
      return StreakData.empty();
    }
  }
  
  /// Stream streak data for real-time updates
  Stream<StreakData> streamStreakData(String userId) {
    return _streakDoc(userId).snapshots().map((doc) {
      if (!doc.exists) return StreakData.empty();
      
      final data = doc.data()!;
      return StreakData(
        currentStreak: data['currentStreak'] ?? 0,
        longestStreak: data['longestStreak'] ?? 0,
        totalActiveDays: data['totalActiveDays'] ?? 0,
        lastActiveDate: data['lastActiveDate'],
        calendar: Map<String, dynamic>.from(data['calendar'] ?? {}),
      );
    });
  }
  
  /// Generate calendar-accurate heatmap data
  /// 
  /// This generates EXACTLY the correct number of days per month:
  /// - 28/29 for February (leap year aware)
  /// - 30 for Apr, Jun, Sep, Nov
  /// - 31 for Jan, Mar, May, Jul, Aug, Oct, Dec
  List<HeatmapDay> generateHeatmapData({
    required Map<String, dynamic> calendar,
    int monthsBack = 6,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day); // Normalize to midnight
    
    // Calculate start date: first day of (current month - monthsBack + 1)
    int startYear = now.year;
    int startMonth = now.month - (monthsBack - 1);
    
    // Handle year rollover
    while (startMonth <= 0) {
      startMonth += 12;
      startYear--;
    }
    
    final startDate = DateTime(startYear, startMonth, 1);
    
    final List<HeatmapDay> days = [];
    
    // Iterate through each day from startDate to today (inclusive)
    var currentDate = startDate;
    while (!currentDate.isAfter(today)) {
      final dateKey = _formatDateKey(currentDate);
      final dayData = calendar[dateKey];
      
      final isActive = dayData != null && dayData['active'] == true;
      final activities = dayData != null 
          ? List<String>.from(dayData['activities'] ?? [])
          : <String>[];
      
      days.add(HeatmapDay(
        date: currentDate,
        dateKey: dateKey,
        isActive: isActive,
        isToday: _isSameDay(currentDate, today),
        activities: activities,
      ));
      
      currentDate = currentDate.add(const Duration(days: 1));
    }
    
    return days;
  }
  
  /// Get the number of days in a specific month (leap year aware)
  static int daysInMonth(int year, int month) {
    // DateTime with day 0 of next month = last day of current month
    return DateTime(year, month + 1, 0).day;
  }
  
  /// Compute current and longest streaks from calendar
  Map<String, int> _computeStreaks(Map<String, dynamic> calendar) {
    final today = DateTime.now();
    
    // Sort dates
    final sortedDates = calendar.keys
        .where((key) => calendar[key]['active'] == true)
        .toList()
      ..sort();
    
    if (sortedDates.isEmpty) {
      return {'currentStreak': 0, 'longestStreak': 0, 'totalActiveDays': 0};
    }
    
    int currentStreak = 0;
    int longestStreak = 0;
    int tempStreak = 1;
    
    // Calculate longest streak
    for (int i = 1; i < sortedDates.length; i++) {
      final prevDate = _parseDate(sortedDates[i - 1]);
      final currDate = _parseDate(sortedDates[i]);
      
      if (currDate.difference(prevDate).inDays == 1) {
        tempStreak++;
      } else {
        longestStreak = tempStreak > longestStreak ? tempStreak : longestStreak;
        tempStreak = 1;
      }
    }
    longestStreak = tempStreak > longestStreak ? tempStreak : longestStreak;
    
    // Calculate current streak (must include today or yesterday)
    final lastActiveKey = sortedDates.last;
    final lastActiveDate = _parseDate(lastActiveKey);
    final daysSinceActive = today.difference(lastActiveDate).inDays;
    
    if (daysSinceActive <= 1) {
      // Count backwards from last active date
      currentStreak = 1;
      for (int i = sortedDates.length - 2; i >= 0; i--) {
        final prevDate = _parseDate(sortedDates[i]);
        final currDate = _parseDate(sortedDates[i + 1]);
        
        if (currDate.difference(prevDate).inDays == 1) {
          currentStreak++;
        } else {
          break;
        }
      }
    }
    
    return {
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalActiveDays': sortedDates.length,
    };
  }
  
  /// Get today's date key in YYYY-MM-DD format
  String _getTodayKey() => _formatDateKey(DateTime.now());
  
  /// Format date as YYYY-MM-DD
  String _formatDateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  
  /// Parse YYYY-MM-DD to DateTime
  DateTime _parseDate(String dateKey) {
    final parts = dateKey.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }
  
  /// Check if two dates are the same day
  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Streak data model
class StreakData {
  final int currentStreak;
  final int longestStreak;
  final int totalActiveDays;
  final String? lastActiveDate;
  final Map<String, dynamic> calendar;
  
  StreakData({
    required this.currentStreak,
    required this.longestStreak,
    required this.totalActiveDays,
    this.lastActiveDate,
    required this.calendar,
  });
  
  factory StreakData.empty() => StreakData(
    currentStreak: 0,
    longestStreak: 0,
    totalActiveDays: 0,
    calendar: {},
  );
  
  bool get isActiveToday {
    final today = DateTime.now();
    final todayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return calendar[todayKey]?['active'] == true;
  }
}

/// Heatmap day data model
class HeatmapDay {
  final DateTime date;
  final String dateKey;
  final bool isActive;
  final bool isToday;
  final List<String> activities;
  
  HeatmapDay({
    required this.date,
    required this.dateKey,
    required this.isActive,
    required this.isToday,
    this.activities = const [],
  });
  
  /// Get the day of week (0 = Sunday, 6 = Saturday)
  int get weekdayIndex => date.weekday % 7; // Convert to 0-indexed Sunday start
  
  /// Get the month this day belongs to
  int get month => date.month;
  
  /// Get the year this day belongs to
  int get year => date.year;
}
