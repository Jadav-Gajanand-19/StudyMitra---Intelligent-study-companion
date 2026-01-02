import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';
import '../tutor/ai_tutor_screen.dart';

/// Doubt Manager Screen - Consolidate and resolve doubts
/// 
/// Features:
/// - Add new doubts with subject/topic
/// - View all pending doubts
/// - AI-powered doubt consolidation
/// - Navigate to AI Tutor for resolution
/// - Mark doubts as resolved
class DoubtManagerScreen extends StatefulWidget {
  const DoubtManagerScreen({super.key});

  @override
  State<DoubtManagerScreen> createState() => _DoubtManagerScreenState();
}

class _DoubtManagerScreenState extends State<DoubtManagerScreen> {
  final ApiService _apiService = ApiService();
  bool _isConsolidating = false;
  Map<String, dynamic>? _consolidatedDoubts;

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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAddDoubtCard(userId),
                      const SizedBox(height: 20),
                      _buildConsolidateButton(userId),
                      const SizedBox(height: 24),
                      _buildDoubtsList(userId),
                      if (_consolidatedDoubts != null) ...[
                        const SizedBox(height: 24),
                        _buildConsolidatedView(),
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
                  'Doubt Manager',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Track and resolve your questions',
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
            child: const Icon(Icons.help_outline, color: Color(0xFFffd93d)),
          ),
        ],
      ),
    );
  }

  Widget _buildAddDoubtCard(String userId) {
    final TextEditingController doubtController = TextEditingController();
    String selectedSubject = 'General';
    final List<String> subjects = ['General', 'Mathematics', 'Physics', 'Chemistry', 'Biology'];

    return StatefulBuilder(
      builder: (context, setLocalState) {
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
                'Add a New Doubt',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: doubtController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'What are you confused about?',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: DropdownButton<String>(
                        value: selectedSubject,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF16213e),
                        style: const TextStyle(color: Colors.white),
                        underline: const SizedBox(),
                        items: subjects.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) => setLocalState(() => selectedSubject = v!),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () async {
                      if (doubtController.text.isEmpty) return;
                      
                      await FirebaseFirestore.instance
                          .collection('doubts')
                          .doc(userId)
                          .set({
                        'doubts': FieldValue.arrayUnion([
                          {
                            'text': doubtController.text,
                            'subject': selectedSubject,
                            'created_at': DateTime.now().toIso8601String(),
                            'resolved': false,
                          }
                        ]),
                      }, SetOptions(merge: true));

                      doubtController.clear();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Doubt added!'), backgroundColor: Colors.green),
                        );
                      }
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF667eea),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConsolidateButton(String userId) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isConsolidating ? null : () => _consolidateDoubts(userId),
        icon: _isConsolidating
            ? const SizedBox(
                width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Color(0xFF4ecdc4))),
              )
            : const Icon(Icons.auto_awesome),
        label: Text(_isConsolidating ? 'Consolidating...' : 'AI Consolidate Doubts'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF4ecdc4),
          side: const BorderSide(color: Color(0xFF4ecdc4)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
      ),
    );
  }

  Widget _buildDoubtsList(String userId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('doubts').doc(userId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _buildEmptyState();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final doubts = (data?['doubts'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
        final unresolvedDoubts = doubts.where((d) => d['resolved'] != true).toList();

        if (unresolvedDoubts.isEmpty) {
          return _buildEmptyState();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pending Doubts (${unresolvedDoubts.length})',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...unresolvedDoubts.asMap().entries.map((entry) {
              final index = entry.key;
              final doubt = entry.value;
              return _buildDoubtCard(userId, doubt, index, doubts);
            }),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.check_circle, size: 60, color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('No pending doubts!', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 16)),
          const SizedBox(height: 8),
          Text('Add your questions above', style: TextStyle(color: Colors.white.withOpacity(0.5))),
        ],
      ),
    );
  }

  Widget _buildDoubtCard(String userId, Map<String, dynamic> doubt, int index, List<Map<String, dynamic>> allDoubts) {
    final subject = doubt['subject'] ?? 'General';
    final text = doubt['text'] ?? '';
    final color = _getSubjectColor(subject);
    final solution = doubt['solution'] as String?;
    final isSolving = doubt['is_solving'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(subject, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                tooltip: 'Mark Resolved',
                onPressed: () async {
                  final updatedDoubts = List<Map<String, dynamic>>.from(allDoubts);
                  updatedDoubts[index]['resolved'] = true;
                  await FirebaseFirestore.instance.collection('doubts').doc(userId).update({'doubts': updatedDoubts});
                },
              ),
              IconButton(
                icon: const Icon(Icons.psychology, color: Color(0xFF667eea)),
                tooltip: 'Ask AI Tutor',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AITutorScreen()),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 15)),
          const SizedBox(height: 12),
          
          // Solve Doubt Button and Solution Display
          if (solution == null && !isSolving)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _solveDoubt(userId, doubt, index, allDoubts),
                icon: const Icon(Icons.lightbulb_outline, size: 18),
                label: const Text('Solve Doubt'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4ecdc4),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          
          if (isSolving)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4ecdc4)),
                  ),
                  SizedBox(width: 12),
                  Text('AI is solving...', style: TextStyle(color: Color(0xFF4ecdc4))),
                ],
              ),
            ),
          
          if (solution != null) ...[
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF4ecdc4).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF4ecdc4).withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle, color: Color(0xFF4ecdc4), size: 18),
                      SizedBox(width: 6),
                      Text('AI Solution', style: TextStyle(color: Color(0xFF4ecdc4), fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(solution, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.5)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Solve a doubt using AI Tutor API
  Future<void> _solveDoubt(String userId, Map<String, dynamic> doubt, int index, List<Map<String, dynamic>> allDoubts) async {
    final text = doubt['text'] ?? '';
    final subject = doubt['subject'] ?? 'General';
    
    // Set solving state
    final updatedDoubts = List<Map<String, dynamic>>.from(allDoubts);
    updatedDoubts[index]['is_solving'] = true;
    await FirebaseFirestore.instance.collection('doubts').doc(userId).update({'doubts': updatedDoubts});
    
    try {
      // Call AI Tutor API
      final response = await _apiService.askTutor(
        question: text,
        context: 'Subject: $subject. Please provide a clear and concise explanation.',
        userId: userId,
      );
      
      String solution = 'Unable to solve this doubt. Please try again.';
      if (response['success'] == true) {
        solution = response['answer'] ?? 
                   response['explanation'] ?? 
                   response['data']?['explanation'] ?? 
                   'Solution generated successfully.';
      } else {
        solution = response['error'] ?? 'An error occurred.';
      }
      
      // Update with solution
      updatedDoubts[index]['solution'] = solution;
      updatedDoubts[index]['is_solving'] = false;
      updatedDoubts[index]['solved_at'] = DateTime.now().toIso8601String();
      await FirebaseFirestore.instance.collection('doubts').doc(userId).update({'doubts': updatedDoubts});
      
    } catch (e) {
      // Handle error
      updatedDoubts[index]['is_solving'] = false;
      updatedDoubts[index]['solution'] = 'Error: $e';
      await FirebaseFirestore.instance.collection('doubts').doc(userId).update({'doubts': updatedDoubts});
    }
  }

  Widget _buildConsolidatedView() {
    final clusters = _consolidatedDoubts?['clusters'] as List? ?? [];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF667eea).withOpacity(0.2), const Color(0xFF764ba2).withOpacity(0.1)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology, color: Color(0xFF667eea)),
              SizedBox(width: 12),
              Text(
                'AI Consolidated Doubts',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (clusters.isEmpty)
            Text(
              _consolidatedDoubts?['message'] ?? 'No patterns found yet.',
              style: const TextStyle(color: Colors.white70),
            )
          else
            ...clusters.map((cluster) {
              final topic = cluster['topic'] ?? 'Topic';
              final doubtsInCluster = cluster['doubts'] as List? ?? [];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(topic, style: const TextStyle(color: Color(0xFF4ecdc4), fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('${doubtsInCluster.length} related questions', style: TextStyle(color: Colors.white.withOpacity(0.7))),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _consolidateDoubts(String userId) async {
    setState(() => _isConsolidating = true);

    try {
      // First, get existing doubts from Firestore
      final doubtsDoc = await FirebaseFirestore.instance
          .collection('doubts')
          .doc(userId)
          .get();
          
      final doubts = (doubtsDoc.data()?['doubts'] as List<dynamic>?)
          ?.cast<Map<String, dynamic>>()
          ?.where((d) => d['resolved'] != true)
          .toList() ?? [];
      
      if (doubts.isEmpty) {
        if (mounted) {
          setState(() {
            _consolidatedDoubts = {'message': 'No doubts to consolidate. Add some questions first!'};
            _isConsolidating = false;
          });
        }
        return;
      }
      
      // Try API with timeout
      try {
        final response = await _apiService.consolidateDoubts(userId: userId)
            .timeout(const Duration(seconds: 10));
        
        if (response['success'] == true && response['clusters'] != null) {
          if (mounted) {
            setState(() {
              _consolidatedDoubts = response;
              _isConsolidating = false;
            });
          }
          return;
        }
      } catch (e) {
        debugPrint('API consolidation failed: $e');
      }
      
      // Fallback: Group doubts by subject locally
      final Map<String, List<Map<String, dynamic>>> grouped = {};
      for (var doubt in doubts) {
        final subject = doubt['subject'] ?? 'General';
        grouped.putIfAbsent(subject, () => []);
        grouped[subject]!.add(doubt);
      }
      
      final clusters = grouped.entries.map((e) => {
        'topic': '${e.key} Questions',
        'subject': e.key,
        'doubts': e.value.map((d) => d['text']).toList(),
        'suggestion': 'Review ${e.key} fundamentals to address these ${e.value.length} questions.',
      }).toList();
      
      if (mounted) {
        setState(() {
          _consolidatedDoubts = {
            'success': true,
            'message': 'Grouped ${doubts.length} doubts into ${clusters.length} topics',
            'clusters': clusters,
          };
          _isConsolidating = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ Consolidated ${doubts.length} doubts into ${clusters.length} topics'),
            backgroundColor: const Color(0xFF4ecdc4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isConsolidating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _getSubjectColor(String subject) {
    switch (subject.toLowerCase()) {
      case 'mathematics':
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
