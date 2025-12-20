import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Revision Manager Screen - Spaced repetition and flashcards
/// 
/// Features:
/// - AI-generated revision schedule
/// - Daily revision recommendations
/// - Spaced repetition algorithm
/// - Flashcard integration
class RevisionManagerScreen extends StatefulWidget {
  const RevisionManagerScreen({super.key});

  @override
  State<RevisionManagerScreen> createState() => _RevisionManagerScreenState();
}

class _RevisionManagerScreenState extends State<RevisionManagerScreen> {
  final ApiService _apiService = ApiService();
  bool _generating = false;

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
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Today's Revision
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('revision_plans')
                            .doc(userId)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return _buildLoadingCard();
                          }
                          
                          final data = snapshot.data?.data() as Map<String, dynamic>?;
                          final todaysTopics = List<Map<String, dynamic>>.from(
                            data?['todays_revision'] ?? []
                          );
                          
                          return _buildTodaysRevision(todaysTopics);
                        },
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Revision Schedule
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('revision_plans')
                            .doc(userId)
                            .collection('schedule')
                            .orderBy('next_review_date')
                            .limit(10)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return _buildLoadingCard();
                          }
                          
                          final schedules = snapshot.data!.docs;
                          return _buildRevisionSchedule(schedules);
                        },
                      ),
const SizedBox(height: 20),
                      
                      // Generate Plan Button
                      _buildGenerateButton(userId),
                      
                      const SizedBox(height: 24),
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
            child: Text(
              'Revision Manager',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.info_outline, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaysRevision(List<Map<String, dynamic>> topics) {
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
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFffd93d).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.today, color: Color(0xFFffd93d)),
              ),
              const SizedBox(width: 12),
              const Text(
                "Today's Revision",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (topics.isEmpty)
            const Text(
              'No revision scheduled for today! Generate a revision plan to get started.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            )
          else
            ...topics.map((topic) => _buildRevisionItem(topic)),
        ],
      ),
    );
  }

  Widget _buildRevisionItem(Map<String, dynamic> topic) {
    final subject = topic['subject'] ?? 'Unknown';
    final topicName = topic['topic'] ?? 'Unknown';
    final daysSince = topic['days_since_last_review'] ?? 0;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xFF4ecdc4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.book, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  topicName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subject,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFffd93d).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$daysSince days ago',
                  style: const TextStyle(
                    color: Color(0xFFffd93d),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRevisionSchedule(List<QueryDocumentSnapshot> schedules) {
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
            'Upcoming Reviews',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          if (schedules.isEmpty)
            const Text(
              'No upcoming reviews. Generate a revision plan!',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            )
          else
            ...schedules.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final subject = data['subject'] ?? 'Unknown';
              final topic = data['topic'] ?? 'Unknown';
              final reviewDate = (data['next_review_date'] as Timestamp?)?.toDate();
              final interval = data['interval_days'] ?? 0;
              
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.03),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topic,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            subject,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (reviewDate != null)
                      Text(
                        '${reviewDate.month}/${reviewDate.day}',
                        style: const TextStyle(
                          color: Color(0xFF4ecdc4),
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  Widget _buildGenerateButton(String userId) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _generating ? null : () => _generateRevisionPlan(userId),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF667eea),
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: _generating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_awesome, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Generate AI Revision Plan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: Color(0xFF4ecdc4)),
      ),
    );
  }

  Future<void> _generateRevisionPlan(String userId) async {
    setState(() => _generating = true);
    
    try {
      // Get weak topics from quiz history
      final quizSnapshot = await FirebaseFirestore.instance
          .collection('quiz_history')
          .doc(userId)
          .get();
      
      final weakAreas = List<String>.from(
        quizSnapshot.data()?['weak_areas'] ?? []
      );
      
      // Generate plan via API
      final response = await _apiService.generateRevisionPlan(
        userId: userId,
        weakTopics: weakAreas,
      );
      
      if (response['success'] == true) {
        // Save to Firestore
        final plan = response['plan'] as Map<String, dynamic>;
        
        await FirebaseFirestore.instance
            .collection('revision_plans')
            .doc(userId)
            .set({
          'created_at': FieldValue.serverTimestamp(),
          'todays_revision': plan['today'] ?? [],
        });
        
        // Save schedule items
        final scheduleItems = plan['schedule'] as List<dynamic>? ?? [];
        final batch = FirebaseFirestore.instance.batch();
        
        for (var item in scheduleItems) {
          final docRef = FirebaseFirestore.instance
              .collection('revision_plans')
              .doc(userId)
              .collection('schedule')
              .doc();
          
          batch.set(docRef, {
            ...Map<String, dynamic>.from(item),
            'created_at': FieldValue.serverTimestamp(),
          });
        }
        
        await batch.commit();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Revision plan generated successfully!'),
              backgroundColor: Color(0xFF4ecdc4),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFff6b6b),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _generating = false);
      }
    }
  }
}
