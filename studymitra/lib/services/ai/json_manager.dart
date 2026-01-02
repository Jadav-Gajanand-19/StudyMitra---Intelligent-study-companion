import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// JsonManager - The AI Cognition Layer
/// 
/// Manages local JSON context for all 15 AI agents.
/// Single source of truth for agent context, memory, and session state.
/// 
/// Architecture:
/// - Firebase → JsonManager (one-way sync via FirebaseSyncService)
/// - JsonManager → Agents (context slices per agent)
/// - Agents → JsonManager (memory updates merged back)
class JsonManager {
  static final JsonManager _instance = JsonManager._internal();
  factory JsonManager() => _instance;
  JsonManager._internal();

  Map<String, dynamic> _context = {};
  static const String _fileName = 'ai_context.json';
  static const String _schemaVersion = '1.0';

  /// Current context (read-only access)
  Map<String, dynamic> get context => Map.unmodifiable(_context);

  /// Load context from local storage
  Future<void> load() async {
    try {
      if (kIsWeb) {
        // Web: Use in-memory only (could use SharedPreferences later)
        _context = _defaultContext();
        return;
      }
      
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_fileName');
      
      if (await file.exists()) {
        final content = await file.readAsString();
        _context = jsonDecode(content);
        
        // Migration check
        if (_context['schema_version'] != _schemaVersion) {
          _context = _migrateSchema(_context);
          await save();
        }
      } else {
        _context = _defaultContext();
        await save();
      }
      
      debugPrint('✅ JsonManager loaded: ${_context['identity']?['user_id'] ?? 'new user'}');
    } catch (e) {
      debugPrint('❌ JsonManager load error: $e');
      _context = _defaultContext();
    }
  }

  /// Save context to local storage
  Future<void> save() async {
    try {
      if (kIsWeb) return; // Web: skip file save
      
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_fileName');
      await file.writeAsString(jsonEncode(_context));
    } catch (e) {
      debugPrint('❌ JsonManager save error: $e');
    }
  }

  /// Update user identity (from Firebase Auth)
  void updateIdentity({
    required String userId,
    String? name,
    String? email,
  }) {
    _context['identity'] = {
      'user_id': userId,
      'name': name ?? _context['identity']?['name'],
      'email': email ?? _context['identity']?['email'],
    };
    save();
  }

  /// Update academic state (from quiz history, profile)
  void updateAcademicState(Map<String, dynamic> data) {
    _context['academic_state'] = {
      ..._context['academic_state'] ?? {},
      ...data,
    };
    save();
  }

  /// Update behavioral traits
  void updateBehavioralTraits(Map<String, dynamic> data) {
    _context['behavioral_traits'] = {
      ..._context['behavioral_traits'] ?? {},
      ...data,
    };
    save();
  }

  /// Update goals
  void updateGoals(Map<String, dynamic> data) {
    _context['goals'] = {
      ..._context['goals'] ?? {},
      ...data,
    };
    save();
  }

  /// Update session state
  void updateSessionState(Map<String, dynamic> data) {
    _context['session_state'] = {
      ..._context['session_state'] ?? {},
      ...data,
      'last_interaction': DateTime.now().toIso8601String(),
    };
    save();
  }

  /// Get context slice for a specific agent (token-efficient)
  Map<String, dynamic> getAgentContext(String agentId) {
    switch (agentId) {
      case 'tutor_agent':
        return {
          'identity': {'name': _context['identity']?['name']},
          'weak_areas': _context['academic_state']?['weak_areas'] ?? [],
          'learning_style': _context['behavioral_traits']?['learning_style'] ?? 'unknown',
          'memory': _context['agent_memory']?['tutor_agent'] ?? {},
        };
        
      case 'planner_agent':
        return {
          'subjects': _context['academic_state']?['subjects'] ?? [],
          'weak_areas': _context['academic_state']?['weak_areas'] ?? [],
          'preferred_slots': _context['behavioral_traits']?['preferred_slots'] ?? ['morning', 'evening'],
          'goals': _context['goals'] ?? {},
          'memory': _context['agent_memory']?['planner_agent'] ?? {},
        };
        
      case 'assessment_agent':
        return {
          'subjects': _context['academic_state']?['subjects'] ?? [],
          'weak_areas': _context['academic_state']?['weak_areas'] ?? [],
          'recent_scores': _context['academic_state']?['recent_scores'] ?? [],
          'average_score': _context['academic_state']?['average_score'] ?? 0,
          'memory': _context['agent_memory']?['assessment_agent'] ?? {},
        };
        
      case 'motivation_agent':
        return {
          'name': _context['identity']?['name'],
          'streak_days': _context['behavioral_traits']?['streak_days'] ?? 0,
          'recent_scores': _context['academic_state']?['recent_scores'] ?? [],
          'burnout_risk': _context['behavioral_traits']?['burnout_risk'] ?? 0.0,
          'memory': _context['agent_memory']?['motivation_agent'] ?? {},
        };
        
      case 'progress_agent':
        return {
          'academic_state': _context['academic_state'] ?? {},
          'streak_days': _context['behavioral_traits']?['streak_days'] ?? 0,
          'goals': _context['goals'] ?? {},
        };
        
      case 'exam_predictor_agent':
        return {
          'subjects': _context['academic_state']?['subjects'] ?? [],
          'weak_areas': _context['academic_state']?['weak_areas'] ?? [],
          'goals': _context['goals'] ?? {},
          'recent_scores': _context['academic_state']?['recent_scores'] ?? [],
        };
        
      case 'concept_gap_agent':
        return {
          'weak_areas': _context['academic_state']?['weak_areas'] ?? [],
          'recent_scores': _context['academic_state']?['recent_scores'] ?? [],
          'memory': _context['agent_memory']?['concept_gap_agent'] ?? {},
        };
        
      case 'revision_optimizer_agent':
        return {
          'subjects': _context['academic_state']?['subjects'] ?? [],
          'weak_areas': _context['academic_state']?['weak_areas'] ?? [],
          'memory': _context['agent_memory']?['planner_agent'] ?? {},
        };
        
      case 'procrastination_agent':
        return {
          'behavioral_traits': _context['behavioral_traits'] ?? {},
          'session_state': _context['session_state'] ?? {},
        };
        
      case 'burnout_prevention_agent':
        return {
          'burnout_risk': _context['behavioral_traits']?['burnout_risk'] ?? 0.0,
          'streak_days': _context['behavioral_traits']?['streak_days'] ?? 0,
          'avg_session_duration': _context['behavioral_traits']?['avg_session_duration'] ?? 0,
          'session_state': _context['session_state'] ?? {},
        };
        
      case 'confidence_builder_agent':
        return {
          'name': _context['identity']?['name'],
          'recent_scores': _context['academic_state']?['recent_scores'] ?? [],
          'strong_areas': _context['academic_state']?['strong_areas'] ?? [],
          'streak_days': _context['behavioral_traits']?['streak_days'] ?? 0,
        };
        
      case 'learning_style_agent':
        return {
          'behavioral_traits': _context['behavioral_traits'] ?? {},
          'academic_state': _context['academic_state'] ?? {},
        };
        
      case 'doubt_consolidation_agent':
        return {
          'tutor_memory': _context['agent_memory']?['tutor_agent'] ?? {},
          'weak_areas': _context['academic_state']?['weak_areas'] ?? [],
        };
        
      case 'session_reflection_agent':
        return {
          'session_state': _context['session_state'] ?? {},
          'recent_scores': _context['academic_state']?['recent_scores'] ?? [],
        };
        
      case 'file_analyzer_agent':
        return {
          'user_id': _context['identity']?['user_id'],
        };
        
      default:
        // Return minimal context for unknown agents
        return {
          'user_id': _context['identity']?['user_id'],
          'subjects': _context['academic_state']?['subjects'] ?? [],
        };
    }
  }

  /// Merge memory updates from agent response
  void mergeMemoryUpdates(String agentId, Map<String, dynamic>? updates) {
    if (updates == null || updates.isEmpty) return;
    
    _context['agent_memory'] ??= {};
    _context['agent_memory'][agentId] = {
      ..._context['agent_memory'][agentId] ?? {},
      ...updates,
      'updated_at': DateTime.now().toIso8601String(),
    };
    save();
    
    debugPrint('✅ Memory updated for $agentId');
  }

  /// Clear all context (on logout)
  Future<void> clear() async {
    _context = _defaultContext();
    await save();
  }

  /// Default empty context structure
  Map<String, dynamic> _defaultContext() => {
    'schema_version': _schemaVersion,
    'identity': {},
    'academic_state': {
      'subjects': [],
      'weak_areas': [],
      'strong_areas': [],
      'recent_scores': [],
      'total_quizzes': 0,
      'average_score': 0.0,
    },
    'behavioral_traits': {
      'learning_style': 'unknown',
      'preferred_slots': ['morning', 'evening'],
      'avg_session_duration': 30,
      'streak_days': 0,
      'burnout_risk': 0.0,
      'procrastination_score': 0.0,
    },
    'goals': {
      'target_exam': null,
      'exam_date': null,
      'target_score': null,
    },
    'agent_memory': {},
    'session_state': {
      'active_agent': null,
      'last_interaction': null,
      'current_subject': null,
    },
  };

  /// Migrate old schema to new version
  Map<String, dynamic> _migrateSchema(Map<String, dynamic> old) {
    // Add migration logic as schema evolves
    final migrated = _defaultContext();
    
    // Preserve existing data
    if (old['identity'] != null) migrated['identity'] = old['identity'];
    if (old['academic_state'] != null) {
      migrated['academic_state'] = <String, dynamic>{
        ...migrated['academic_state'] as Map<String, dynamic>,
        ...old['academic_state'] as Map<String, dynamic>,
      };
    }
    if (old['behavioral_traits'] != null) {
      migrated['behavioral_traits'] = <String, dynamic>{
        ...migrated['behavioral_traits'] as Map<String, dynamic>,
        ...old['behavioral_traits'] as Map<String, dynamic>,
      };
    }
    if (old['goals'] != null) migrated['goals'] = old['goals'];
    if (old['agent_memory'] != null) migrated['agent_memory'] = old['agent_memory'];
    
    return migrated;
  }
}
