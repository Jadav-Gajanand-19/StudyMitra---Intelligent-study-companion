
import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class RevisionManagerScreen extends StatefulWidget {
  const RevisionManagerScreen({super.key});

  @override
  State<RevisionManagerScreen> createState() => _RevisionManagerScreenState();
}

class _RevisionManagerScreenState extends State<RevisionManagerScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  Map<String, dynamic>? _revisionPlan;
  List<String> _weakTopics = ['Thermodynamics', 'Calculus', 'Organic Chemistry']; // Placeholder initial data

  @override
  void initState() {
    super.initState();
    _loadWeakTopics();
  }

  Future<void> _loadWeakTopics() async {
    // In a real app, this would come from a provider or API
    // For now, we simulate loading or use the placeholder
  }

  Future<void> _generatePlan() async {
    setState(() => _isLoading = true);
    try {
      final plan = await _apiService.generateRevisionPlan(
        userId: 'current_user_id',
        weakTopics: _weakTopics,
      );
      setState(() {
        _revisionPlan = plan;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Revision Manager')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Focus Areas (Weak Topics)', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8.0,
              children: _weakTopics.map((topic) => Chip(label: Text(topic))).toList(),
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _generatePlan,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Generate AI Revision Plan'),
              ),
            ),
            const SizedBox(height: 20),
            if (_isLoading) const Center(child: CircularProgressIndicator()),
            if (_revisionPlan != null) ...[
              Text('Optimized Plan:', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: [
                    // Displaying raw plan data for now, as structure depends on agent response
                     Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(_revisionPlan.toString()), // TODO: Parse properly based on Agent output
                      ),
                    )
                  ],
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
