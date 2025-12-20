import 'package:flutter/material.dart';

/// Quiz/Assessment Screen - Generate and take quizzes
/// 
/// Features:
/// - Quiz generator form
/// - Subject/topic selection
/// - Difficulty levels
/// - Quiz history with scores
class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assessments'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Quiz generator card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Generate New Quiz',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  
                  // Subject dropdown
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),
                    items: ['Mathematics', 'Physics', 'Chemistry', 'Biology']
                        .map((subject) => DropdownMenuItem(
                              value: subject,
                              child: Text(subject),
                            ))
                        .toList(),
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 12),
                  
                  // Topic input
                  const TextField(
                    decoration: InputDecoration(
                      labelText: 'Topic',
                      hintText: 'e.g., Calculus - Derivatives',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Questions and difficulty
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          decoration: const InputDecoration(
                            labelText: 'Questions',
                            border: OutlineInputBorder(),
                          ),
                          value: 5,
                          items: [3, 5, 10].map((num) {
                            return DropdownMenuItem(
                              value: num,
                              child: Text('$num questions'),
                            );
                          }).toList(),
                          onChanged: (_) {},
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Difficulty',
                            border: OutlineInputBorder(),
                          ),
                          value: 'medium',
                          items: ['easy', 'medium', 'hard'].map((level) {
                            return DropdownMenuItem(
                              value: level,
                              child: Text(level.toUpperCase()),
                            );
                          }).toList(),
                          onChanged: (_) {},
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Generate button
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Generate Quiz'),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Generating quiz with AI...'),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Recent quizzes section
          const Text(
            'Recent Quizzes',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          
          _QuizHistoryCard(
            subject: 'Mathematics',
            topic: 'Calculus',
            score: '8/10',
            percentage: 80,
            date: '2 hours ago',
          ),
          _QuizHistoryCard(
            subject: 'Physics',
            topic: 'Newton\'s Laws',
            score: '7/10',
            percentage: 70,
            date: '1 day ago',
          ),
          _QuizHistoryCard(
            subject: 'Chemistry',
            topic: 'Organic Chemistry',
            score: '9/10',
            percentage: 90,
            date: '2 days ago',
          ),
        ],
      ),
    );
  }
}

class _QuizHistoryCard extends StatelessWidget {
  final String subject;
  final String topic;
  final String score;
  final int percentage;
  final String date;
  
  const _QuizHistoryCard({
    required this.subject,
    required this.topic,
    required this.score,
    required this.percentage,
    required this.date,
  });
  
  Color _getScoreColor() {
    if (percentage >= 80) return Colors.green;
    if (percentage >= 60) return Colors.orange;
    return Colors.red;
  }
  
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getScoreColor(),
          child: Text(
            '$percentage%',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        title: Text(subject, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('$topic • $date'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              score,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text('Score', style: TextStyle(fontSize: 10)),
          ],
        ),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Review quiz feature coming soon!')),
          );
        },
      ),
    );
  }
}
