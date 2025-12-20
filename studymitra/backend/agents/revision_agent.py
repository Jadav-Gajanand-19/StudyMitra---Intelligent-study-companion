"""
Revision Agent - Generate revision plans, suggest sessions, create flashcards
Uses spaced repetition algorithm
"""

import google.generativeai as genai
from typing import Dict, List
import json
from datetime import datetime, timedelta


class RevisionAgent:
    def __init__(self, model):
        self.model = model
    
    async def generate_revision_plan(
        self,
        user_id: str,
        weak_topics: List[Dict]
    ) -> Dict:
        """AI creates personalized revision schedule based on weak areas"""
        
        prompt = f"""
Create a focused revision plan for weak topics using spaced repetition.

**Weak Topics (by mastery %):**
{json.dumps(weak_topics[:5], indent=2)}

**Requirements:**
1. Prioritize weakest topics first
2. Use spaced repetition: Day 1, Day 3, Day 7, Day 14
3. Mix concept review with practice problems
4. Each session 30-60 minutes
5. Plan for next 2 weeks

**Output (JSON):**
{{
    "sessions": [
        {{
            "topic": "Thermodynamics - Laws",
            "type": "concept_review",
            "duration_minutes": 45,
            "scheduled_date": "2025-12-21",
            "resources": ["NCERT Chapter 12", "Video: Laws of Thermodynamics"],
            "priority": "high"
        }},
        {{
            "topic": "Thermodynamics - Laws",
            "type": "practice_problems",
            "duration_minutes": 60,
            "scheduled_date": "2025-12-24",
            "resources": ["Practice Set 3", "Previous Year Questions"],
            "priority": "high"
        }}
    ],
    "total_duration_minutes": 420,
    "focus_areas": ["Thermodynamics", "Organic Chemistry"]
}}

Generate now.
"""
        
        try:
            response = self.model.generate_content(prompt)
            text = response.text.strip()
            
            if "```json" in text:
                text = text.split("```json")[1].split("```")[0].strip()
            
            plan = json.loads(text)
            plan['generated_at'] = datetime.now().isoformat()
            plan['user_id'] = user_id
            
            return plan
        except Exception as e:
            # Fallback plan
            return self._generate_fallback_plan(weak_topics)
    
    def _generate_fallback_plan(self, weak_topics: List[Dict]) -> Dict:
        """Simple fallback revision plan"""
        sessions = []
        start_date = datetime.now()
        
        for i, topic_data in enumerate(weak_topics[:5]):
            topic = topic_data.get('topic', 'Unknown Topic')
            
            # Concept review
            sessions.append({
                "topic": topic,
                "type": "concept_review",
                "duration_minutes": 45,
                "scheduled_date": (start_date + timedelta(days=i*2)).strftime("%Y-%m-%d"),
                "priority": "high" if topic_data.get('mastery_percent', 0) < 50 else "medium"
            })
            
            # Practice
            sessions.append({
                "topic": topic,
                "type": "practice_problems",
                "duration_minutes": 60,
                "scheduled_date": (start_date + timedelta(days=i*2+3)).strftime("%Y-%m-%d"),
                "priority": "high" if topic_data.get('mastery_percent', 0) < 50 else "medium"
            })
        
        return {
            "sessions": sessions,
            "total_duration_minutes": len(sessions) * 52,
            "focus_areas": [t['topic'].split(' - ')[0] for t in weak_topics[:3]]
        }
    
    def suggest_revision_session(
        self,
        topic_mastery: List[Dict],
        last_revised: Dict
    ) -> Dict:
        """What to revise today (spaced repetition logic)"""
        
        today = datetime.now()
        
        # Find topics due for revision
        due_topics = []
        
        for topic_data in topic_mastery:
            topic = topic_data.get('topic', '')
            mastery = topic_data.get('mastery_percent', 0)
            last_review = last_revised.get(topic)
            
            if last_review:
                last_review_date = datetime.fromisoformat(last_review)
                days_since = (today - last_review_date).days
                
                # Spaced repetition intervals
                if mastery < 50 and days_since >= 1:
                    due_topics.append({'topic': topic, 'mastery': mastery, 'priority': 1})
                elif mastery < 70 and days_since >= 3:
                    due_topics.append({'topic': topic, 'mastery': mastery, 'priority': 2})
                elif days_since >= 7:
                    due_topics.append({'topic': topic, 'mastery': mastery, 'priority': 3})
            else:
                # Never revised - high priority
                due_topics.append({'topic': topic, 'mastery': mastery, 'priority': 0})
        
        # Sort by priority then by mastery
        due_topics.sort(key=lambda x: (x['priority'], x['mastery']))
        
        if due_topics:
            next_topic = due_topics[0]
            return {
                "topic": next_topic['topic'],
                "type": "mixed" if next_topic['mastery'] < 60 else "practice",
                "duration_minutes": 60 if next_topic['mastery'] < 60 else 45,
                "reason": f"Due for revision (mastery: {next_topic['mastery']}%)"
            }
        else:
            return {
                "topic": "All topics up to date!",
                "type": "general_review",
                "duration_minutes": 30,
                "reason": "Maintenance review"
            }
    
    async def create_flashcards(
        self,
        topic: str,
        content: str
    ) -> Dict:
        """Auto-generate flashcards from notes"""
        
        prompt = f"""
Create 5 flashcard Q&A pairs for revision.

**Topic:** {topic}
**Content:**
{content[:500]}...

**Output (JSON):**
{{
    "flashcards": [
        {{
            "front": "What is the first law of thermodynamics?",
            "back": "Energy cannot be created or destroyed, only transferred. ΔU = Q - W"
        }}
    ]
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
            return {
                "flashcards": [{
                    "front": f"Review {topic}",
                    "back": "Study the key concepts and formulas"
                }]
            }
