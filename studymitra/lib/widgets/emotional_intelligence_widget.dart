import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Emotional Intelligence Widget - Shows AI's understanding of user state
/// 
/// Features:
/// - Displays detected emotional state
/// - Shows adapted AI behavior suggestions
/// - Provides personalized encouragement
/// - Updates based on recent interactions
class EmotionalIntelligenceWidget extends StatefulWidget {
  final String userId;
  final String? recentMessage;
  final VoidCallback? onRefresh;

  const EmotionalIntelligenceWidget({
    super.key,
    required this.userId,
    this.recentMessage,
    this.onRefresh,
  });

  @override
  State<EmotionalIntelligenceWidget> createState() => _EmotionalIntelligenceWidgetState();
}

class _EmotionalIntelligenceWidgetState extends State<EmotionalIntelligenceWidget>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  
  EmotionalState _currentState = EmotionalState.neutral;
  String _aiMessage = '';
  bool _isAnalyzing = false;
  bool _showDetails = false;
  
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _analyzeEmotionalState();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _analyzeEmotionalState() async {
    setState(() => _isAnalyzing = true);

    try {
      // Call orchestrator for emotional analysis with timeout
      final response = await _apiService.orchestrateRequest(
        userId: widget.userId,
        action: 'emotional_check',
        message: widget.recentMessage,
        context: {
          'analyze_emotional_state': true,
        },
      ).timeout(const Duration(seconds: 8));

      if (mounted && response['success'] == true) {
        final emotional = response['emotional_analysis'] ?? {};
        final state = emotional['primary_emotion'] ?? 'neutral';
        final message = emotional['supportive_message'] ?? 'Keep going! You\'re doing great.';

        setState(() {
          _currentState = _parseEmotionalState(state);
          _aiMessage = message;
          _isAnalyzing = false;
        });
      } else {
        // Use default fallback
        if (mounted) {
          setState(() {
            _aiMessage = _getDefaultMessage();
            _isAnalyzing = false;
          });
        }
      }
    } catch (e) {
      // Timeout or error - use fallback immediately
      if (mounted) {
        setState(() {
          _aiMessage = _getDefaultMessage();
          _isAnalyzing = false;
        });
      }
    }
  }
  
  String _getDefaultMessage() {
    final messages = [
      'Keep pushing forward! 💪',
      'You\'re making progress, keep it up! 🌟',
      'Stay focused, great things ahead! 🎯',
      'Learning is a journey, enjoy it! 📚',
      'Every step counts. Keep going! 🚀',
    ];
    return messages[DateTime.now().minute % messages.length];
  }

  EmotionalState _parseEmotionalState(String state) {
    switch (state.toLowerCase()) {
      case 'stressed':
      case 'anxious':
        return EmotionalState.stressed;
      case 'frustrated':
      case 'confused':
        return EmotionalState.frustrated;
      case 'motivated':
      case 'excited':
        return EmotionalState.motivated;
      case 'tired':
      case 'exhausted':
        return EmotionalState.tired;
      case 'confident':
      case 'happy':
        return EmotionalState.confident;
      default:
        return EmotionalState.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateInfo = _getStateInfo(_currentState);

    return GestureDetector(
      onTap: () => setState(() => _showDetails = !_showDetails),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              stateInfo.color.withOpacity(0.2),
              stateInfo.color.withOpacity(0.1),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: stateInfo.color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Animated emoji indicator
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: stateInfo.color.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(stateInfo.emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.psychology, color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            'AI Emotional Intelligence',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stateInfo.label,
                        style: TextStyle(
                          color: stateInfo.color,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isAnalyzing)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white54),
                    ),
                  )
                else
                  IconButton(
                    onPressed: _analyzeEmotionalState,
                    icon: const Icon(Icons.refresh, color: Colors.white54),
                    iconSize: 20,
                  ),
              ],
            ),
            
            // Expandable details section
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AI says:',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _aiMessage.isNotEmpty ? _aiMessage : stateInfo.defaultMessage,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: stateInfo.tips.map((tip) => Expanded(
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                        decoration: BoxDecoration(
                          color: stateInfo.color.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tip,
                          style: TextStyle(
                            color: stateInfo.color,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )).toList(),
                  ),
                ],
              ),
              crossFadeState: _showDetails ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 200),
            ),
            
            // Tap hint
            if (!_showDetails)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Tap for details',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.4),
                        fontSize: 11,
                      ),
                    ),
                    Icon(Icons.expand_more, color: Colors.white.withOpacity(0.4), size: 16),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  StateInfo _getStateInfo(EmotionalState state) {
    switch (state) {
      case EmotionalState.stressed:
        return StateInfo(
          emoji: '😰',
          label: 'Feeling Stressed',
          color: const Color(0xFFe74c3c),
          defaultMessage: 'Take a deep breath. You\'ve got this! Try a short break.',
          tips: ['🧘 Breathe', '🚶 Walk', '🎵 Music'],
        );
      case EmotionalState.frustrated:
        return StateInfo(
          emoji: '😤',
          label: 'A Bit Frustrated',
          color: const Color(0xFFff6b6b),
          defaultMessage: 'Challenging topics are normal! Let\'s break it down together.',
          tips: ['❓ Ask AI', '📝 Review', '🔄 Try Again'],
        );
      case EmotionalState.motivated:
        return StateInfo(
          emoji: '🔥',
          label: 'Highly Motivated',
          color: const Color(0xFF4ecdc4),
          defaultMessage: 'Amazing energy! Channel this into learning something challenging.',
          tips: ['🎯 Focus', '💪 Push', '🏆 Win'],
        );
      case EmotionalState.tired:
        return StateInfo(
          emoji: '😴',
          label: 'Feeling Tired',
          color: const Color(0xFF9b59b6),
          defaultMessage: 'Rest is important for learning. Consider a power nap or break.',
          tips: ['💤 Rest', '☕ Refresh', '🎮 Relax'],
        );
      case EmotionalState.confident:
        return StateInfo(
          emoji: '😎',
          label: 'Feeling Confident',
          color: const Color(0xFF6bcf63),
          defaultMessage: 'Great confidence! Perfect time to tackle harder problems.',
          tips: ['🚀 Challenge', '📈 Level Up', '🎯 Practice'],
        );
      case EmotionalState.neutral:
      default:
        return StateInfo(
          emoji: '😊',
          label: 'Ready to Learn',
          color: const Color(0xFF667eea),
          defaultMessage: 'You\'re in a good headspace for learning. Let\'s make progress!',
          tips: ['📚 Study', '✅ Focus', '🌟 Grow'],
        );
    }
  }
}

enum EmotionalState {
  stressed,
  frustrated,
  motivated,
  tired,
  confident,
  neutral,
}

class StateInfo {
  final String emoji;
  final String label;
  final Color color;
  final String defaultMessage;
  final List<String> tips;

  StateInfo({
    required this.emoji,
    required this.label,
    required this.color,
    required this.defaultMessage,
    required this.tips,
  });
}
