import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Wellness Dashboard - Burnout prevention and mental health monitoring
/// 
/// Features:
/// - Burnout risk meter
/// - Procrastination pattern detection
/// - Confidence achievements
/// - Study intensity tracking
/// - Break recommendations
class WellnessDashboardScreen extends StatefulWidget {
  const WellnessDashboardScreen({super.key});

  @override
  State<WellnessDashboardScreen> createState() => _WellnessDashboardScreenState();
}

class _WellnessDashboardScreenState extends State<WellnessDashboardScreen> {
  final ApiService _apiService = ApiService();
  
  bool _isLoading = true;
  Map<String, dynamic>? _burnoutData;
  Map<String, dynamic>? _procrastinationData;
  Map<String, dynamic>? _confidenceData;

  @override
  void initState() {
    super.initState();
    _loadWellnessData();
  }

  Future<void> _loadWellnessData() async {
    setState(() => _isLoading = true);
    
    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.currentUser?.uid ?? 'demo_user';
    
    try {
      final results = await Future.wait([
        _apiService.checkBurnoutRisk(userId: userId),
        _apiService.checkProcrastination(userId: userId),
        _apiService.buildConfidence(userId: userId),
      ]);
      
      if (mounted) {
        setState(() {
          _burnoutData = results[0];
          _procrastinationData = results[1];
          _confidenceData = results[2];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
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
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Color(0xFF667eea)),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadWellnessData,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              _buildBurnoutMeter(),
                              const SizedBox(height: 20),
                              _buildProcrastinationCard(),
                              const SizedBox(height: 20),
                              _buildConfidenceCard(),
                            ],
                          ),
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
                  'Wellness Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Your mental health matters',
                  style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 14),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF4ecdc4).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.favorite, color: Color(0xFF4ecdc4)),
          ),
        ],
      ),
    );
  }

  Widget _buildBurnoutMeter() {
    final riskLevel = _burnoutData?['risk_level'] ?? 'Low';
    final riskScore = _burnoutData?['risk_score'] ?? 0.2;
    final suggestions = List<String>.from(_burnoutData?['suggestions'] ?? []);
    
    Color riskColor = riskLevel == 'High'
        ? const Color(0xFFff6b6b)
        : riskLevel == 'Medium'
            ? const Color(0xFFffd93d)
            : const Color(0xFF4ecdc4);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: riskColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department, color: riskColor, size: 30),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Burnout Risk',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: riskColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  riskLevel,
                  style: TextStyle(
                    color: riskColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Risk meter
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: riskScore,
              minHeight: 12,
              backgroundColor: Colors.white.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation(riskColor),
            ),
          ),
          const SizedBox(height: 16),
          
          if (suggestions.isNotEmpty) ...[
            const Text(
              '💡 Suggestions:',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...suggestions.take(3).map(
              (suggestion) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(color: Colors.white70)),
                    Expanded(
                      child: Text(
                        suggestion,
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProcrastinationCard() {
    final isDetected = _procrastinationData?['pattern_detected'] ?? false;
    final triggers = List<String>.from(_procrastinationData?['triggers'] ?? []);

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
              Icon(
                isDetected ? Icons.warning_amber : Icons.check_circle,
                color: isDetected ? const Color(0xFFffd93d) : const Color(0xFF4ecdc4),
                size: 30,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isDetected ? 'Procrastination Detected' : 'No Procrastination',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (triggers.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Common Triggers:',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            ...triggers.map(
              (trigger) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFffd93d).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  trigger,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConfidenceCard() {
    final achievements = List<Map<String, dynamic>>.from(
      _confidenceData?['recent_achievements'] ?? []
    );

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
              const Icon(Icons.emoji_events, color: Color(0xFFffd93d), size: 30),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Recent Achievements',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (achievements.isEmpty)
            const Text(
              'Complete activities to unlock achievements!',
              style: TextStyle(color: Colors.white70),
            )
          else
            ...achievements.map((achievement) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFffd93d).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Text('🏆', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        achievement['title'] ?? 'Achievement',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
