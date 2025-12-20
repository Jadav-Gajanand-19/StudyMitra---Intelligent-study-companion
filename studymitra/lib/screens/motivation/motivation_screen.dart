import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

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
                
                // Streak Card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('streaks')
                        .doc(userId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return _buildStreakCardLoading();
                      }
                      
                      final data = snapshot.data?.data() as Map<String, dynamic>?;
                      final streak = data?['current_streak'] ?? 0;
                      final calendar = data?['calendar'] as Map<String, dynamic>? ?? {};
                      
                      return _buildStreakCard(streak, calendar);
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
              // Toggle completion
              await FirebaseFirestore.instance
                  .collection('habits')
                  .doc(userId)
                  .update({
                'daily_rituals': FieldValue.arrayRemove([ritual]),
              });
              
              ritual['completed'] = !completed;
              
              await FirebaseFirestore.instance
                  .collection('habits')
                  .doc(userId)
                  .update({
                'daily_rituals': FieldValue.arrayUnion([ritual]),
              });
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
        onPressed: () {},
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
