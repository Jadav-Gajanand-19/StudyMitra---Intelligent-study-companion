"""
Progress Agent - Calculate mastery, analyze trends, generate insights
"""

import google.generativeai as genai
from typing import Dict, List
import json
from datetime import datetime, timedelta


class ProgressAgent:
    def __init__(self, model):
        self.model = model
    
    def calculate_subject_mastery(
        self,
        quiz_results: List[Dict]
    ) -> Dict:
        """Calculate mastery percentage for each subject"""
        
        subject_data = {}
        
        for result in quiz_results:
            subject = result.get('subject', 'Unknown')
            score = result.get('score_percent', 0)
            
            if subject not in subject_data:
                subject_data[subject] = {
                    'scores': [],
                    'total_quizzes': 0
                }
            
            subject_data[subject]['scores'].append(score)
            subject_data[subject]['total_quizzes'] += 1
        
        # Calculate mastery
        mastery = {}
        for subject, data in subject_data.items():
            avg_score = sum(data['scores']) / len(data['scores'])
            mastery[subject] = {
                'mastery_percent': round(avg_score, 1),
                'total_quizzes': data['total_quizzes'],
                'trend': self._calculate_trend(data['scores'])
            }
        
        return mastery
    
    def _calculate_trend(self, scores: List[float]) -> str:
        """Determine if performance is improving, declining, or stable"""
        if len(scores) < 3:
            return "stable"
        
        # Compare last 3 scores to previous 3
        recent = sum(scores[-3:]) / 3
        previous = sum(scores[-6:-3]) / 3 if len(scores) >= 6 else sum(scores[:-3]) / len(scores[:-3])
        
        if recent > previous + 5:
            return "improving"
        elif recent < previous - 5:
            return "declining"
        else:
            return "stable"
    
    def analyze_time_distribution(
        self,
        study_sessions: List[Dict]
    ) -> Dict:
        """Analyze time spent on lectures vs practice vs revision"""
        
        distribution = {
            'lectures': 0,
            'practice': 0,
            'revision': 0
        }
        
        total_time = 0
        
        for session in study_sessions:
            session_type = session.get('type', 'practice')
            duration = session.get('duration_minutes', 0)
            
            if session_type in distribution:
                distribution[session_type] += duration
            
            total_time += duration
        
        # Convert to percentages
        if total_time > 0:
            percentages = {
                'lectures': round((distribution['lectures'] / total_time) * 100, 1),
                'practice': round((distribution['practice'] / total_time) * 100, 1),
                'revision': round((distribution['revision'] / total_time) * 100, 1)
            }
        else:
            percentages = {'lectures': 0, 'practice': 0, 'revision': 0}
        
        return {
            'time_distribution': percentages,
            'total_minutes': total_time,
            'total_hours': round(total_time / 60, 1)
        }
    
    async def generate_weekly_report(
        self,
        user_id: str,
        mastery_data: Dict,
        time_data: Dict,
        weak_topics: List[str]
    ) -> Dict:
        """AI generates personalized insights from weekly data"""
        
        prompt = f"""
Generate a brief weekly progress report for a student.

**Data:**
- Subject Mastery: {json.dumps(mastery_data, indent=2)}
- Time Distribution: {json.dumps(time_data, indent=2)}
- Weak Topics: {', '.join(weak_topics[:3])}

**Generate:**
1. One-line summary (celebrate wins!)
2. Key insight (what's working/not working)
3. Actionable advice (what to do next week)

**Output (JSON):**
{{
    "summary": "Strong week! Your Physics score improved 5% to 92%",
    "insight": "You're crushing it in Physics! 🚀",
    "advice": "Focus 30min/day on Organic Chemistry - that's your quickest win",
    "priority_topic": "Organic Chemistry"
}}

Generate now.
"""
        
        try:
            response = self.model.generate_content(prompt)
            text = response.text.strip()
            
            if "```json" in text:
                text = text.split("```json")[1].split("```")[0].strip()
            
            return json.loads(text)
        except:
            # Fallback
            return {
                "summary": f"Completed {len(mastery_data)} subjects this week",
                "insight": "Keep up the consistent practice!",
                "advice": "Focus on weak areas for maximum improvement",
                "priority_topic": weak_topics[0] if weak_topics else "Continue current topics"
            }
    
    def get_weekly_study_time(
        self,
        study_sessions: List[Dict],
        start_date: datetime
    ) -> List[float]:
        """Get daily study hours for the past week"""
        
        daily_hours = [0.0] * 7  # Mon-Sun
        
        for session in study_sessions:
            session_date = datetime.fromisoformat(session.get('start_time', session.get('date', datetime.now().isoformat())))
            
            # Check if session is in the past week
            days_ago = (datetime.now() - session_date).days
            
            if 0 <= days_ago < 7:
                day_index = 6 - days_ago  # Most recent = index 6
                duration_hours = session.get('duration_minutes', 0) / 60
                daily_hours[day_index] += duration_hours
        
        return [round(h, 1) for h in daily_hours]
    
    async def predict_exam_readiness(
        self,
        exam_date: str,
        current_mastery: Dict,
        weak_topics: List[str],
        days_studied: int
    ) -> Dict:
        """Predict if user will be ready by exam date"""
        
        exam_dt = datetime.strptime(exam_date, "%Y-%m-%d")
        days_remaining = (exam_dt - datetime.now()).days
        
        # Calculate average mastery
        avg_mastery = sum([m['mastery_percent'] for m in current_mastery.values()]) / len(current_mastery) if current_mastery else 0
        
        # Simple readiness calculation
        if avg_mastery >= 80 and len(weak_topics) <= 3:
            readiness = "High"
            message = "🎯 You're on track! Maintain this pace."
        elif avg_mastery >= 65 or days_remaining > 30:
            readiness = "Medium"
            message = "📚 You're making progress. Focus on weak areas."
        else:
            readiness = "Low"
            message = "⚠️ Need to accelerate. Prioritize exam-critical topics."
        
        return {
            "readiness_level": readiness,
            "message": message,
            "days_remaining": days_remaining,
            "average_mastery": round(avg_mastery, 1),
            "weak_topics_count": len(weak_topics),
            "recommended_daily_hours": round(max(2, (100 - avg_mastery) / 10), 1)
        }
