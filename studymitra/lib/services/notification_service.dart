import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'api_service.dart';

/// Smart Notification Service - AI-powered notifications
/// 
/// Features:
/// - Study reminders based on user schedule
/// - AI-generated motivational messages
/// - Burnout prevention alerts
/// - Streak preservation reminders
/// - Exam countdown notifications
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final ApiService _apiService = ApiService();
  bool _isInitialized = false;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();

    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _isInitialized = true;
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - navigate to relevant screen
    debugPrint('Notification tapped: ${response.payload}');
  }

  /// Request notification permissions
  Future<bool> requestPermissions() async {
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
    }
    return true;
  }

  /// Show immediate notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'studymitra_channel',
      'StudyMitra Notifications',
      channelDescription: 'AI-powered study notifications',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(id, title, body, details, payload: payload);
  }

  /// Schedule study reminder
  Future<void> scheduleStudyReminder({
    required String userId,
    required DateTime scheduledTime,
    required String subject,
    required String topic,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);

    await _notifications.zonedSchedule(
      id,
      '📚 Time to Study!',
      'Your $subject session on $topic is starting now.',
      tz.TZDateTime.from(scheduledTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'study_reminders',
          'Study Reminders',
          channelDescription: 'Reminders for scheduled study sessions',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'study_reminder:$subject:$topic',
    );
  }

  /// Schedule AI-powered daily motivation notification
  Future<void> scheduleDailyMotivation({
    required String userId,
    required TimeOfDay time,
  }) async {
    final now = DateTime.now();
    var scheduledDate = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    // Get AI-generated motivation
    final motivation = await _apiService.getDailyMotivation(userId);
    final message = motivation['message'] ?? '💪 Keep pushing forward!';

    await _notifications.zonedSchedule(
      1001,
      '🌟 Daily Motivation',
      message,
      tz.TZDateTime.from(scheduledDate, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_motivation',
          'Daily Motivation',
          channelDescription: 'Daily motivational messages from AI',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(presentAlert: true),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'daily_motivation',
    );
  }

  /// Check streak and send reminder if needed
  Future<void> checkStreakReminder(String userId) async {
    try {
      final streakDoc = await FirebaseFirestore.instance
          .collection('streaks')
          .doc(userId)
          .get();

      if (!streakDoc.exists) return;

      final data = streakDoc.data()!;
      final lastStudy = (data['last_study'] as Timestamp?)?.toDate();
      final currentStreak = data['current_streak'] ?? 0;

      if (lastStudy != null) {
        final hoursSinceStudy = DateTime.now().difference(lastStudy).inHours;

        // If it's been more than 20 hours and less than 24, send reminder
        if (hoursSinceStudy >= 20 && hoursSinceStudy < 24 && currentStreak > 0) {
          await showNotification(
            id: 2001,
            title: '🔥 Don\'t Break Your Streak!',
            body: 'You have a $currentStreak day streak! Study now to keep it going.',
            payload: 'streak_reminder',
          );
        }
      }
    } catch (e) {
      debugPrint('Error checking streak: $e');
    }
  }

  /// Check burnout risk and notify if high
  Future<void> checkBurnoutAndNotify(String userId) async {
    try {
      final burnoutResponse = await _apiService.checkBurnoutRisk(userId: userId);
      
      if (burnoutResponse['success'] == true) {
        final riskLevel = burnoutResponse['risk_level'] ?? 'low';
        
        if (riskLevel == 'high') {
          await showNotification(
            id: 3001,
            title: '🧘 Take a Break',
            body: 'You\'ve been studying hard! Consider taking a short break to recharge.',
            payload: 'burnout_alert',
          );
        }
      }
    } catch (e) {
      debugPrint('Error checking burnout: $e');
    }
  }

  /// Schedule exam countdown notifications
  Future<void> scheduleExamCountdown({
    required String subject,
    required DateTime examDate,
  }) async {
    final daysUntilExam = examDate.difference(DateTime.now()).inDays;
    
    // Remind at 7 days, 3 days, and 1 day before
    final reminderDays = [7, 3, 1];
    
    for (final days in reminderDays) {
      if (daysUntilExam >= days) {
        final reminderDate = examDate.subtract(Duration(days: days));
        
        await _notifications.zonedSchedule(
          4000 + days,
          '📅 Exam Countdown',
          '$subject exam in $days ${days == 1 ? 'day' : 'days'}! Focus on revision.',
          tz.TZDateTime.from(
            DateTime(reminderDate.year, reminderDate.month, reminderDate.day, 9, 0),
            tz.local,
          ),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'exam_countdown',
              'Exam Countdown',
              channelDescription: 'Reminders for upcoming exams',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'exam_countdown:$subject',
        );
      }
    }
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  /// Cancel specific notification
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }
}
