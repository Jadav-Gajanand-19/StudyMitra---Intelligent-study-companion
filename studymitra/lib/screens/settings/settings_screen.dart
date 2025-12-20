import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';

/// Settings & Privacy Screen - User preferences and controls
/// 
/// Features:
/// - AI control settings
/// - Privacy & data management
/// - App appearance settings
/// - Account management
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _agentMode = 'Adaptive';
  bool _autoSchedule = true;
  bool _proactiveNudges = false;
  bool _improveAI = true;
  bool _incognitoMode = false;
  String _theme = 'Dark';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a1a2e),
              Color(0xFF16213e),
              Color(0xFF0f3460),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // AI Control
                      _buildSectionHeader('AI CONTROL', Icons.psychology),
                      const SizedBox(height: 16),
                      _buildAgentAutonomyCard(),
                      const SizedBox(height: 12),
                      _buildToggleTile(
                        'Auto-schedule',
                        'Allow AI to block study time',
                        _autoSchedule,
                        (value) => setState(() => _autoSchedule = value),
                      ),
                      const SizedBox(height: 12),
                      _buildToggleTile(
                        'Proactive Nudges',
                        'Gentle reminders when behind',
                        _proactiveNudges,
                        (value) => setState(() => _proactiveNudges = value),
                      ),
                      const SizedBox(height: 32),

                      // Privacy & Data
                      _buildSectionHeader('PRIVACY & DATA', Icons.shield),
                      const SizedBox(height: 16),
                      _buildToggleTile(
                        'Improve AI Training',
                        'Allow anonymized data to improve models',
                        _improveAI,
                        (value) => setState(() => _improveAI = value),
                        showInfo: true,
                      ),
                      const SizedBox(height: 12),
                      _buildToggleTile(
                        'Incognito Study Mode',
                        'Sessions won\'t be saved to history',
                        _incognitoMode,
                        (value) => setState(() => _incognitoMode = value),
                      ),
                      const SizedBox(height: 12),
                      _buildNavigationTile(
                        'Manage Shared Data',
                        () {},
                      ),
                      const SizedBox(height: 32),

                      // App Settings
                      _buildSectionHeader('APP SETTINGS', Icons.tune),
                      const SizedBox(height: 16),
                      _buildAppearanceCard(),
                      const SizedBox(height: 12),
                      _buildNavigationTile(
                        'Notification Settings',
                        () {},
                        icon: Icons.notifications,
                      ),
                      const SizedBox(height: 32),

                      // Footer links
                      _buildNavigationTile(
                        'Help Center & Support',
                        () {},
                        showExternalIcon: true,
                      ),
                      const SizedBox(height: 12),
                      _buildNavigationTile(
                        'Privacy Policy',
                        () {},
                        showExternalIcon: true,
                      ),
                      const SizedBox(height: 24),

                      // Clear chat history
                      Center(
                        child: TextButton(
                          onPressed: () {
                            _showClearHistoryDialog();
                          },
                          child: const Text(
                            'Clear All Chat History',
                            style: TextStyle(
                              color: Color(0xFFe74c3c),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Version
                      Center(
                        child: Text(
                          'v3.4.0 (Build 142)',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(height: 100),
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
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const Expanded(
            child: Text(
              'Settings & Privacy',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 48), // Balance for back button
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF4ecdc4),
          size: 16,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: const Color(0xFF4ecdc4),
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildAgentAutonomyCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Agent Autonomy',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'How should StudyMitra interact with your schedule?',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),

          // Mode selector
          Row(
            children: [
              Expanded(
                child: _buildModeOption(
                  'Structured',
                  '📋',
                  _agentMode == 'Structured',
                  () => setState(() => _agentMode = 'Structured'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildModeOption(
                  'Adaptive',
                  '✨',
                  _agentMode == 'Adaptive',
                  () => setState(() => _agentMode = 'Adaptive'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeOption(
      String label, String emoji, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF4ecdc4), Color(0xFF44a897)],
                )
              : null,
          color: isSelected ? null : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged, {
    bool showInfo = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (showInfo) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.info_outline,
                        color: Colors.white.withOpacity(0.4),
                        size: 16,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF4ecdc4),
            activeTrackColor: const Color(0xFF4ecdc4).withOpacity(0.5),
          ),
        ],
      ),
    );
  }

  Widget _buildAppearanceCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'APPEARANCE',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 16),

          // Theme selector
          Row(
            children: [
              Expanded(
                child: _buildThemeOption('System', 'System'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOption('🌙 Dark', 'Dark'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOption('Light', 'Light'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOption(String label, String value) {
    final isSelected = _theme == value;
    return GestureDetector(
      onTap: () => setState(() => _theme = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Colors.white.withOpacity(0.3)
                : Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white60,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationTile(
    String title,
    VoidCallback onTap, {
    IconData? icon,
    bool showExternalIcon = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                showExternalIcon ? Icons.open_in_new : Icons.chevron_right,
                color: Colors.white.withOpacity(0.5),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showClearHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: const Text(
          'Clear All Chat History?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'This will permanently delete all your conversations with the AI tutor. This action cannot be undone.',
          style: TextStyle(color: Colors.white.withOpacity(0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Chat history cleared'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text(
              'Clear',
              style: TextStyle(color: Color(0xFFe74c3c)),
            ),
          ),
        ],
      ),
    );
  }
}
