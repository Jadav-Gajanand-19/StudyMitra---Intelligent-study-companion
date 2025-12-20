"""
Assessment Agent - Generate quizzes and evaluate performance
Identifies weak areas through quiz analysis
"""

import google.generativeai as genai
from typing import Dict, List
import json
from datetime import datetime


class AssessmentAgent:
    def __init__(self, model):
        self.model = model
    
    async def generate_quiz(
        self,
        subject: str,
        topic: str,
        difficulty: str,
        num_questions: int
    ) -> Dict:
        """Generate adaptive quiz questions"""
        
        prompt = f"""
Generate a high-quality multiple-choice quiz.

**Subject:** {subject}
**Topic:** {topic}
**Difficulty:** {difficulty}
**Questions:** {num_questions}

**Requirements:**
1. Each question has exactly 4 options
2. Only one correct answer
3. Include formula/diagram hints where needed
4. Test understanding, not just memory
5. Vary question types (conceptual, numerical, application)

**Output (JSON):**
{{
    "quiz_id": "quiz_{subject.lower()}_{topic.lower()}_{datetime.now().strftime('%Y%m%d')}",
    "questions": [
        {{
            "id": 1,
            "question": "A 5kg block is subjected to...",
            "formula_hint": "F = ma, f = μN",
            "options": {{
                "A": "3.0 m/s²",
                "B": "3.8 m/s²",
                "C": "4.0 m/s²",
                "D": "5.0 m/s²"
            }},
            "correct_answer": "B",
            "explanation": "Net force = Applied - Friction...",
            "difficulty": "{difficulty}"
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
            
            quiz = json.loads(text)
            quiz['generated_at'] = datetime.now().isoformat()
            
            return quiz
        except Exception as e:
            return {"error": str(e)}
    
    async def evaluate_answer(
        self,
        question: str,
        user_answer: str,
        correct_answer: str,
        confidence: str
    ) -> Dict:
        """AI evaluates answer and provides feedback"""
        
        is_correct = user_answer == correct_answer
        
        prompt = f"""
Provide brief feedback on this quiz answer.

**Question:** {question}
**User Answer:** {user_answer}
**Correct Answer:** {correct_answer}
**Result:** {"Correct" if is_correct else "Incorrect"}
**Confidence:** {confidence}

**Give:**
1. One-line feedback (encourage if correct, guide if wrong)
2. Quick tip (max 20 words)

**Output (JSON):**
{{
    "is_correct": {str(is_correct).lower()},
    "feedback": "Great! Your understanding of...",
    "tip": "Remember: Force = mass × acceleration"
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
                "is_correct": is_correct,
                "feedback": "Correct!" if is_correct else "Not quite. Review the concept.",
                "tip": "Practice more problems on this topic"
            }
    
    async def analyze_performance(
        self,
        quiz_results: List[Dict]
    ) -> Dict:
        """Identify weak areas from quiz history"""
        
        # Calculate topic-wise performance
        topic_scores = {}
        for result in quiz_results:
            topic = result.get('topic', 'Unknown')
            score = result.get('score_percent', 0)
            
            if topic not in topic_scores:
                topic_scores[topic] = []
            topic_scores[topic].append(score)
        
        # Find weak topics (avg < 70%)
        weak_topics = []
        for topic, scores in topic_scores.items():
            avg = sum(scores) / len(scores)
            if avg < 70:
                weak_topics.append({
                    "topic": topic,
                    "mastery_percent": round(avg, 1),
                    "attempts": len(scores)
                })
        
        # Sort by mastery (weakest first)
        weak_topics.sort(key=lambda x: x['mastery_percent'])
        
        prompt = f"""
Based on quiz performance, generate quick AI advice.

**Weak Topics:** {json.dumps(weak_topics[:3], indent=2)}

**Provide:**
- One-line insight (what's the pattern?)
- Quick action (what to do next?)

**Output (JSON):**
{{
    "insight": "You're struggling with application problems",
    "action": "Practice 5 numericals daily on weak topics"
}}
"""
        
        try:
            response = self.model.generate_content(prompt)
            text = response.text.strip()
            
            if "```json" in text:
                text = text.split("```json")[1].split("```")[0].strip()
            
            ai_advice = json.loads(text)
        except:
            ai_advice = {
                "insight": "Some topics need more practice",
                "action": "Review weak areas daily"
            }
        
        return {
            "weak_topics": weak_topics,
            "ai_insight": ai_advice['insight'],
            "recommended_action": ai_advice['action']
        }
    
    async def generate_next_question(
        self,
        current_performance: Dict,
        topic: str
    ) -> Dict:
        """Adaptive difficulty - next question based on performance"""
        
        # Adjust difficulty
        correct_rate = current_performance.get('correct_rate', 0.5)
        
        if correct_rate > 0.8:
            difficulty = "hard"
        elif correct_rate < 0.5:
            difficulty = "easy"
        else:
            difficulty = "medium"
        
        # Generate one question
        quiz = await self.generate_quiz(
            subject=current_performance.get('subject', 'Math'),
            topic=topic,
            difficulty=difficulty,
            num_questions=1
        )
        
        if 'questions' in quiz and len(quiz['questions']) > 0:
            return {
                "question": quiz['questions'][0],
                "difficulty": difficulty,
                "reason": f"Adjusted to {difficulty} based on {correct_rate*100:.0f}% accuracy"
            }
        
        return {"error": "Failed to generate question"}
