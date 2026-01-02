import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/streak_service.dart';

/// LeetCode-style Streak Heatmap Widget - Calendar Accurate
/// 
/// Features:
/// - Calendar-driven rendering (exact days per month)
/// - 7 rows (Sun-Sat), columns = weeks
/// - Horizontal scroll with month labels
/// - Month separator gaps for visual differentiation
/// - No future dates rendered
/// - Leap year aware
class StreakHeatmap extends StatelessWidget {
  final List<HeatmapDay> days;
  final int currentStreak;
  final int longestStreak;
  final int totalActiveDays;
  final double tileSize;
  final double tileSpacing;
  final double monthGap;
  
  const StreakHeatmap({
    super.key,
    required this.days,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalActiveDays = 0,
    this.tileSize = 14,
    this.tileSpacing = 3,
    this.monthGap = 8,
  });
  
  // Color system matching StudyMitra theme
  static const Color kInactiveTile = Color(0xFF1E2338);
  static const Color kActiveTile = Color(0xFF38D9A9);
  static const Color kTodayBorder = Color(0xFF667EEA);
  
  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return _buildEmptyState();
    }
    
    // Organize days into calendar structure
    final calendarData = _organizeCalendarData(days);
    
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
          // Header with streak info
          _buildHeader(),
          const SizedBox(height: 20),
          
          // Scrollable heatmap
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true, // Show most recent first (rightmost)
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Heatmap grid
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Day labels (Sun-Sat)
                    _buildDayLabels(),
                    const SizedBox(width: 8),
                    // Month blocks with gaps
                    ..._buildMonthBlocks(calendarData),
                  ],
                ),
                const SizedBox(height: 8),
                // Month labels
                _buildMonthLabelsRow(calendarData),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          // Legend
          _buildLegend(),
        ],
      ),
    );
  }
  
  Widget _buildHeader() {
    final isTodayActive = days.isNotEmpty && days.last.isToday && days.last.isActive;
    
    return Row(
      children: [
        // Fire icon
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFff6b6b).withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.local_fire_department,
            color: Color(0xFFff6b6b),
            size: 28,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$currentStreak Day Streak!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Longest: $longestStreak days • Total: $totalActiveDays days',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        // Activity indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isTodayActive
                ? kActiveTile.withOpacity(0.2)
                : const Color(0xFFff6b6b).withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isTodayActive ? Icons.check_circle : Icons.access_time,
                size: 14,
                color: isTodayActive ? kActiveTile : const Color(0xFFff6b6b),
              ),
              const SizedBox(width: 4),
              Text(
                isTodayActive ? 'Done Today' : 'Study Today!',
                style: TextStyle(
                  color: isTodayActive ? kActiveTile : const Color(0xFFff6b6b),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildDayLabels() {
    const dayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return Column(
      children: List.generate(7, (index) {
        // Only show Mon, Wed, Fri labels for cleaner look
        final showLabel = index == 1 || index == 3 || index == 5;
        return SizedBox(
          height: tileSize + tileSpacing,
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                showLabel ? dayLabels[index] : '',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 10,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
  
  /// Organize days into month-week-day structure
  Map<String, _MonthData> _organizeCalendarData(List<HeatmapDay> days) {
    final Map<String, _MonthData> months = {};
    
    for (final day in days) {
      final monthKey = '${day.year}-${day.month.toString().padLeft(2, '0')}';
      
      if (!months.containsKey(monthKey)) {
        months[monthKey] = _MonthData(
          year: day.year,
          month: day.month,
          label: DateFormat('MMM').format(day.date),
        );
      }
      
      months[monthKey]!.days.add(day);
    }
    
    // Sort months chronologically
    final sortedKeys = months.keys.toList()..sort();
    final sortedMonths = <String, _MonthData>{};
    for (final key in sortedKeys) {
      sortedMonths[key] = months[key]!;
    }
    
    return sortedMonths;
  }
  
  /// Build month blocks with proper week alignment
  List<Widget> _buildMonthBlocks(Map<String, _MonthData> calendarData) {
    final List<Widget> blocks = [];
    bool isFirst = true;
    
    for (final monthData in calendarData.values) {
      // Add gap between months
      if (!isFirst) {
        blocks.add(SizedBox(width: monthGap));
      }
      isFirst = false;
      
      // Build weeks for this month
      blocks.add(_buildMonthWeeks(monthData));
    }
    
    return blocks;
  }
  
  /// Build week columns for a single month
  Widget _buildMonthWeeks(_MonthData monthData) {
    final weeks = _organizeMonthIntoWeeks(monthData);
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: weeks.map((week) => _buildWeekColumn(week)).toList(),
    );
  }
  
  /// Organize a month's days into week columns
  List<List<HeatmapDay?>> _organizeMonthIntoWeeks(_MonthData monthData) {
    if (monthData.days.isEmpty) return [];
    
    final List<List<HeatmapDay?>> weeks = [];
    final dayMap = {for (var d in monthData.days) d.date.day: d};
    
    final firstDayOfMonth = DateTime(monthData.year, monthData.month, 1);
    final daysInMonth = StreakService.daysInMonth(monthData.year, monthData.month);
    final today = DateTime.now();
    
    // Start from the first week
    var currentDay = 1;
    var weekStartDay = 1 - (firstDayOfMonth.weekday % 7); // First Sunday on or before month start
    
    while (currentDay <= daysInMonth) {
      final week = <HeatmapDay?>[];
      
      for (int i = 0; i < 7; i++) {
        final dayNum = weekStartDay + i;
        
        if (dayNum < 1 || dayNum > daysInMonth) {
          // Outside this month - empty cell
          week.add(null);
        } else {
          final date = DateTime(monthData.year, monthData.month, dayNum);
          
          if (date.isAfter(today)) {
            // Future date - empty cell
            week.add(null);
          } else if (dayMap.containsKey(dayNum)) {
            week.add(dayMap[dayNum]);
          } else {
            // Day exists but not in our data (shouldn't happen, but handle gracefully)
            week.add(HeatmapDay(
              date: date,
              dateKey: _formatDateKey(date),
              isActive: false,
              isToday: _isSameDay(date, today),
            ));
          }
        }
      }
      
      // Only add week if it has at least one day from this month
      if (week.any((d) => d != null)) {
        weeks.add(week);
      }
      
      weekStartDay += 7;
      currentDay = weekStartDay;
    }
    
    return weeks;
  }
  
  Widget _buildWeekColumn(List<HeatmapDay?> week) {
    return Padding(
      padding: EdgeInsets.only(right: tileSpacing),
      child: Column(
        children: week.map((day) => _buildTile(day)).toList(),
      ),
    );
  }
  
  Widget _buildTile(HeatmapDay? day) {
    if (day == null) {
      // Empty tile for alignment
      return SizedBox(
        width: tileSize,
        height: tileSize + tileSpacing,
      );
    }
    
    final Color tileColor = day.isActive ? kActiveTile : kInactiveTile;
    
    return Padding(
      padding: EdgeInsets.only(bottom: tileSpacing),
      child: Tooltip(
        message: _getTooltipMessage(day),
        preferBelow: false,
        decoration: BoxDecoration(
          color: const Color(0xFF2a2a4e),
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: tileSize,
          height: tileSize,
          decoration: BoxDecoration(
            color: tileColor,
            borderRadius: BorderRadius.circular(3),
            border: day.isToday
                ? Border.all(color: kTodayBorder, width: 2)
                : null,
            boxShadow: day.isToday
                ? [
                    BoxShadow(
                      color: kTodayBorder.withOpacity(0.4),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
  
  String _getTooltipMessage(HeatmapDay day) {
    final dateStr = DateFormat('MMM dd, yyyy').format(day.date);
    if (day.isActive && day.activities.isNotEmpty) {
      final activityNames = day.activities.map((a) {
        switch (a) {
          case 'tutor_question': return 'Asked AI Tutor';
          case 'study_session': return 'Study Session';
          case 'quiz_completed': return 'Completed Quiz';
          case 'topic_reviewed': return 'Reviewed Topic';
          case 'document_analyzed': return 'Analyzed Document';
          case 'habit_completed': return 'Completed Habit';
          default: return a;
        }
      }).join(', ');
      return '$dateStr\n$activityNames';
    } else if (day.isActive) {
      return '$dateStr\nActive';
    } else {
      return '$dateStr\nNo activity';
    }
  }
  
  Widget _buildMonthLabelsRow(Map<String, _MonthData> calendarData) {
    return Row(
      children: [
        SizedBox(width: tileSize + 12), // Offset for day labels
        ...calendarData.values.map((monthData) {
          final weeks = _organizeMonthIntoWeeks(monthData);
          final width = weeks.length * (tileSize + tileSpacing);
          
          return Container(
            width: width + monthGap,
            padding: EdgeInsets.only(right: monthGap),
            child: Text(
              monthData.label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 11,
              ),
            ),
          );
        }),
      ],
    );
  }
  
  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Less',
          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10),
        ),
        const SizedBox(width: 8),
        ...List.generate(5, (index) {
          final opacity = index / 4;
          return Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: index == 0 ? kInactiveTile : kActiveTile.withOpacity(0.3 + opacity * 0.7),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
        const SizedBox(width: 8),
        Text(
          'More',
          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10),
        ),
      ],
    );
  }
  
  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Icon(Icons.calendar_today, size: 48, color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text(
            'Start your streak!',
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Complete any activity to begin',
            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
          ),
        ],
      ),
    );
  }
  
  String _formatDateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  
  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Data structure for a month's heatmap data
class _MonthData {
  final int year;
  final int month;
  final String label;
  final List<HeatmapDay> days = [];
  
  _MonthData({
    required this.year,
    required this.month,
    required this.label,
  });
}
