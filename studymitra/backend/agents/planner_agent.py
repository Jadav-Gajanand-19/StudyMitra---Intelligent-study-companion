"""
Planner Agent - Generate personalized study schedules
Integrates with Firestore to save and retrieve study plans
"""

import google.generativeai as genai
from datetime import datetime, timedelta
from typing import Dict, List
import json


class PlannerAgent:
    def __init__(self, model):
        self.model = model
    
    async def generate_study_plan(
        self, 
        user_id: str,
        exam_date: str,
        weak_topics: List[str],
        daily_hours: int,
        subjects: List[str]
    ) -> Dict:
        """
        Generate AI-powered weekly study schedule
        
        Args:
            user_id: Firebase user ID
            exam_date: Target exam date (YYYY-MM-DD)
            weak_topics: Topics user is weak in
            daily_hours: Available study hours per day
            subjects: List of subjects to study
        
        Returns:
            Dict with weekly_plan and daily_sessions
        """
        # Calculate days until exam
        exam_dt = datetime.strptime(exam_date, "%Y-%m-%d")
        days_remaining = (exam_dt - datetime.now()).days
        
        prompt = f"""
You are an expert study planner. Generate a realistic weekly study schedule.

**Input:**
- Days until exam: {days_remaining}
- Weak topics: {', '.join(weak_topics)}
- Available hours/day: {daily_hours}
- Subjects: {', '.join(subjects)}

**Requirements:**
1. Prioritize weak topics (give them 40% more time)
2. Use spaced repetition - review topics after 3 days
3. Distribute across Monday-Friday (light weekends)
4. Schedule harder subjects in morning (10 AM - 12 PM)
5. Include 15-min breaks every 2 hours
6. Maximum {daily_hours} hours per day

**Output Format (JSON only):**
{{
    "weekly_plan": [
        {{
            "day": "Monday",
            "sessions": [
                {{
                    "subject": "Physics",
                    "topic": "Thermodynamics",
                    "time": "10:00 AM",
                    "duration_minutes": 120,
                    "type": "lecture",
                    "priority": "high",
                    "is_weak_topic": true
                }}
            ]
        }}
    ],
    "daily_sessions": [
        {{
            "subject": "Physics",
            "topic": "Thermodynamics - Laws",
            "duration_minutes": 120,
            "completed": false,
            "scheduled_date": "2025-12-21"
        }}
    ],
    "next_session": {{
        "subject": "Physics",
        "topic": "Thermodynamics",
        "recommended_time": "10:00 AM"
    }}
}}

Generate the plan now.
"""
        
        try:
            response = self.model.generate_content(prompt)
            text = response.text.strip()
            
            # Extract JSON
            if "```json" in text:
                text = text.split("```json")[1].split("```")[0].strip()
            elif "```" in text:
                text = text.split("```")[1].split("```")[0].strip()
            
            plan = json.loads(text)
            
            # Add metadata
            plan['user_id'] = user_id
            plan['generated_at'] = datetime.now().isoformat()
            plan['exam_date'] = exam_date
            plan['days_remaining'] = days_remaining
            
            return plan
            
        except Exception as e:
            return {
                "error": str(e),
                "fallback_plan": self._generate_fallback_plan(subjects, daily_hours)
            }
    
    async def suggest_next_session(self, weak_topics: List[str], completed_sessions: List[str]) -> Dict:
        """AI determines what to study next based on weak areas and completed work"""
        
        prompt = f"""
Based on user's progress, suggest the next study session.

**Weak Topics:** {', '.join(weak_topics)}
**Recently Completed:** {', '.join(completed_sessions[:5])}

**Suggest:**
1. Next topic to study (prioritize weak areas)
2. Type of session (lecture/practice/revision)
3. Recommended duration

**Output (JSON):**
{{
    "subject": "Physics",
    "topic": "Circular Motion",
    "duration_minutes": 60,
    "type": "practice",
    "reason": "This is a weak area and builds on previous topics"
}}
"""
        
        try:
            response = self.model.generate_content(prompt)
            text = response.text.strip()
            
            if "```json" in text:
                text = text.split("```json")[1].split("```")[0].strip()
            
            return json.loads(text)
        except:
            return {
                "subject": weak_topics[0].split(" - ")[0] if weak_topics else "Math",
                "topic": weak_topics[0] if weak_topics else "Practice Problems",
                "duration_minutes": 60,
                "type": "practice",
                "reason": "Focusing on weak area"
            }
    
    def _generate_fallback_plan(self, subjects: List[str], daily_hours: int) -> Dict:
        """Simple fallback plan if AI fails"""
        days = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
        plan = []
        
        for i, day in enumerate(days):
            subject = subjects[i % len(subjects)]
            plan.append({
                "day": day,
                "sessions": [{
                    "subject": subject,
                    "topic": f"{subject} - Core Concepts",
                    "time": "10:00 AM",
                    "duration_minutes": daily_hours * 60,
                    "type": "mixed",
                    "priority": "medium"
                }]
            })
        
        return {"weekly_plan": plan}
