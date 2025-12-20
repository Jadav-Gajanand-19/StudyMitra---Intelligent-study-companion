import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';

/// Study Reflection Screen - Post-session review and signal extraction
/// 
/// Features:
/// - Guided reflection prompts
/// - Emotion/difficulty rating
/// - AI extracts learning signals
/// - Feeds insights to other agents
class StudyReflectionScreen extends StatefulWidget {
  final String? subject;
  final String? topic;
  final int? durationMinutes;

  const StudyReflectionScreen({
    super.key,
    this.subject,
    this.topic,
    this.durationMinutes,
  });

  @override
  State<StudyReflectionScreen> createState() => _StudyReflectionScreenState();
}

class _StudyReflectionScreenState extends State<StudyReflectionScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _reflectionController = TextEditingController();
  
  String _selectedMood = 'neutral';
  int _difficultyRating = 3;
  int _confidenceRating = 3;
  bool _isSubmitting = false;
  Map<String, dynamic>? _aiInsights;

  final List<Map<String, dynamic>> _moods = [
    {'key': 'frustrated', 'emoji': '😤', 'label': 'Frustrated'},
    {'key': 'confused', 'emoji': '😕', 'label': 'Confused'},
    {'key': 'neutral', 'emoji': '😐', 'label': 'Neutral'},
    {'key': 'focused', 'emoji': '🎯', 'label': 'Focused'},
    {'key': 'accomplished', 'emoji': '🎉', 'label': 'Great!'},
  ];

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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.subject != null) _buildSessionInfo(),
                      const SizedBox(height: 20),
                      _buildMoodSelector(),
                      const SizedBox(height: 24),
                      _buildRatings(),
                      const SizedBox(height: 24),
                      _buildReflectionInput(),
                      const SizedBox(height: 24),
                      _buildSubmitButton(),
                      if (_aiInsights != null) ...[
                        const SizedBox(height: 24),
                        _buildAIInsights(),
                      ],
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
                  'Study Reflection',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'How did your study session go?',
                  style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 14),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFffd93d).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.sentiment_satisfied_alt, color: Color(0xFFffd93d)),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF667eea).withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.book, color: Color(0xFF667eea)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.subject ?? 'Study Session',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                if (widget.topic != null)
                  Text(widget.topic!, style: TextStyle(color: Colors.white.withOpacity(0.7))),
              ],
            ),
          ),
          if (widget.durationMinutes != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${widget.durationMinutes} min',
                style: const TextStyle(color: Color(0xFF4ecdc4), fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMoodSelector() {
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
            'How are you feeling?',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _moods.map((mood) {
              final isSelected = _selectedMood == mood['key'];
              return GestureDetector(
                onTap: () => setState(() => _selectedMood = mood['key']),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF667eea).withOpacity(0.3) : Colors.white.withOpacity(0.05),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? const Color(0xFF667eea) : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(mood['emoji'], style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      mood['label'],
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white60,
                        fontSize: 11,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRatings() {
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
          _buildRatingRow(
            label: 'Difficulty Level',
            value: _difficultyRating,
            onChanged: (v) => setState(() => _difficultyRating = v),
            lowLabel: 'Easy',
            highLabel: 'Hard',
            color: const Color(0xFFff6b6b),
          ),
          const SizedBox(height: 20),
          _buildRatingRow(
            label: 'Confidence After',
            value: _confidenceRating,
            onChanged: (v) => setState(() => _confidenceRating = v),
            lowLabel: 'Low',
            highLabel: 'High',
            color: const Color(0xFF4ecdc4),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingRow({
    required String label,
    required int value,
    required Function(int) onChanged,
    required String lowLabel,
    required String highLabel,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(lowLabel, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final rating = index + 1;
                  final isSelected = rating <= value;
                  return GestureDetector(
                    onTap: () => onChanged(rating),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isSelected ? color : Colors.white.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$rating',
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white60,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Text(highLabel, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
          ],
        ),
      ],
    );
  }

  Widget _buildReflectionInput() {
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
            'What did you learn?',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Share your thoughts, key takeaways, or areas of confusion',
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _reflectionController,
            maxLines: 5,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Today I learned about...\n\nI found this challenging...\n\nI want to practice more on...',
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white.withOpacity(0.05),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitReflection,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF667eea),
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.psychology),
                  SizedBox(width: 8),
                  Text('Submit Reflection', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
      ),
    );
  }

  Widget _buildAIInsights() {
    final signals = _aiInsights?['signals'] as List? ?? [];
    final feedback = _aiInsights?['feedback'] ?? 'Great job reflecting on your learning!';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF4ecdc4).withOpacity(0.2), const Color(0xFF667eea).withOpacity(0.1)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF4ecdc4).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb, color: Color(0xFFffd93d)),
              SizedBox(width: 12),
              Text(
                'AI Insights',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(feedback, style: const TextStyle(color: Colors.white70, fontSize: 15)),
          if (signals.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Detected Signals:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...signals.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Text('• ', style: TextStyle(color: Color(0xFF4ecdc4))),
                  Expanded(child: Text(s.toString(), style: const TextStyle(color: Colors.white70))),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }

  Future<void> _submitReflection() async {
    if (_reflectionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add some reflection notes'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.currentUser?.uid ?? 'demo_user';

    try {
      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('reflections')
          .doc(userId)
          .set({
        'reflections': FieldValue.arrayUnion([
          {
            'text': _reflectionController.text,
            'mood': _selectedMood,
            'difficulty': _difficultyRating,
            'confidence': _confidenceRating,
            'subject': widget.subject,
            'topic': widget.topic,
            'created_at': DateTime.now().toIso8601String(),
          }
        ]),
      }, SetOptions(merge: true));

      // Submit to AI for signal extraction
      try {
        final response = await _apiService.orchestrateRequest(
          userId: userId,
          action: 'study_reflection',
          message: _reflectionController.text,
          context: {
            'mood': _selectedMood,
            'difficulty': _difficultyRating,
            'confidence': _confidenceRating,
            'subject': widget.subject,
            'topic': widget.topic,
          },
        );

        if (mounted) {
          setState(() {
            _aiInsights = response;
          });
        }
      } catch (_) {
        // Silently continue - AI insights are optional
      }

      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✓ Reflection saved!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
