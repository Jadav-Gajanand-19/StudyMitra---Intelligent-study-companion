import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';

/// Study Timer Screen - Pomodoro-style study session tracking
/// 
/// Features:
/// - Configurable focus/break intervals
/// - Subject and topic selection
/// - Automatic session tracking to Firestore
/// - Post-session reflection prompt
/// - Session notes
class StudyTimerScreen extends StatefulWidget {
  final String? initialSubject;
  final String? initialTopic;

  const StudyTimerScreen({
    super.key,
    this.initialSubject,
    this.initialTopic,
  });

  @override
  State<StudyTimerScreen> createState() => _StudyTimerScreenState();
}

class _StudyTimerScreenState extends State<StudyTimerScreen> {
  Timer? _timer;
  int _seconds = 0;
  bool _isRunning = false;
  bool _isPaused = false;
  bool _isBreak = false;
  
  // Session settings
  int _focusDuration = 25; // minutes
  int _breakDuration = 5; // minutes
  String _selectedSubject = 'Mathematics';
  String _selectedTopic = '';
  final TextEditingController _topicController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  
  final List<String> _subjects = [
    'Mathematics', 'Physics', 'Chemistry', 'Biology',
    'Computer Science', 'English', 'History', 'General'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialSubject != null) {
      _selectedSubject = widget.initialSubject!;
    }
    if (widget.initialTopic != null) {
      _topicController.text = widget.initialTopic!;
      _selectedTopic = widget.initialTopic!;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _topicController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _startTimer() {
    setState(() {
      _isRunning = true;
      _isPaused = false;
    });
    
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _seconds++;
        
        // Check if focus period is complete
        final focusSeconds = _focusDuration * 60;
        final breakSeconds = _breakDuration * 60;
        
        if (!_isBreak && _seconds >= focusSeconds) {
          // Focus period complete, switch to break
          _isBreak = true;
          _seconds = 0;
          _showBreakNotification();
        } else if (_isBreak && _seconds >= breakSeconds) {
          // Break complete, switch to focus
          _isBreak = false;
          _seconds = 0;
          _showFocusNotification();
        }
      });
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() {
      _isPaused = true;
      _isRunning = false;
    });
  }

  void _resumeTimer() {
    _startTimer();
  }

  void _stopTimer() {
    _timer?.cancel();
    _showSessionCompleteDialog();
  }

  void _showBreakNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('🎉 Focus session complete! Time for a break.'),
        backgroundColor: const Color(0xFF4ecdc4),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showFocusNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('💪 Break over! Ready to focus again?'),
        backgroundColor: const Color(0xFF667eea),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSessionCompleteDialog() {
    final totalMinutes = (_seconds / 60).ceil();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: const Text('Session Complete! 🎉', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total study time: $totalMinutes min',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            const Text('How was your session?', style: TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Add notes about what you learned...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetTimer();
            },
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _saveSession(totalMinutes);
            },
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF667eea)),
            child: const Text('Save Session'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSession(int minutes) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.currentUser?.uid ?? 'demo_user';
    final apiService = ApiService();

    try {
      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('study_sessions')
          .doc(userId)
          .set({
        'sessions': FieldValue.arrayUnion([
          {
            'subject': _selectedSubject,
            'topic': _selectedTopic.isNotEmpty ? _selectedTopic : 'General',
            'duration_minutes': minutes,
            'notes': _notesController.text,
            'completed_at': DateTime.now().toIso8601String(),
          }
        ]),
        'total_minutes': FieldValue.increment(minutes),
        'last_session': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update streak with proper increment logic
      final today = DateTime.now();
      final dateKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      
      // Get current streak data
      final streakDoc = await FirebaseFirestore.instance
          .collection('streaks')
          .doc(userId)
          .get();
      
      final data = streakDoc.data() ?? {};
      final calendar = Map<String, dynamic>.from(data['calendar'] ?? {});
      final lastStudy = (data['last_study'] as Timestamp?)?.toDate();
      int currentStreak = data['current_streak'] ?? 0;
      
      // Only update streak if not already studied today
      if (calendar[dateKey] != true) {
        // Check if continuing streak (studied yesterday) or starting fresh
        if (lastStudy != null) {
          final yesterday = today.subtract(const Duration(days: 1));
          final yesterdayKey = '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
          
          if (calendar[yesterdayKey] == true) {
            // Studied yesterday - continue streak
            currentStreak += 1;
          } else {
            // Broke streak - reset to 1
            currentStreak = 1;
          }
        } else {
          // First time studying
          currentStreak = 1;
        }
        
        // Mark today in calendar
        calendar[dateKey] = true;
        
        // Save to Firestore
        await FirebaseFirestore.instance
            .collection('streaks')
            .doc(userId)
            .set({
          'current_streak': currentStreak,
          'last_study': FieldValue.serverTimestamp(),
          'calendar': calendar,
        }, SetOptions(merge: true));
      } else {
        // Already studied today - just update last_study timestamp
        await FirebaseFirestore.instance
            .collection('streaks')
            .doc(userId)
            .set({
          'last_study': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      // Submit reflection to AI agent if there are notes
      if (_notesController.text.isNotEmpty) {
        try {
          await apiService.orchestrateRequest(
            userId: userId,
            action: 'study_reflection',
            message: _notesController.text,
            context: {
              'subject': _selectedSubject,
              'topic': _selectedTopic,
              'duration_minutes': minutes,
            },
          );
        } catch (_) {
          // Silently fail - reflection is optional
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Session saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _resetTimer();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving session: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _resetTimer() {
    setState(() {
      _seconds = 0;
      _isRunning = false;
      _isPaused = false;
      _isBreak = false;
      _notesController.clear();
    });
  }

  String _formatTime(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      if (!_isRunning && !_isPaused) ...[
                        _buildSubjectSelector(),
                        const SizedBox(height: 20),
                        _buildDurationSettings(),
                        const SizedBox(height: 32),
                      ],
                      _buildTimerDisplay(),
                      const SizedBox(height: 32),
                      _buildControls(),
                      const SizedBox(height: 24),
                      if (_isRunning || _isPaused) _buildSessionInfo(),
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
            onPressed: () {
              if (_isRunning || _isPaused) {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: const Color(0xFF1a1a2e),
                    title: const Text('End Session?', style: TextStyle(color: Colors.white)),
                    content: const Text(
                      'You have an active session. End it now?',
                      style: TextStyle(color: Colors.white70),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Stay'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _timer?.cancel();
                          Navigator.pop(context);
                        },
                        child: const Text('Leave', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              } else {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Study Timer',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Focus mode with Pomodoro',
                  style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 14),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _isBreak ? const Color(0xFF4ecdc4).withOpacity(0.2) : const Color(0xFF667eea).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _isBreak ? Icons.coffee : Icons.timer,
              color: _isBreak ? const Color(0xFF4ecdc4) : const Color(0xFF667eea),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectSelector() {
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
          const Text(
            'What are you studying?',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _subjects.map((subject) {
              final isSelected = _selectedSubject == subject;
              return GestureDetector(
                onTap: () => setState(() => _selectedSubject = subject),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF667eea) : Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF667eea) : Colors.white.withOpacity(0.2),
                    ),
                  ),
                  child: Text(
                    subject,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _topicController,
            onChanged: (value) => _selectedTopic = value,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Topic (optional)',
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
              prefixIcon: Icon(Icons.topic, color: Colors.white.withOpacity(0.5)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white.withOpacity(0.05),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationSettings() {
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
          const Text(
            'Timer Settings',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    const Text('Focus', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _focusDuration = (_focusDuration - 5).clamp(5, 120)),
                          icon: const Icon(Icons.remove, color: Colors.white),
                        ),
                        Text(
                          '$_focusDuration min',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _focusDuration = (_focusDuration + 5).clamp(5, 120)),
                          icon: const Icon(Icons.add, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 60, color: Colors.white.withOpacity(0.2)),
              Expanded(
                child: Column(
                  children: [
                    const Text('Break', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _breakDuration = (_breakDuration - 1).clamp(1, 30)),
                          icon: const Icon(Icons.remove, color: Colors.white),
                        ),
                        Text(
                          '$_breakDuration min',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _breakDuration = (_breakDuration + 1).clamp(1, 30)),
                          icon: const Icon(Icons.add, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimerDisplay() {
    final targetMinutes = _isBreak ? _breakDuration : _focusDuration;
    final targetSeconds = targetMinutes * 60;
    final progress = _seconds / targetSeconds;
    
    return Container(
      width: 280,
      height: 280,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.05),
        border: Border.all(
          color: _isBreak ? const Color(0xFF4ecdc4) : const Color(0xFF667eea),
          width: 4,
        ),
        boxShadow: [
          BoxShadow(
            color: (_isBreak ? const Color(0xFF4ecdc4) : const Color(0xFF667eea)).withOpacity(0.3),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Progress ring
          SizedBox(
            width: 260,
            height: 260,
            child: CircularProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              strokeWidth: 8,
              backgroundColor: Colors.white.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation(
                _isBreak ? const Color(0xFF4ecdc4) : const Color(0xFF667eea),
              ),
            ),
          ),
          // Time display
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _isBreak ? '☕ BREAK' : '🎯 FOCUS',
                style: TextStyle(
                  color: _isBreak ? const Color(0xFF4ecdc4) : const Color(0xFF667eea),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _formatTime(_seconds),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'of $targetMinutes min',
                style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (!_isRunning && !_isPaused) ...[
          // Start button
          GestureDetector(
            onTap: _startTimer,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withOpacity(0.5),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(Icons.play_arrow, color: Colors.white, size: 40),
            ),
          ),
        ] else ...[
          // Pause/Resume
          GestureDetector(
            onTap: _isPaused ? _resumeTimer : _pauseTimer,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPaused ? Icons.play_arrow : Icons.pause,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
          const SizedBox(width: 24),
          // Stop
          GestureDetector(
            onTap: _stopTimer,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: const Color(0xFFff6b6b).withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFff6b6b), width: 2),
              ),
              child: const Icon(Icons.stop, color: Color(0xFFff6b6b), size: 32),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSessionInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedSubject,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                if (_selectedTopic.isNotEmpty)
                  Text(
                    _selectedTopic,
                    style: TextStyle(color: Colors.white.withOpacity(0.7)),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF4ecdc4).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer, color: Color(0xFF4ecdc4), size: 18),
                const SizedBox(width: 8),
                Text(
                  '${(_seconds ~/ 60)} min',
                  style: const TextStyle(color: Color(0xFF4ecdc4), fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
