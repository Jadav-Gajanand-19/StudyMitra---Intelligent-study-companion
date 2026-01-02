import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/streak_service.dart';
import '../../widgets/streak_heatmap.dart';

/// Motivation & Habits Screen - Dynamic version
/// 
/// Features:
/// - Real-time streak from Firestore
/// - Dynamic habit checklist
/// - AI mood feedback
/// - Burnout risk monitor
class MotivationScreen extends StatefulWidget {
  const MotivationScreen({super.key});

  @override
  State<MotivationScreen> createState() => _MotivationScreenState();
}

class _MotivationScreenState extends State<MotivationScreen> {
  final ApiService _apiService = ApiService();
  String? _selectedMood;
  Map<String, dynamic>? _moodFeedback;
  bool _loadingFeedback = false;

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
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                
                // Streak Card - LeetCode-style Heatmap
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: StreamBuilder<StreakData>(
                    stream: StreakService().streamStreakData(userId),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return _buildStreakCardLoading();
                      }
                      
                      final streakData = snapshot.data!;
                      final heatmapDays = StreakService().generateHeatmapData(
                        calendar: streakData.calendar,
                        monthsBack: 6,
                      );
                      
                      return StreakHeatmap(
                        days: heatmapDays,
                        currentStreak: streakData.currentStreak,
                        longestStreak: streakData.longestStreak,
                        totalActiveDays: streakData.totalActiveDays,
                      );
                    },
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Mood Selector
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildMoodSelector(userId),
                ),
                
                const SizedBox(height: 24),
                
                // Burnout Monitor
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FutureBuilder<Map<String, dynamic>>(
                    future: _apiService.checkBurnout(userId),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return _buildBurnoutCardLoading();
                      }
                      return _buildBurnoutCard(snapshot.data!);
                    },
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Daily Rituals
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('habits')
                        .doc(userId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return _buildRitualsLoading();
                      }
                      
                      final data = snapshot.data?.data() as Map<String, dynamic>?;
                      final rituals = List<Map<String, dynamic>>.from(
                        data?['daily_rituals'] ?? _getDefaultRituals()
                      );
                      
                      return _buildDailyRituals(userId, rituals);
                    },
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Focus Session Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildFocusButton(),
                ),
                
                const SizedBox(height: 40),
              ],
            ),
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
            child: Text(
              'Motivation & Habits',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(int streak, Map<String, dynamic> calendar) {
    final now = DateTime.now();
    final days = List.generate(12, (i) => now.subtract(Duration(days: 11 - i)));
    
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
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFff6b6b).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.local_fire_department, color: Color(0xFFff6b6b), size: 28),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$streak Day Streak!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Keep the fire burning 🔥',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Calendar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: days.map((day) {
              final dateKey = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
              final hasActivity = calendar[dateKey] == true;
              
              return Column(
                children: [
                  Text(
                    ['S', 'M', 'T', 'W', 'T', 'F', 'S'][day.weekday % 7],
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: hasActivity
                          ? const Color(0xFFff6b6b)
                          : Colors.white.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: hasActivity
                        ? const Icon(Icons.check, color: Colors.white, size: 14)
                        : null,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    day.day.toString(),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 10,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodSelector(String userId) {
    final moods = [
      {'label': 'Calm', 'emoji': '😌', 'color': const Color(0xFF4ecdc4)},
      {'label': 'Motivated', 'emoji': '🔥', 'color': const Color(0xFFff6b6b)},
      {'label': 'Anxious', 'emoji': '😰', 'color': const Color(0xFFffd93d)},
      {'label': 'Stressed', 'emoji': '😫', 'color': const Color(0xFFa29bfe)},
    ];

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
            'How are you feeling?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // Mood buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: moods.map((mood) {
              final isSelected = _selectedMood == mood['label'];
              return GestureDetector(
                onTap: () async {
                  setState(() {
                    _selectedMood = mood['label'] as String;
                    _loadingFeedback = true;
                  });
                  
                  try {
                    // Get AI feedback
                    final streakDoc = await FirebaseFirestore.instance
                        .collection('streaks')
                        .doc(userId)
                        .get();
                    final streak = streakDoc.data()?['current_streak'] ?? 0;
                    
                    final feedback = await _apiService.getMoodFeedback(
                      userId: userId,
                      mood: mood['label'] as String,
                      streak: streak,
                    );
                    
                    // Check if we got valid feedback
                    if (feedback['success'] == true && feedback['message'] != null) {
                      // Save mood to Firestore
                      await FirebaseFirestore.instance
                          .collection('moods')
                          .doc(userId)
                          .collection('history')
                          .add({
                        'mood': mood['label'],
                        'timestamp': FieldValue.serverTimestamp(),
                        'ai_feedback': feedback['message'],
                      });
                      
                      setState(() {
                        _moodFeedback = feedback;
                        _loadingFeedback = false;
                      });
                    } else {
                      // Use fallback feedback
                      _useFallbackFeedback(mood['label'] as String, userId);
                    }
                  } catch (e) {
                    // Use fallback feedback on error
                    _useFallbackFeedback(mood['label'] as String, userId);
                  }
                },
                child: Container(
                  width: 70,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (mood['color'] as Color).withOpacity(0.2)
                        : Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? mood['color'] as Color
                          : Colors.white.withOpacity(0.1),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        mood['emoji'] as String,
                        style: const TextStyle(fontSize: 28),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mood['label'] as String,
                        style: TextStyle(
                          color: isSelected
                              ? mood['color'] as Color
                              : Colors.white.withOpacity(0.7),
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          
          // AI Feedback
          if (_loadingFeedback)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Center(child: CircularProgressIndicator(color: Color(0xFF4ecdc4))),
            ),
          
          if (_moodFeedback != null && !_loadingFeedback) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF4ecdc4).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF4ecdc4).withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        _moodFeedback!['emoji'] ?? '✨',
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'AI Coach',
                        style: TextStyle(
                          color: Color(0xFF4ecdc4),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _moodFeedback!['message'] ?? '',
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  if (_moodFeedback!.containsKey('tip')) ...[
                    const SizedBox(height: 8),
                    Text(
                      '💡 ${_moodFeedback!['tip']}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBurnoutCard(Map<String, dynamic> data) {
    final risk = data['risk_level'] ?? 'Low';
    final weeklyHours = data['weekly_hours'] ?? 0;
    final message = data['message'] ?? '';
    
    Color riskColor;
    if (risk == 'High') {
      riskColor = const Color(0xFFff6b6b);
    } else if (risk == 'Medium') {
      riskColor = const Color(0xFFffd93d);
    } else {
      riskColor = const Color(0xFF4ecdc4);
    }
    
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
              const Text(
                'Burnout Risk Monitor',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: riskColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  risk.toUpperCase(),
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Weekly hours: ',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 13,
                ),
              ),
              Text(
                '${weeklyHours}h',
                style: TextStyle(
                  color: riskColor,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDailyRituals(String userId, List<Map<String, dynamic>> rituals) {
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
              const Text(
                'Daily Rituals',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {},
                child: const Text('Manage'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...rituals.map((ritual) => _buildRitualItem(userId, ritual)),
        ],
      ),
    );
  }

  Widget _buildRitualItem(String userId, Map<String, dynamic> ritual) {
    final completed = ritual['completed'] ?? false;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              // Toggle completion locally first for immediate UI feedback
              setState(() {
                ritual['completed'] = !completed;
              });
              
              // Show feedback
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(!completed ? '✅ ${ritual['title']} completed!' : '↩️ Unmarked'),
                  duration: const Duration(seconds: 1),
                  backgroundColor: !completed ? const Color(0xFF4ecdc4) : Colors.grey,
                ),
              );
              
              try {
                final docRef = FirebaseFirestore.instance.collection('habits').doc(userId);
                await docRef.set({
                  'daily_rituals': FieldValue.arrayUnion([ritual]),
                  'updated_at': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));
              } catch (e) {
                debugPrint('Ritual update error: $e');
              }
            },
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: completed
                    ? const Color(0xFF4ecdc4)
                    : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: completed
                      ? const Color(0xFF4ecdc4)
                      : Colors.white.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: completed
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            ritual['icon'] ?? '📚',
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ritual['title'] ?? '',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  ritual['subtitle'] ?? '',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFocusButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: const Color(0xFF1a1a2e),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🧘 Guided Focus Session',
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Choose your focus duration:',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildFocusDurationOption(context, 15, '☕'),
                      _buildFocusDurationOption(context, 25, '🎯'),
                      _buildFocusDurationOption(context, 45, '🔥'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '💡 Tip: The Pomodoro technique (25 mins) is scientifically proven to boost focus!',
                    style: TextStyle(color: Colors.white54, fontSize: 12, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF667eea),
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.self_improvement, size: 22),
            SizedBox(width: 12),
            Text(
              'Start Guided Focus Session',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildFocusDurationOption(BuildContext context, int minutes, String emoji) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$emoji Starting $minutes minute focus session...'),
            backgroundColor: const Color(0xFF667eea),
            duration: const Duration(seconds: 2),
          ),
        );
        // TODO: Navigate to actual timer screen when implemented
      },
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 8),
            Text(
              '$minutes min',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // Loading states
  Widget _buildStreakCardLoading() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(child: CircularProgressIndicator(color: Color(0xFFff6b6b))),
    );
  }

  Widget _buildBurnoutCardLoading() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(child: CircularProgressIndicator(color: Color(0xFF4ecdc4))),
    );
  }

  Widget _buildRitualsLoading() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(child: CircularProgressIndicator(color: Color(0xFF667eea))),
    );
  }
  void _useFallbackFeedback(String mood, String userId) {
    final fallbackMessages = {
      'Calm': {
        'emoji': '😌',
        'message': 'Great to hear you\'re feeling calm! This is the perfect mindset for focused learning. Keep up the positive energy!',
        'tip': 'Try tackling a challenging topic while you\'re in this focused state.',
      },
      'Motivated': {
        'emoji': '🔥',
        'message': 'You\'re on fire! Channel this motivation into your studies and you\'ll achieve great things today!',
        'tip': 'Set ambitious goals for today\'s study session.',
      },
      'Anxious': {
        'emoji': '💙',
        'message': 'It\'s okay to feel anxious sometimes. Take a deep breath. Remember, every small step counts towards your goals.',
        'tip': 'Start with an easy topic to build confidence, then gradually increase difficulty.',
      },
      'Stressed': {
        'emoji': '🌟',
        'message': 'I understand you\'re stressed. Let\'s take it one step at a time. Consider a short break or some light revision.',
        'tip': 'Try the Pomodoro technique: 25 mins study, 5 mins break.',
      },
    };
    
    final feedback = fallbackMessages[mood] ?? {
      'emoji': '✨',
      'message': 'Thanks for sharing how you feel. Let\'s make today a productive day!',
      'tip': 'Set small, achievable goals for your study session.',
    };
    
    // Save mood to Firestore
    FirebaseFirestore.instance
        .collection('moods')
        .doc(userId)
        .collection('history')
        .add({
      'mood': mood,
      'timestamp': FieldValue.serverTimestamp(),
      'ai_feedback': feedback['message'],
    });
    
    setState(() {
      _moodFeedback = {...feedback, 'success': true};
      _loadingFeedback = false;
    });
  }

  List<Map<String, dynamic>> _getDefaultRituals() {
    return [
      {
        'title': 'Morning Review',
        'subtitle': '15 min daily recap',
        'completed': false,
        'icon': '📚'
      },
      {
        'title': 'Hydrate',
        'subtitle': '2L Goal',
        'completed': false,
        'icon': '💧'
      },
      {
        'title': 'No Social Media',
        'subtitle': 'Focus block',
        'completed': false,
        'icon': '📵'
      },
    ];
  }
}
