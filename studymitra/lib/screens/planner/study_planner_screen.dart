import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Study Planner Screen - Weekly schedule management
/// 
/// Features:
/// - AI-generated study plan from Planner Agent
/// - Dynamic data from Firestore
/// - Upcoming exams with real countdown
/// - Create plan with API integration
class StudyPlannerScreen extends StatefulWidget {
  const StudyPlannerScreen({super.key});

  @override
  State<StudyPlannerScreen> createState() => _StudyPlannerScreenState();
}

class _StudyPlannerScreenState extends State<StudyPlannerScreen> {
  final ApiService _apiService = ApiService();
  bool _isGenerating = false;

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userId = authService.currentUser?.uid ?? 'demo_user';

    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1a1a2e),
        title: const Text('Study Planner', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => _showCreatePlanDialog(context, userId),
            tooltip: 'Create New Plan',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // This week card - Dynamic from Firestore
          _buildWeekPlanCard(userId),
          const SizedBox(height: 16),
          
          // Upcoming exams - Dynamic from Firestore
          _buildExamsCard(userId),
          const SizedBox(height: 16),

          // Generate AI Plan Button
          _buildGeneratePlanButton(userId),
        ],
      ),
    );
  }

  Widget _buildWeekPlanCard(String userId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('study_plans')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        List<Map<String, dynamic>> weekPlan = [];
        int totalHours = 0;

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          final currentPlan = data?['current_plan'] as List<dynamic>?;
          if (currentPlan != null) {
            weekPlan = currentPlan.cast<Map<String, dynamic>>();
            totalHours = data?['total_hours'] ?? weekPlan.length * 2;
          }
        }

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'This Week',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF667eea).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer, size: 16, color: Color(0xFF667eea)),
                        const SizedBox(width: 4),
                        Text(
                          '$totalHours hours planned',
                          style: const TextStyle(color: Color(0xFF667eea), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (weekPlan.isEmpty)
                _buildEmptyPlanMessage()
              else
                ...weekPlan.map((plan) => _buildDayPlanTile(plan)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyPlanMessage() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.calendar_today, size: 48, color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text(
            'No study plan yet',
            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap "Generate AI Plan" below to create one',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildDayPlanTile(Map<String, dynamic> plan) {
    final day = plan['day'] ?? 'Day';
    final subject = plan['subject'] ?? 'Subject';
    final topic = plan['topic'] ?? 'Topic';
    final time = plan['time'] ?? '10:00 AM';
    final color = _getSubjectColor(subject);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                day.toString().substring(0, 1),
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$subject: $topic',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$day • $time',
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.play_circle_fill, color: color, size: 32),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Starting $subject session...')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildExamsCard(String userId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('user_profile')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        List<Map<String, dynamic>> exams = [];

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          final examsList = data?['exams'] as List<dynamic>?;
          if (examsList != null) {
            exams = examsList.cast<Map<String, dynamic>>();
          }
        }

        // Fallback sample exams if none exist
        if (exams.isEmpty) {
          final now = DateTime.now();
          exams = [
            {'subject': 'Mathematics', 'date': now.add(const Duration(days: 5)).toIso8601String()},
            {'subject': 'Physics', 'date': now.add(const Duration(days: 12)).toIso8601String()},
            {'subject': 'Chemistry', 'date': now.add(const Duration(days: 20)).toIso8601String()},
          ];
        }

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
                'Upcoming Exams',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ...exams.map((exam) {
                final subject = exam['subject'] ?? 'Subject';
                final dateStr = exam['date'];
                DateTime examDate;
                try {
                  examDate = DateTime.parse(dateStr);
                } catch (_) {
                  examDate = DateTime.now().add(const Duration(days: 7));
                }
                final daysLeft = examDate.difference(DateTime.now()).inDays;
                return _buildExamTile(subject, examDate, daysLeft);
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildExamTile(String subject, DateTime date, int daysLeft) {
    final color = daysLeft < 7 ? const Color(0xFFe74c3c) : const Color(0xFFffd93d);
    final dateFormatted = '${date.day}/${date.month}/${date.year}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$daysLeft',
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dateFormatted,
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$daysLeft days left',
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratePlanButton(String userId) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isGenerating ? null : () => _generatePlan(userId),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isGenerating 
                  ? [Colors.grey.shade700, Colors.grey.shade600]
                  : [const Color(0xFF667eea), const Color(0xFF764ba2)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isGenerating)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
              else
                const Icon(Icons.auto_awesome, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                _isGenerating ? 'Generating Plan...' : 'Generate AI Study Plan',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _generatePlan(String userId) async {
    setState(() => _isGenerating = true);

    try {
      // Call the Planner Agent API
      final response = await _apiService.createStudyPlan(
        subjects: ['Mathematics', 'Physics', 'Chemistry', 'Biology'],
        examDates: {
          'Mathematics': DateTime.now().add(const Duration(days: 14)).toIso8601String().split('T')[0],
          'Physics': DateTime.now().add(const Duration(days: 21)).toIso8601String().split('T')[0],
        },
        userId: userId,
      );

      // Parse the plan and save to Firestore
      final schedule = response['schedule'] as List? ?? [];
      final planItems = schedule.map((item) {
        return {
          'day': item['day'] ?? 'Day',
          'subject': item['subject'] ?? 'Subject',
          'topic': item['topic'] ?? item['focus'] ?? 'Topic',
          'time': item['time'] ?? item['start_time'] ?? '10:00 AM',
        };
      }).toList();

      await FirebaseFirestore.instance
          .collection('study_plans')
          .doc(userId)
          .set({
        'current_plan': planItems,
        'total_hours': planItems.length * 2,
        'generated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ AI Study Plan generated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating plan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    if (mounted) {
      setState(() => _isGenerating = false);
    }
  }

  void _showCreatePlanDialog(BuildContext context, String userId) {
    showDialog(
      context: context,
      builder: (context) => _CreatePlanDialog(
        onGenerate: (subjects, examDates) async {
          Navigator.pop(context);
          setState(() => _isGenerating = true);
          
          try {
            final response = await _apiService.createStudyPlan(
              subjects: subjects,
              examDates: examDates,
              userId: userId,
            );

            final schedule = response['schedule'] as List? ?? [];
            final planItems = schedule.map((item) {
              return {
                'day': item['day'] ?? 'Day',
                'subject': item['subject'] ?? 'Subject',
                'topic': item['topic'] ?? item['focus'] ?? 'Topic',
                'time': item['time'] ?? '10:00 AM',
              };
            }).toList();

            await FirebaseFirestore.instance
                .collection('study_plans')
                .doc(userId)
                .set({
              'current_plan': planItems,
              'total_hours': planItems.length * 2,
              'generated_at': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✓ Custom study plan created!'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
              );
            }
          }

          if (mounted) setState(() => _isGenerating = false);
        },
      ),
    );
  }

  Color _getSubjectColor(String subject) {
    switch (subject.toLowerCase()) {
      case 'mathematics':
      case 'math':
        return const Color(0xFF667eea);
      case 'physics':
        return const Color(0xFF4ecdc4);
      case 'chemistry':
        return const Color(0xFFff6b6b);
      case 'biology':
        return const Color(0xFF6bcf63);
      default:
        return const Color(0xFFffd93d);
    }
  }
}

class _CreatePlanDialog extends StatefulWidget {
  final Future<void> Function(List<String> subjects, Map<String, String> examDates) onGenerate;

  const _CreatePlanDialog({required this.onGenerate});
  
  @override
  State<_CreatePlanDialog> createState() => _CreatePlanDialogState();
}

class _CreatePlanDialogState extends State<_CreatePlanDialog> {
  final List<String> selectedSubjects = [];
  final Map<String, String> examDates = {};
  
  final List<String> availableSubjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'History',
  ];
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1a1a2e),
      title: const Text('Create Study Plan', style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select Subjects:', style: TextStyle(color: Colors.white.withOpacity(0.8))),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: availableSubjects.map((subject) {
                return FilterChip(
                  label: Text(subject),
                  selected: selectedSubjects.contains(subject),
                  selectedColor: const Color(0xFF667eea).withOpacity(0.3),
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selectedSubjects.contains(subject) ? Colors.white : Colors.black87,
                  ),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        selectedSubjects.add(subject);
                        examDates[subject] = DateTime.now()
                            .add(const Duration(days: 14))
                            .toIso8601String()
                            .split('T')[0];
                      } else {
                        selectedSubjects.remove(subject);
                        examDates.remove(subject);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: selectedSubjects.isEmpty
              ? null
              : () => widget.onGenerate(selectedSubjects, examDates),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF667eea),
          ),
          child: const Text('Generate Plan'),
        ),
      ],
    );
  }
}
