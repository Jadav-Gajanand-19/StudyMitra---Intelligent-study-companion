"""
Motivation Agent - Track streaks, detect burnout, provide encouragement
"""

import google.generativeai as genai
from datetime import datetime, timedelta
from typing import Dict, List
import json


class MotivationAgent:
    def __init__(self, model):
        self.model = model
    
    async def generate_motivational_message(
        self,
        user_id: str,
        mood: str,
        streak: int
    ) -> Dict:
        """AI generates personalized motivation based on mood"""
        
        prompt = f"""
Generate a brief, encouraging message for a student.

**Context:**
- Current mood: {mood}
- Study streak: {streak} days

**Requirements:**
1. Be empathetic and supportive
2. Acknowledge their current state
3. Provide actionable advice (max 2 sentences)
4. Be energizing, not preachy

**Output (JSON):**
{{
    "message": "Glad you're feeling calm! It's a great state for deep work...",
    "tip": "Tackle that Physics chapter while your focus is steady",
    "emoji": "✨"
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
            # Fallback messages
            messages = {
                "Calm": {
                    "message": "Glad you're feeling calm! It's a great state for deep work.",
                    "tip": "Let's tackle that Physics chapter while your focus is steady.",
                    "emoji": "✨"
                },
                "Motivated": {
                    "message": f"Amazing energy! Your {streak}-day streak shows your commitment!",
                    "tip": "Channel this into your hardest topic today!",
                    "emoji": "🔥"
                },
                "Anxious": {
                    "message": "It's okay to feel anxious. Deep breaths help.",
                    "tip": "Start with an easy topic to build momentum.",
                    "emoji": "🌊"
                },
                "Stressed": {
                    "message": "You're doing more than you think. Take a break if needed.",
                    "tip": "5-minute walk, then 25-minute focused session.",
                    "emoji": "💪"
                }
            }
            
            return messages.get(mood, messages["Calm"])
    
    def calculate_burnout_risk(
        self,
        weekly_study_hours: float,
        consecutive_days: int,
        avg_session_duration: float
    ) -> Dict:
        """Analyze study patterns to detect burnout"""
        
        risk_score = 0
        factors = []
        
        # Check weekly hours
        if weekly_study_hours > 50:
            risk_score += 3
            factors.append("Very high weekly hours (>50h)")
        elif weekly_study_hours > 35:
            risk_score += 1
            factors.append("High weekly hours (35-50h)")
        
        # Check consecutive days
        if consecutive_days > 14:
            risk_score += 2
            factors.append(f"Long streak without breaks ({consecutive_days} days)")
        
        # Check session length
        if avg_session_duration > 3:
            risk_score += 1
            factors.append("Very long study sessions (>3h)")
        
        # Determine risk level
        if risk_score >= 4:
            risk = "High"
            message = "⚠️ Burnout risk detected! You're pushing too hard."
            suggestion = "Take a full day off. Your brain needs rest to consolidate learning. Try the Pomodoro technique: 25min work, 5min break."
        elif risk_score >= 2:
            risk = "Medium"
            message = "✅ Good pace, but watch for fatigue signs."
            suggestion = "Maintain balance. Include short breaks and physical activity. Consider one rest day this week."
        else:
            risk = "Low"
            message = "💚 Healthy, sustainable study pace!"
            suggestion = "Great balance! Keep up the consistency."
        
        return {
            "risk_level": risk,
            "risk_score": risk_score,
            "message": message,
            "suggestion": suggestion,
            "factors": factors,
            "weekly_hours": weekly_study_hours
        }
    
    async def suggest_break(
        self,
        study_duration_minutes: int
    ) -> Dict:
        """AI suggests when to take a break"""
        
        if study_duration_minutes >= 120:
            return {
                "should_break": True,
                "reason": "You've been studying for 2+ hours",
                "break_duration": 15,
                "activity_suggestion": "Take a walk, stretch, or grab water"
            }
        elif study_duration_minutes >= 60:
            return {
                "should_break": True,
                "reason": "One hour complete - time for a quick break",
                "break_duration": 5,
                "activity_suggestion": "Stand up, look away from screen, deep breaths"
            }
        else:
            return {
                "should_break": False,
                "reason": "Keep going! You're in the zone",
                "next_break_in": 60 - study_duration_minutes
            }
