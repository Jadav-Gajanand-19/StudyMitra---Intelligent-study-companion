import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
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
                  Row(
                    children: [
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
                      const SizedBox(width: 8),
                      // Add plan button
                      GestureDetector(
                        onTap: () => _showSubjectHoursDialog(context, userId),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF667eea),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.add, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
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
            tooltip: 'Watch on YouTube',
            onPressed: () async {
              // Show loading indicator
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Finding best video...'),
                  duration: Duration(seconds: 1),
                ),
              );
              
              try {
                // Try to get the best video from our backend
                final response = await _apiService.searchYouTubeVideo(
                  subject: subject,
                  topic: topic,
                );
                
                String videoUrl;
                if (response['success'] == true && response['video_url'] != null) {
                  videoUrl = response['video_url'];
                } else {
                  // Fallback to search URL sorted by view count
                  final searchQuery = Uri.encodeComponent('$subject $topic tutorial');
                  videoUrl = 'https://www.youtube.com/results?search_query=$searchQuery&sp=CAMSAhAB';
                }
                
                final uri = Uri.parse(videoUrl);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not open YouTube')),
                    );
                  }
                }
              } catch (e) {
                // Fallback to direct search
                final searchQuery = Uri.encodeComponent('$subject $topic tutorial');
                final fallbackUrl = 'https://www.youtube.com/results?search_query=$searchQuery&sp=CAMSAhAB';
                
                try {
                  final uri = Uri.parse(fallbackUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                } catch (_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              }
            },
          ),
        ],
      ),
    );
  }

  /// Shows popup to select subjects and hours based on user's exam type
  void _showSubjectHoursDialog(BuildContext context, String userId) async {
    // Get user's exam type from Firestore
    String examType = 'General';
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      if (userDoc.exists) {
        examType = userDoc.data()?['examType'] ?? 'General';
      }
    } catch (e) {
      debugPrint('Error fetching exam type: $e');
    }

    // Get subjects based on exam type
    final subjects = _getSubjectsForExam(examType);
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => _SubjectHoursDialog(
        subjects: subjects,
        examType: examType,
        onGeneratePlan: (subjectHours) async {
          Navigator.pop(context);
          await _generatePlanWithHours(userId, subjectHours);
        },
      ),
    );
  }

  List<String> _getSubjectsForExam(String examType) {
    final examSubjects = {
      'JEE Main': ['Physics', 'Chemistry', 'Mathematics'],
      'JEE Advanced': ['Physics', 'Chemistry', 'Mathematics'],
      'NEET': ['Physics', 'Chemistry', 'Biology'],
      'GATE': ['Physics', 'Chemistry', 'Mathematics', 'Computer Science'],
      'SAT': ['Mathematics', 'Reading', 'Writing'],
      'ACT': ['Mathematics', 'Science', 'English', 'Reading'],
      'CBSE 12th': ['Physics', 'Chemistry', 'Mathematics', 'Biology', 'Computer Science'],
      'ISC 12th': ['Physics', 'Chemistry', 'Mathematics', 'Biology', 'Computer Science'],
      'General': ['Physics', 'Chemistry', 'Mathematics', 'Biology', 'Computer Science'],
    };
    return examSubjects[examType] ?? examSubjects['General']!;
  }

  Future<void> _generatePlanWithHours(String userId, Map<String, int> subjectHours) async {
    setState(() => _isGenerating = true);
    
    try {
      // Calculate total hours
      int totalHours = subjectHours.values.fold(0, (sum, hours) => sum + hours);
      
      // Generate plan using API
      final result = await _apiService.createStudyPlan(
        subjects: subjectHours.keys.toList(),
        examDates: {}, // Optional
        userId: userId,
        dailyHours: totalHours ~/ 7, // Average per day
        preferredSlots: ['morning', 'evening'],
      );

      List<Map<String, String>> weekPlan = [];
      
      if (result['success'] == true && result['plan'] != null) {
        final planData = result['plan'];
        if (planData is List) {
          weekPlan = planData.map((item) => Map<String, String>.from(
            (item as Map).map((k, v) => MapEntry(k.toString(), v.toString()))
          )).toList();
        }
      }
      
      // Fallback if API fails
      if (weekPlan.isEmpty) {
        weekPlan = _generateFallbackPlanWithHours(subjectHours);
      }

      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('study_plans')
          .doc(userId)
          .set({
        'current_plan': weekPlan,
        'total_hours': totalHours,
        'subject_hours': subjectHours,
        'created_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Study plan created successfully!'),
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
  }

  List<Map<String, String>> _generateFallbackPlanWithHours(Map<String, int> subjectHours) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final times = ['9:00 AM', '11:00 AM', '2:00 PM', '4:00 PM', '6:00 PM'];
    final topics = {
      'Mathematics': ['Algebra', 'Calculus', 'Trigonometry', 'Statistics', 'Geometry'],
      'Physics': ['Mechanics', 'Thermodynamics', 'Optics', 'Electromagnetism', 'Waves'],
      'Chemistry': ['Organic Chemistry', 'Inorganic Chemistry', 'Physical Chemistry', 'Electrochemistry', 'Polymers'],
      'Biology': ['Cell Biology', 'Genetics', 'Ecology', 'Human Physiology', 'Plant Biology'],
      'Computer Science': ['Algorithms', 'Data Structures', 'Databases', 'Networks', 'OS'],
    };
    
    List<Map<String, String>> plan = [];
    int dayIndex = 0;
    int timeIndex = 0;
    
    // Distribute sessions based on hours allocated
    for (var entry in subjectHours.entries) {
      final subject = entry.key;
      final hours = entry.value;
      final sessions = (hours / 2).ceil(); // 2-hour sessions
      
      final subjectTopics = topics[subject] ?? ['Topic 1', 'Topic 2', 'Topic 3'];
      
      for (int i = 0; i < sessions && plan.length < 14; i++) {
        plan.add({
          'day': days[dayIndex % days.length],
          'subject': subject,
          'topic': subjectTopics[i % subjectTopics.length],
          'time': times[timeIndex % times.length],
        });
        
        timeIndex++;
        if (timeIndex % 2 == 0) dayIndex++;
      }
    }
    
    return plan;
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
                    'Upcoming Exams',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: Color(0xFF667eea)),
                    onPressed: () => _showAddExamDialog(context, userId),
                    tooltip: 'Add Exam',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (exams.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.event_note, size: 48, color: Colors.white.withOpacity(0.3)),
                      const SizedBox(height: 12),
                      Text(
                        'No exams scheduled',
                        style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap + to add an exam date',
                        style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
                      ),
                    ],
                  ),
                )
              else
                ...exams.map((exam) {
                  final subject = exam['subject'] ?? 'Exam';
                  final dateStr = exam['date'];
                  DateTime examDate;
                  try {
                    examDate = DateTime.parse(dateStr);
                  } catch (_) {
                    examDate = DateTime.now().add(const Duration(days: 7));
                  }
                  final daysLeft = examDate.difference(DateTime.now()).inDays;
                  return _buildExamTile(subject, examDate, daysLeft, userId, exam);
                }),
            ],
          ),
        );
      },
    );
  }

  void _showAddExamDialog(BuildContext context, String userId) {
    final nameController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 7));
    List<String> selectedSubjects = [];
    double dailyHours = 4.0;
    bool generatePlan = true;
    
    final availableSubjects = [
      'Mathematics', 'Physics', 'Chemistry', 'Biology', 
      'English', 'History', 'Computer Science', 'Economics'
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1a1a2e),
          title: const Text('Add Exam', style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Exam Name
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Exam Name',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                    hintText: 'e.g., NEET 2025, JEE Main',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Color(0xFF667eea)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Exam Date Picker
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      builder: (context, child) {
                        return Theme(
                          data: ThemeData.dark().copyWith(
                            colorScheme: const ColorScheme.dark(
                              primary: Color(0xFF667eea),
                              surface: Color(0xFF1a1a2e),
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Color(0xFF667eea)),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Exam Date',
                              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
                            ),
                            Text(
                              '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          '${selectedDate.difference(DateTime.now()).inDays} days',
                          style: const TextStyle(color: Color(0xFF4ecdc4), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Subject Selection
                Text('Subjects for this exam:', style: TextStyle(color: Colors.white.withOpacity(0.8))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: availableSubjects.map((subject) {
                    final isSelected = selectedSubjects.contains(subject);
                    return FilterChip(
                      label: Text(subject),
                      selected: isSelected,
                      selectedColor: const Color(0xFF667eea).withOpacity(0.3),
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontSize: 12,
                      ),
                      onSelected: (selected) {
                        setDialogState(() {
                          if (selected) {
                            selectedSubjects.add(subject);
                          } else {
                            selectedSubjects.remove(subject);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                
                const SizedBox(height: 20),
                
                // Daily Study Hours
                Row(
                  children: [
                    Text('Daily study: ', style: TextStyle(color: Colors.white.withOpacity(0.7))),
                    Text('${dailyHours.round()} hrs', style: const TextStyle(color: Color(0xFF4ecdc4), fontWeight: FontWeight.bold)),
                  ],
                ),
                Slider(
                  value: dailyHours,
                  min: 2,
                  max: 10,
                  divisions: 8,
                  activeColor: const Color(0xFF667eea),
                  inactiveColor: Colors.white24,
                  onChanged: (value) => setDialogState(() => dailyHours = value),
                ),
                
                // Generate Plan Checkbox
                Row(
                  children: [
                    Checkbox(
                      value: generatePlan,
                      activeColor: const Color(0xFF667eea),
                      onChanged: (value) => setDialogState(() => generatePlan = value ?? true),
                    ),
                    Expanded(
                      child: Text(
                        'Auto-generate study plan for this exam',
                        style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                      ),
                    ),
                  ],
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
              onPressed: () async {
                if (nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter an exam name')),
                  );
                  return;
                }
                if (selectedSubjects.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please select at least one subject')),
                  );
                  return;
                }
                Navigator.pop(context);
                await _saveExamWithPlan(
                  userId, 
                  nameController.text.trim(), 
                  selectedDate,
                  selectedSubjects,
                  dailyHours.round(),
                  generatePlan,
                );
              },
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF667eea)),
              child: Text(generatePlan ? 'Save & Generate Plan' : 'Save Exam'),
            ),
          ],
        ),
      ),
    );
  }
  
  Future<void> _saveExamWithPlan(
    String userId, 
    String examName, 
    DateTime examDate,
    List<String> subjects,
    int dailyHours,
    bool generatePlan,
  ) async {
    setState(() => _isGenerating = true);
    
    try {
      // Save exam to Firestore
      final examRef = FirebaseFirestore.instance
          .collection('user_profile')
          .doc(userId)
          .collection('exams')
          .doc();
      
      final examData = {
        'id': examRef.id,
        'name': examName,
        'date': Timestamp.fromDate(examDate),
        'subjects': subjects,
        'daily_hours': dailyHours,
        'created_at': FieldValue.serverTimestamp(),
      };
      
      await examRef.set(examData);
      
      // Also store in study_plans for agent access
      await FirebaseFirestore.instance
          .collection('study_plans')
          .doc(userId)
          .set({
        'exams': FieldValue.arrayUnion([{
          'name': examName,
          'date': examDate.toIso8601String(),
          'subjects': subjects,
        }]),
      }, SetOptions(merge: true));
      
      if (generatePlan) {
        // Get all existing exams for prioritization
        final existingExams = await FirebaseFirestore.instance
            .collection('user_profile')
            .doc(userId)
            .collection('exams')
            .orderBy('date')
            .get();
        
        // Build exam dates map for planner
        Map<String, String> allExamDates = {};
        for (var exam in existingExams.docs) {
          final data = exam.data();
          final date = (data['date'] as Timestamp).toDate();
          for (var subject in (data['subjects'] as List? ?? [])) {
            allExamDates[subject.toString()] = date.toIso8601String().split('T')[0];
          }
        }
        
        // Call Planner Agent with all exams
        final response = await _apiService.createStudyPlan(
          subjects: subjects,
          examDates: allExamDates,
          userId: userId,
          dailyHours: dailyHours,
          preferredSlots: ['morning', 'evening'],
        );
        
        if (response['success'] != false) {
          final schedule = response['schedule'] as List? ?? [];
          final planItems = schedule.map((item) {
            return {
              'day': item['day'] ?? 'Day',
              'subject': item['subject'] ?? 'Subject',
              'topic': item['topic'] ?? item['focus'] ?? 'Topic',
              'time': item['time'] ?? '10:00 AM',
              'duration': item['duration'] ?? '90 min',
              'exam': examName,
            };
          }).toList();
          
          await FirebaseFirestore.instance
              .collection('study_plans')
              .doc(userId)
              .set({
            'current_plan': planItems,
            'total_hours': dailyHours * 7,
            'generated_at': FieldValue.serverTimestamp(),
            'active_exam': examName,
            'active_subjects': subjects,
          }, SetOptions(merge: true));
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('✓ Exam added & study plan generated for $examName!'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✓ Exam saved!'), backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
    
    if (mounted) setState(() => _isGenerating = false);
  }

  Future<void> _saveExam(String userId, String examName, DateTime examDate) async {
    try {
      await FirebaseFirestore.instance
          .collection('user_profile')
          .doc(userId)
          .set({
        'exams': FieldValue.arrayUnion([
          {
            'subject': examName,
            'date': examDate.toIso8601String(),
          }
        ]),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ "$examName" exam added!'),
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
  }

  Widget _buildExamTile(String subject, DateTime date, int daysLeft, String userId, Map<String, dynamic> exam) {
    final color = daysLeft < 7 ? const Color(0xFFe74c3c) : const Color(0xFFffd93d);
    final dateFormatted = '${date.day}/${date.month}/${date.year}';

    return GestureDetector(
      onLongPress: () => _showDeleteExamDialog(context, userId, exam),
      child: Container(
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
            const SizedBox(width: 8),
            // Delete button - visible for easy access
            IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red.withOpacity(0.7), size: 22),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              tooltip: 'Delete exam',
              onPressed: () => _showDeleteExamDialog(context, userId, exam),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteExamDialog(BuildContext context, String userId, Map<String, dynamic> exam) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: const Text('Delete Exam?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to remove "${exam['subject']}"?',
          style: TextStyle(color: Colors.white.withOpacity(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteExam(userId, exam);
            },
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFe74c3c)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteExam(String userId, Map<String, dynamic> exam) async {
    try {
      await FirebaseFirestore.instance
          .collection('user_profile')
          .doc(userId)
          .update({
        'exams': FieldValue.arrayRemove([exam]),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ "${exam['subject']}" removed'),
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
      // Fetch user's exams from Firestore
      List<String> subjects = [];
      Map<String, String> examDates = {};
      
      final userDoc = await FirebaseFirestore.instance
          .collection('user_profile')
          .doc(userId)
          .get();
      
      if (userDoc.exists) {
        final data = userDoc.data();
        final examsList = data?['exams'] as List<dynamic>?;
        
        if (examsList != null && examsList.isNotEmpty) {
          for (var exam in examsList) {
            final subject = exam['subject'] as String?;
            final date = exam['date'] as String?;
            if (subject != null) {
              subjects.add(subject);
              if (date != null) {
                examDates[subject] = date.split('T')[0];
              }
            }
          }
        }
      }
      
      // Fallback to default subjects if no exams scheduled
      if (subjects.isEmpty) {
        subjects = ['Mathematics', 'Physics', 'Chemistry', 'Biology'];
        examDates = {
          'Mathematics': DateTime.now().add(const Duration(days: 14)).toIso8601String().split('T')[0],
          'Physics': DateTime.now().add(const Duration(days: 21)).toIso8601String().split('T')[0],
        };
      }
      
      List<Map<String, String>> planItems = [];
      
      try {
        // Call the Planner Agent API with timeout
        final response = await _apiService.createStudyPlan(
          subjects: subjects,
          examDates: examDates,
          userId: userId,
        ).timeout(const Duration(seconds: 15));

        // Parse the plan and save to Firestore
        final schedule = response['schedule'] as List? ?? [];
        planItems = schedule.map((item) {
          return {
            'day': (item['day'] ?? 'Day').toString(),
            'subject': (item['subject'] ?? 'Subject').toString(),
            'topic': (item['topic'] ?? item['focus'] ?? 'Topic').toString(),
            'time': (item['time'] ?? item['start_time'] ?? '10:00 AM').toString(),
          };
        }).toList();
      } catch (e) {
        // API failed or timed out - generate fallback plan
        debugPrint('API failed, using fallback plan: $e');
      }
      
      // If API returned empty or failed, generate fallback plan
      if (planItems.isEmpty) {
        planItems = _generateFallbackPlan(subjects);
      }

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
          SnackBar(
            content: Text('✓ Study Plan generated for ${subjects.length} subjects!'),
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
  
  List<Map<String, String>> _generateFallbackPlan(List<String> subjects) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final times = ['9:00 AM', '11:00 AM', '2:00 PM', '4:00 PM'];
    final topics = {
      'Mathematics': ['Algebra', 'Calculus', 'Trigonometry', 'Statistics'],
      'Physics': ['Mechanics', 'Thermodynamics', 'Optics', 'Electromagnetism'],
      'Chemistry': ['Organic Chemistry', 'Inorganic Chemistry', 'Physical Chemistry', 'Electrochemistry'],
      'Biology': ['Cell Biology', 'Genetics', 'Ecology', 'Human Physiology'],
    };
    
    List<Map<String, String>> plan = [];
    int topicIndex = 0;
    
    for (int i = 0; i < days.length; i++) {
      for (int j = 0; j < 2 && plan.length < 14; j++) {
        final subjectIndex = (i + j) % subjects.length;
        final subject = subjects[subjectIndex];
        final subjectTopics = topics[subject] ?? ['Topic ${topicIndex + 1}'];
        final topic = subjectTopics[topicIndex % subjectTopics.length];
        
        plan.add({
          'day': days[i],
          'subject': subject,
          'topic': topic,
          'time': times[j % times.length],
        });
        
        topicIndex++;
      }
    }
    
    return plan;
  }

  void _showCreatePlanDialog(BuildContext context, String userId) {
    showDialog(
      context: context,
      builder: (context) => _CreatePlanDialog(
        onGenerate: (subjects, examDates, dailyHours, preferredSlots) async {
          Navigator.pop(context);
          setState(() => _isGenerating = true);
          
          try {
            // Store user preferences to Firestore
            await FirebaseFirestore.instance
                .collection('study_plans')
                .doc(userId)
                .set({
              'user_preferences': {
                'subjects': subjects,
                'exam_dates': examDates,
                'daily_hours': dailyHours,
                'preferred_slots': preferredSlots,
                'updated_at': FieldValue.serverTimestamp(),
              },
            }, SetOptions(merge: true));
            
            final response = await _apiService.createStudyPlan(
              subjects: subjects,
              examDates: examDates,
              userId: userId,
              dailyHours: dailyHours,
              preferredSlots: preferredSlots,
            );

            final schedule = response['schedule'] as List? ?? [];
            final planItems = schedule.map((item) {
              return {
                'day': item['day'] ?? 'Day',
                'subject': item['subject'] ?? 'Subject',
                'topic': item['topic'] ?? item['focus'] ?? 'Topic',
                'time': item['time'] ?? '10:00 AM',
                'duration': item['duration'] ?? '90 min',
              };
            }).toList();

            await FirebaseFirestore.instance
                .collection('study_plans')
                .doc(userId)
                .set({
              'current_plan': planItems,
              'total_hours': dailyHours * 7, // Weekly hours
              'generated_at': FieldValue.serverTimestamp(),
              'active_subjects': subjects,
            }, SetOptions(merge: true));

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✓ Personalized study plan created!'),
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
  final Future<void> Function(
    List<String> subjects, 
    Map<String, String> examDates,
    int dailyHours,
    List<String> preferredSlots,
  ) onGenerate;

  const _CreatePlanDialog({required this.onGenerate});
  
  @override
  State<_CreatePlanDialog> createState() => _CreatePlanDialogState();
}

class _CreatePlanDialogState extends State<_CreatePlanDialog> {
  final List<String> selectedSubjects = [];
  final Map<String, String> examDates = {};
  final TextEditingController _customSubjectController = TextEditingController();
  bool _showCustomField = false;
  
  // Study preferences
  double _dailyHours = 4.0;
  final List<String> _selectedTimeSlots = ['morning', 'evening'];
  final List<String> _availableTimeSlots = ['morning', 'afternoon', 'evening', 'night'];
  
  final List<String> availableSubjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'History',
    'Computer Science',
    'Economics',
    'Geography',
  ];
  
  @override
  void dispose() {
    _customSubjectController.dispose();
    super.dispose();
  }
  
  void _addCustomSubject() {
    final customSubject = _customSubjectController.text.trim();
    if (customSubject.isNotEmpty && !selectedSubjects.contains(customSubject)) {
      setState(() {
        selectedSubjects.add(customSubject);
        examDates[customSubject] = DateTime.now()
            .add(const Duration(days: 14))
            .toIso8601String()
            .split('T')[0];
        _customSubjectController.clear();
        _showCustomField = false;
      });
    }
  }
  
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
              children: [
                ...availableSubjects.map((subject) {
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
                }),
                // "Other" chip for custom subjects
                FilterChip(
                  label: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 16),
                      SizedBox(width: 4),
                      Text('Other'),
                    ],
                  ),
                  selected: _showCustomField,
                  selectedColor: const Color(0xFF4ecdc4).withOpacity(0.3),
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: _showCustomField ? Colors.white : Colors.black87,
                  ),
                  onSelected: (selected) {
                    setState(() => _showCustomField = selected);
                  },
                ),
              ],
            ),
            
            // Custom subject input field
            if (_showCustomField) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customSubjectController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Enter custom subject...',
                        hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onSubmitted: (_) => _addCustomSubject(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: Color(0xFF4ecdc4)),
                    onPressed: _addCustomSubject,
                  ),
                ],
              ),
            ],
            
            // Show selected custom subjects as removable chips
            if (selectedSubjects.any((s) => !availableSubjects.contains(s))) ...[
              const SizedBox(height: 12),
              Text('Custom Subjects:', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: selectedSubjects.where((s) => !availableSubjects.contains(s)).map((custom) {
                  return Chip(
                    label: Text(custom),
                    backgroundColor: const Color(0xFF4ecdc4).withOpacity(0.3),
                    labelStyle: const TextStyle(color: Colors.white),
                    deleteIcon: const Icon(Icons.close, size: 16, color: Colors.white70),
                    onDeleted: () {
                      setState(() {
                        selectedSubjects.remove(custom);
                        examDates.remove(custom);
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            
            // Study Preferences Section
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.schedule, color: Color(0xFF667eea), size: 18),
                      SizedBox(width: 8),
                      Text('Study Preferences', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Daily Hours Slider
                  Row(
                    children: [
                      Text('Daily Hours: ', style: TextStyle(color: Colors.white.withOpacity(0.7))),
                      Text('${_dailyHours.round()} hrs', style: const TextStyle(color: Color(0xFF4ecdc4), fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: _dailyHours,
                    min: 2,
                    max: 10,
                    divisions: 8,
                    activeColor: const Color(0xFF667eea),
                    inactiveColor: Colors.white24,
                    label: '${_dailyHours.round()} hours',
                    onChanged: (value) => setState(() => _dailyHours = value),
                  ),
                  
                  const SizedBox(height: 12),
                  Text('Preferred Study Time:', style: TextStyle(color: Colors.white.withOpacity(0.7))),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _availableTimeSlots.map((slot) {
                      final isSelected = _selectedTimeSlots.contains(slot);
                      final icons = {'morning': Icons.wb_sunny, 'afternoon': Icons.wb_cloudy, 'evening': Icons.nights_stay, 'night': Icons.dark_mode};
                      return FilterChip(
                        avatar: Icon(icons[slot], size: 16, color: isSelected ? Colors.white : Colors.black54),
                        label: Text(slot[0].toUpperCase() + slot.substring(1)),
                        selected: isSelected,
                        selectedColor: const Color(0xFF667eea).withOpacity(0.4),
                        checkmarkColor: Colors.white,
                        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedTimeSlots.add(slot);
                            } else if (_selectedTimeSlots.length > 1) {
                              _selectedTimeSlots.remove(slot);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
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
              : () => widget.onGenerate(
                  selectedSubjects, 
                  examDates, 
                  _dailyHours.round(), 
                  _selectedTimeSlots,
                ),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF667eea),
          ),
          child: const Text('Generate Plan'),
        ),
      ],
    );
  }
}

/// Dialog for selecting subjects and hours based on exam type
class _SubjectHoursDialog extends StatefulWidget {
  final List<String> subjects;
  final String examType;
  final Future<void> Function(Map<String, int> subjectHours) onGeneratePlan;

  const _SubjectHoursDialog({
    required this.subjects,
    required this.examType,
    required this.onGeneratePlan,
  });

  @override
  State<_SubjectHoursDialog> createState() => _SubjectHoursDialogState();
}

class _SubjectHoursDialogState extends State<_SubjectHoursDialog> {
  final Map<String, int> _subjectHours = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Initialize with default 4 hours per subject
    for (var subject in widget.subjects) {
      _subjectHours[subject] = 4;
    }
  }

  int get _totalHours => _subjectHours.values.fold(0, (sum, h) => sum + h);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1a1a2e),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Create Study Plan',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Exam: ${widget.examType}',
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Set weekly hours for each subject:',
              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
            ),
            const SizedBox(height: 16),
            
            // Subject hours list
            ...widget.subjects.map((subject) => _buildSubjectRow(subject)),
            
            const SizedBox(height: 20),
            
            // Total hours summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF667eea).withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.access_time, color: Color(0xFF667eea), size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Total Weekly Hours',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  Text(
                    '$_totalHours hrs',
                    style: const TextStyle(
                      color: Color(0xFF667eea),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: Colors.white.withOpacity(0.7))),
        ),
        FilledButton.icon(
          onPressed: _isLoading ? null : () async {
            setState(() => _isLoading = true);
            await widget.onGeneratePlan(_subjectHours);
          },
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF667eea),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          icon: _isLoading 
            ? const SizedBox(
                width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.auto_awesome, size: 18),
          label: Text(_isLoading ? 'Generating...' : 'Generate Plan'),
        ),
      ],
    );
  }

  Widget _buildSubjectRow(String subject) {
    final hours = _subjectHours[subject] ?? 4;
    final color = _getSubjectColor(subject);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          // Subject icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                subject[0],
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
          const SizedBox(width: 12),
          
          // Subject name
          Expanded(
            child: Text(
              subject,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          
          // Hours control
          Row(
            children: [
              // Decrease button
              GestureDetector(
                onTap: () {
                  if (hours > 1) {
                    setState(() => _subjectHours[subject] = hours - 1);
                  }
                },
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.remove, color: Colors.white, size: 18),
                ),
              ),
              
              // Hours display
              Container(
                width: 50,
                alignment: Alignment.center,
                child: Text(
                  '$hours hrs',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              
              // Increase button
              GestureDetector(
                onTap: () {
                  if (hours < 20) {
                    setState(() => _subjectHours[subject] = hours + 1);
                  }
                },
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getSubjectColor(String subject) {
    final colors = {
      'Mathematics': const Color(0xFF667eea),
      'Physics': const Color(0xFF4ecdc4),
      'Chemistry': const Color(0xFFff6b6b),
      'Biology': const Color(0xFF95e1d3),
      'Computer Science': const Color(0xFF764ba2),
      'English': const Color(0xFFffd93d),
      'Reading': const Color(0xFF45b7d1),
      'Writing': const Color(0xFFf8b739),
      'Science': const Color(0xFF4ecdc4),
    };
    return colors[subject] ?? const Color(0xFF667eea);
  }
}
