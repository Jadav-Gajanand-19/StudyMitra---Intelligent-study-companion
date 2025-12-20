"""
StudyMitra Backend API - 5 AI Agents
Powered by Google Gemini 2.0 Flash

This FastAPI server implements 5 specialized AI agents:
1. Planner Agent: Generates study schedules
2. Tutor Agent: Explains concepts & answers questions
3. Assessment Agent: Creates quizzes & evaluates performance
4. Motivation Agent: Tracks streaks & prevents burnout
5. Progress Agent: Analyzes performance trends
"""

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import google.generativeai as genai
import os
from dotenv import load_dotenv
import json
from typing import List, Dict, Optional

# Load environment variables
load_dotenv()

# Configure Gemini API
GEMINI_API_KEY = os.getenv('GEMINI_API_KEY', '')
if GEMINI_API_KEY and GEMINI_API_KEY != 'your_api_key_here':
    genai.configure(api_key=GEMINI_API_KEY)
    model = genai.GenerativeModel('gemini-2.0-flash-exp')
    print("✅ Gemini API configured successfully")
else:
    model = None
    print("⚠️  GEMINI_API_KEY not configured. Get your key from: https://aistudio.google.com/app/apikey")

# Initialize FastAPI
app = FastAPI(
    title="StudyMitra API",
    description="AI-Powered Study Assistant with 5 Specialized Agents",
    version="1.0.0"
)

# Enable CORS for Flutter app
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, specify exact origins
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ==================== REQUEST/RESPONSE MODELS ====================

class StudyPlanRequest(BaseModel):
    subjects: List[str]
    exam_dates: Dict[str, str]
    user_id: str
    exam_type: Optional[str] = "BOARD"  # JEE, NEET, UPSC, CAT, BOARD

class TutorRequest(BaseModel):
    question: str
    context: Optional[str] = ""
    user_id: str
    exam_type: Optional[str] = "BOARD"

class QuizRequest(BaseModel):
    subject: str
    topic: str
    num_questions: int = 5
    difficulty: str = "medium"
    exam_type: Optional[str] = "BOARD"

class QuizSubmission(BaseModel):
    quiz_id: str
    user_answers: List[str]
    user_id: str

# ==================== HELPER FUNCTIONS ====================

def generate_ai_response(prompt: str, parse_json: bool = False):
    """Generate response using Gemini API"""
    if not model:
        return {"error": "Gemini API not configured. Please add your API key to the .env file"}
    
    try:
        response = model.generate_content(prompt)
        text = response.text.strip()
        
        if parse_json:
            # Extract JSON from markdown code blocks if present
            if "```json" in text:
                text = text.split("```json")[1].split("```")[0].strip()
            elif "```" in text:
                text = text.split("```")[1].split("```")[0].strip()
            
            try:
                return json.loads(text)
            except json.JSONDecodeError:
                return {"raw_response": text, "parsing_error": True}
        
        return text
    except Exception as e:
        return {"error": str(e)}

# ==================== ROOT & HEALTH CHECK ====================

@app.get("/")
def root():
    """API root endpoint"""
    return {
        "message": "StudyMitra API is running 🚀",
        "version": "1.0.0",
        "status": "healthy",
        "gemini_configured": model is not None,
        "docs": "/docs",
        "agents": [
            "Planner (/api/planner/create-plan)",
            "Tutor (/api/tutor/ask)",
            "Assessment (/api/assessment/generate-quiz)",
            "Motivation (/api/motivation/daily-message)",
            "Progress (/api/progress/weekly-report)"
        ]
    }

@app.get("/health")
def health_check():
    """Detailed health check"""
    return {
        "status": "healthy",
        "gemini_configured": model is not None,
        "env_variables": {
            "GEMINI_API_KEY": "✅ Configured" if GEMINI_API_KEY and GEMINI_API_KEY != 'your_api_key_here' else "❌ Not set"
        }
    }

# ==================== 1. PLANNER AGENT ====================

@app.post("/api/planner/create-plan")
async def create_study_plan(request: StudyPlanRequest):
    """
    Planner Agent: Generates personalized weekly study schedules
    
    Uses spaced repetition, prioritizes by exam proximity, prevents burnout
    Customized for exam type: {request.exam_type}
    """
    try:
        # Exam-specific guidance
        exam_context = {
            "JEE": "Focus on problem-solving, numerical ability, and conceptual clarity. Include previous year questions practice.",
            "NEET": "Emphasize NCERT thoroughly, biological concepts with diagrams, and medical terminology.",
            "UPSC": "Cover current affairs daily, integrate multiple sources, practice answer writing, and revision cycles.",
            "CAT": "Focus on speed and accuracy, time management, mock tests, and quantitative aptitude drills.",
            "BOARD": "Follow NCERT, practice sample papers, focus on exam pattern and marking scheme."
        }
        
        specific_guidance = exam_context.get(request.exam_type, exam_context["BOARD"])
        
        prompt = f"""
You are an expert study planner for {request.exam_type} examination prep. Create a realistic, balanced weekly study plan.

**Exam Type:** {request.exam_type}
**Specific Focus:** {specific_guidance}

**Input:**
- Subjects: {', '.join(request.subjects)}
- Exam Dates: {json.dumps(request.exam_dates, indent=2)}

**Requirements:**
1. Distribute subjects across Monday-Friday (keep weekends light)
2. Use spaced repetition: review topics 3 days after first study
3. Max 4 hours of study per day to prevent burnout
4. Prioritize subjects with nearest exam dates
5. Include 15-minute breaks every 2 hours
6. Schedule harder subjects in morning (10 AM - 12 PM)
7. **{request.exam_type}-specific:** {specific_guidance}

**Output Format (JSON only):**
{{
    "weekly_plan": [
        {{
            "day": "Monday",
            "tasks": [
                {{
                    "subject": "Mathematics",
                    "topic": "Calculus - Derivatives",
                    "time": "10:00 AM",
                    "duration": "2h",
                    "priority": "high",
                    "exam_focus": "Previous year questions" // Add this for competitive exams
                }}
            ]
        }}
    ]
}}

Generate the plan now.
"""
        
        result = generate_ai_response(prompt, parse_json=True)
        
        if isinstance(result, dict) and "error" in result:
            return {"success": False, "error": result["error"]}
        
        return {"success": True, "plan": result, "exam_type": request.exam_type}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Planner Agent error: {str(e)}")

# ==================== 2. TUTOR AGENT ====================

@app.post("/api/tutor/ask")
async def ask_tutor(request: TutorRequest):
    """
    Tutor Agent: Explains concepts and answers student questions
    
    Provides step-by-step explanations with real-world examples
    Customized for {request.exam_type} exam preparation
    """
    try:
        # Exam-specific teaching style
        exam_approach = {
            "JEE": "Focus on formula derivation, problem-solving techniques, and IIT-level question patterns. Include shortcuts and tricks.",
            "NEET": "Emphasize biological processes, diagrams, NCERT content alignment, and medical application context.",
            "UPSC": "Provide comprehensive answers with multiple dimensions (historical, geographical, economic perspectives). Include current examples.",
            "CAT": "Teach quick calculation methods, logical approaches, and time-saving techniques. Add practice problems.",
            "BOARD": "Follow NCERT line of thought, exam pattern, and marking scheme. Include board exam keywords."
        }
        
        teaching_style = exam_approach.get(request.exam_type, exam_approach["BOARD"])
        
        prompt = f"""
You are a patient, expert tutor for {request.exam_type} examination preparation.

**Teaching Approach for {request.exam_type}:** {teaching_style}

**Student Question:** {request.question}

**Context:** {request.context if request.context else 'General question'}

**Your Task:**
1. Provide a clear, simple explanation tailored for {request.exam_type} students
2. Break down complex ideas step-by-step
3. Use real-world examples and analogies
4. Avoid jargon - use plain language
5. Be encouraging and supportive
6. **{request.exam_type} Focus:** {teaching_style}

**Format your response with:**
- **Simple Explanation:** One-line summary
- **Step-by-Step Breakdown:** Numbered steps
- **Real-World Example:** Relatable scenario
- **Exam Tip ({request.exam_type}):** Specific advice for this exam
- **Key Takeaway:** Main concept to remember

Answer the question now.
"""
        
        result = generate_ai_response(prompt, parse_json=False)
        
        if isinstance(result, dict) and "error" in result:
            return {"success": False, "error": result["error"]}
        
        return {"success": True, "answer": result, "exam_type": request.exam_type}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Tutor Agent error: {str(e)}")

# ==================== 3. ASSESSMENT AGENT ====================

@app.post("/api/assessment/generate-quiz")
async def generate_quiz(request: QuizRequest):
    """
    Assessment Agent: Creates adaptive quizzes
    
    Generates {difficulty} level questions on specified topics
    """
    try:
        prompt = f"""
You are a quiz generator for students. Create a high-quality multiple-choice quiz.

**Subject:** {request.subject}
**Topic:** {request.topic}
**Difficulty:** {request.difficulty}
**Number of Questions:** {request.num_questions}

**Requirements:**
1. Each question must have exactly 4 options (A, B, C, D)
2. Only one correct answer per question
3. Include detailed explanation for correct answer
4. Questions should test understanding, not just memorization
5. Vary difficulty across questions

**Output Format (JSON only):**
{{
    "quiz_id": "quiz_{request.subject.lower().replace(' ', '_')}_{request.topic.lower().replace(' ', '_')}",
    "subject": "{request.subject}",
    "topic": "{request.topic}",
    "difficulty": "{request.difficulty}",
    "questions": [
        {{
            "id": 1,
            "question": "What is...?",
            "options": ["Option A", "Option B", "Option C", "Option D"],
            "correct_answer": "Option B",
            "explanation": "Option B is correct because..."
        }}
    ]
}}

Generate the quiz now.
"""
        
        result = generate_ai_response(prompt, parse_json=True)
        
        if isinstance(result, dict) and "error" in result:
            return {"success": False, "error": result["error"]}
        
        return {"success": True, "quiz": result}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Assessment Agent error: {str(e)}")

@app.post("/api/assessment/evaluate")
async def evaluate_quiz(submission: QuizSubmission):
    """Evaluate quiz submission (placeholder - in production, fetch quiz from Firestore)"""
    # Mock evaluation for demo
    return {
        "success": True,
        "score": 8,
        "total": 10,
        "percentage": 80,
        "weak_topics": ["Topic A", "Topic B"],
        "feedback": "Good performance! Focus on weak topics for improvement."
    }

# ==================== 4. MOTIVATION AGENT ====================

@app.get("/api/motivation/daily-message/{user_id}")
async def get_daily_motivation(user_id: str):
    """
    Motivation Agent: Provides personalized daily encouragement
    
    Tracks streaks and sends context-aware motivation
    """
    import random
    
    # In production, fetch actual streak from Firestore
    mock_streak = random.randint(1, 30)
    
    messages = [
        f"🔥 Day {mock_streak}! Your consistency is building momentum!",
        f"💪 {mock_streak}-day streak! Small steps lead to big results!",
        f"🌟 {mock_streak} days strong! You're creating a lasting habit!",
        f"🎯 Streak: {mock_streak} days. Every session counts!",
        f"📚 {mock_streak} consecutive days! Knowledge compounds daily!",
    ]
    
    return {
        "success": True,
        "message": random.choice(messages),
        "streak": mock_streak
    }

@app.get("/api/motivation/check-burnout/{user_id}")
async def check_burnout(user_id: str):
    """
    Detects burnout risk based on study hours
    
    Thresholds: >50h/week = high, 35-50h = medium, <35h = low
    """
    # In production, calculate from Firestore data
    import random
    weekly_hours = random.randint(20, 60)
    
    if weekly_hours > 50:
        return {
            "risk": "high",
            "weekly_hours": weekly_hours,
            "message": "⚠️ Burnout risk detected! You've studied 50+ hours this week.",
            "suggestion": "Take a full day off. Your brain needs rest to consolidate learning. Try the Pomodoro technique: 25min work, 5min break."
        }
    elif weekly_hours > 35:
        return {
            "risk": "medium",
            "weekly_hours": weekly_hours,
            "message": "✅ Good pace, but watch for fatigue signs.",
            "suggestion": "Maintain balance. Include short breaks and physical activity."
        }
    else:
        return {
            "risk": "low",
            "weekly_hours": weekly_hours,
            "message": "💚 Healthy, sustainable study pace!",
            "suggestion": "Great balance! Keep up the consistency."
        }

# ==================== 5. PROGRESS AGENT ====================

@app.get("/api/progress/weekly-report/{user_id}")
async def get_weekly_report(user_id: str):
    """
    Progress Agent: Generates performance analytics
    
    Analyzes trends and provides AI recommendations
    """
    # Mock data - in production, fetch from Firestore and analyze
    return {
        "success": True,
        "report": {
            "total_quizzes": 12,
            "average_score": 78.5,
            "improvement_trend": "improving",
            "study_hours": 24,
            "topics_mastered": 8,
            "weak_areas": ["Calculus - Derivatives", "Organic Chemistry"],
            "recommendation": "Strong week! Your avg score improved 5% to 78.5%. Focus 30min/day on Calculus derivatives - that's your quickest win. Use the Tutor Agent for step-by-step breakdowns. You're on track! 🎯"
        }
    }

@app.get("/api/progress/analytics/{user_id}")
async def get_analytics(user_id: str):
    """Get data for charts and visualizations"""
    return {
        "success": True,
        "analytics": {
            "quiz_scores_trend": [65, 70, 68, 75, 80, 78, 82],  # Last 7 quizzes
            "study_hours_per_day": [2, 3, 2.5, 4, 3, 2, 3.5],   # Last 7 days
            "subject_distribution": {
                "Mathematics": 30,
                "Physics": 25,
                "Chemistry": 20,
                "Biology": 15,
                "English": 10
            }
        }
    }

# ==================== RUN SERVER ====================

if __name__ == "__main__":
    import uvicorn
    print("\n" + "="*50)
    print("🚀 StudyMitra API Server")
    print("="*50)
    print(f"✅ 5 AI Agents Ready")
    print(f"📍 Server: http://localhost:8080")
    print(f"📚 API Docs: http://localhost:8080/docs")
    print(f"🔑 Gemini: {'Configured' if model else 'Not configured - add API key to .env'}")
    print("="*50 + "\n")
    
    uvicorn.run(app, host="0.0.0.0", port=8080)
