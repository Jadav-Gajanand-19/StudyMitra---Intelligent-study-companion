import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/study_tracker_service.dart';
import '../services/auth_service.dart';

/// Floating Study Timer Widget
/// 
/// Shows current study session timer
/// Can be displayed as an overlay on any screen
class StudyTimerWidget extends StatelessWidget {
  const StudyTimerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: StudyTrackerService(),
      child: Consumer<StudyTrackerService>(
        builder: (context, tracker, child) {
          if (!tracker.isActive && !tracker.isPaused) {
            return const SizedBox.shrink();
          }

          final duration = tracker.duration;
          final hours = duration.inHours;
          final minutes = duration.inMinutes.remainder(60);
          final seconds = duration.inSeconds.remainder(60);

          return Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: tracker.isPaused
                    ? [Colors.orange.shade700, Colors.orange.shade900]
                    : [const Color(0xFF667eea), const Color(0xFF764ba2)],
              ),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Timer icon
                Icon(
                  tracker.isPaused ? Icons.pause_circle : Icons.timer,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),

                // Subject
                if (tracker.currentSubject != null) ...[
                  Text(
                    tracker.currentSubject!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 1,
                    height: 16,
                    color: Colors.white.withOpacity(0.5),
                  ),
                  const SizedBox(width: 8),
                ],

                // Time
                Text(
                  '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFeatureSettings: [FontFeature.tabularFigures()],
                  ),
                ),

                const SizedBox(width: 12),

                // Pause/Resume button
                GestureDetector(
                  onTap: () {
                    if (tracker.isPaused) {
                      tracker.resumeSession();
                    } else {
                      tracker.pauseSession();
                    }
                  },
                  child: Icon(
                    tracker.isPaused ? Icons.play_arrow : Icons.pause,
                    color: Colors.white,
                    size: 20,
                  ),
                ),

                const SizedBox(width: 4),

                // Stop button
                GestureDetector(
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: const Color(0xFF1a1a2e),
                        title: const Text(
                          'End Study Session?',
                          style: TextStyle(color: Colors.white),
                        ),
                        content: Text(
                          'You studied for ${duration.inMinutes} minutes',
                          style: TextStyle(color: Colors.white.withOpacity(0.7)),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF667eea),
                            ),
                            child: const Text('End Session'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await tracker.endSession();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Session saved! ${duration.inMinutes} minutes'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    }
                  },
                  child: const Icon(
                    Icons.stop,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Start Study Session Dialog
class StartStudySessionDialog extends StatefulWidget {
  final String userId;

  const StartStudySessionDialog({
    super.key,
    required this.userId,
  });

  @override
  State<StartStudySessionDialog> createState() =>
      _StartStudySessionDialogState();
}

class _StartStudySessionDialogState extends State<StartStudySessionDialog> {
  final _subjectController = TextEditingController();
  final _topicController = TextEditingController();
  String _selectedType = 'practice';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1a1a2e),
      title: const Text(
        'Start Study Session',
        style: TextStyle(color: Colors.white),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _subjectController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Subject',
              labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF667eea)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _topicController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Topic',
              labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF667eea)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedType,
            dropdownColor: const Color(0xFF2a2a3e),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Session Type',
              labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF667eea)),
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'lecture', child: Text('Lecture/Study')),
              DropdownMenuItem(value: 'practice', child: Text('Practice')),
              DropdownMenuItem(value: 'revision', child: Text('Revision')),
            ],
            onChanged: (value) {
              setState(() => _selectedType = value!);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_subjectController.text.isEmpty ||
                _topicController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please fill all fields')),
              );
              return;
            }

            await StudyTrackerService().startSession(
              userId: widget.userId,
              subject: _subjectController.text,
              topic: _topicController.text,
              type: _selectedType,
            );

            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Study session started! 📚'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF667eea),
          ),
          child: const Text('Start Session'),
        ),
      ],
    );
  }
}
