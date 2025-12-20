"""
StudyMitra Backend API - Enhanced with 5 Specialized AI Agents
Powered by Google Gemini 2.0 Flash

All agents now support Firestore integration for zero-hardcoding architecture
"""

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import google.generativeai as genai
import os
from dotenv import load_dotenv
from typing import List, Dict, Optional
from datetime import datetime

# Import AI Agents
from agents import (
    PlannerAgent,
    AssessmentAgent,
    MotivationAgent,
    ProgressAgent,
    RevisionAgent
)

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
    print("⚠️  GEMINI_API_KEY not configured")

# Initialize AI Agents
planner_agent = PlannerAgent(model) if model else None
assessment_agent = AssessmentAgent(model) if model else None
motivation_agent = MotivationAgent(model) if model else None
progress_agent = ProgressAgent(model) if model else None
revision_agent = RevisionAgent(model) if model else None

# Initialize FastAPI
app = FastAPI(
    title="StudyMitra API - Enhanced",
    description="AI-Powered Study Assistant with Zero-Hardcoding Architecture",
    version="2.0.0"
)

# Enable CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ==================== REQUEST MODELS ====================

class GeneratePlanRequest(BaseModel):
    user_id: str
    exam_date: str
    weak_topics: List[str] = []
    daily_hours: int = 3
    subjects: List[str]

class NextSessionRequest(BaseModel):
    weak_topics: List[str]
    completed_sessions: List[str] = []

class GenerateQuizRequest(BaseModel):
    subject: str
    topic: str
    difficulty: str = "medium"
    num_questions: int = 5

class EvaluateAnswerRequest(BaseModel):
    question: str
    user_answer: str
    correct_answer: str
    confidence: str

class AnalyzePerformanceRequest(BaseModel):
    quiz_results: List[Dict]

class MoodFeedbackRequest(BaseModel):
    user_id: str
    mood: str
    streak: int = 0

class BurnoutCheckRequest(BaseModel):
    weekly_study_hours: float
    consecutive_days: int
    avg_session_duration: float

class MasteryRequest(BaseModel):
    quiz_results: List[Dict]

class TimeDistributionRequest(BaseModel):
    study_sessions: List[Dict]

class WeeklyReportRequest(BaseModel):
    user_id: str
    mastery_data: Dict
    time_data: Dict
    weak_topics: List[str] = []

class RevisionPlanRequest(BaseModel):
    user_id: str
    weak_topics: List[Dict]

class TutorRequest(BaseModel):
    question: str
    context: Optional[str] = ""
    user_id: str

# ==================== ROOT ====================

@app.get("/")
def root():
    return {
        "message": "StudyMitra API Enhanced 🚀",
        "version": "2.0.0",
        "status": "healthy",
        "agents_ready": {
            "planner": planner_agent is not None,
            "assessment": assessment_agent is not None,
            "motivation": motivation_agent is not None,
            "progress": progress_agent is not None,
            "revision": revision_agent is not None
        },
        "docs": "/docs"
    }

# ==================== PLANNER AGENT ====================

@app.post("/api/planner/generate")
async def generate_study_plan(request: GeneratePlanRequest):
    """Generate AI-powered weekly study schedule"""
    if not planner_agent:
        raise HTTPException(status_code=503, detail="Planner agent not available")
    
    try:
        plan = await planner_agent.generate_study_plan(
            user_id=request.user_id,
            exam_date=request.exam_date,
            weak_topics=request.weak_topics,
            daily_hours=request.daily_hours,
            subjects=request.subjects
        )
        return {"success": True, "plan": plan}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/planner/next-session")
async def suggest_next_session(request: NextSessionRequest):
    """AI determines what to study next"""
    if not planner_agent:
        raise HTTPException(status_code=503, detail="Planner agent not available")
    
    try:
        suggestion = await planner_agent.suggest_next_session(
            weak_topics=request.weak_topics,
            completed_sessions=request.completed_sessions
        )
        return {"success": True, "suggestion": suggestion}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ==================== ASSESSMENT AGENT ====================

@app.post("/api/assessment/generate-quiz")
async def generate_quiz(request: GenerateQuizRequest):
    """Generate adaptive quiz questions"""
    if not assessment_agent:
        raise HTTPException(status_code=503, detail="Assessment agent not available")
    
    try:
        quiz = await assessment_agent.generate_quiz(
            subject=request.subject,
            topic=request.topic,
            difficulty=request.difficulty,
            num_questions=request.num_questions
        )
        return {"success": True, "quiz": quiz}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/assessment/evaluate")
async def evaluate_answer(request: EvaluateAnswerRequest):
    """Evaluate answer and provide feedback"""
    if not assessment_agent:
        raise HTTPException(status_code=503, detail="Assessment agent not available")
    
    try:
        evaluation = await assessment_agent.evaluate_answer(
            question=request.question,
            user_answer=request.user_answer,
            correct_answer=request.correct_answer,
            confidence=request.confidence
        )
        return {"success": True, "evaluation": evaluation}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/assessment/analyze-performance")
async def analyze_performance(request: AnalyzePerformanceRequest):
    """Identify weak areas from quiz history"""
    if not assessment_agent:
        raise HTTPException(status_code=503, detail="Assessment agent not available")
    
    try:
        analysis = await assessment_agent.analyze_performance(
            quiz_results=request.quiz_results
        )
        return {"success": True, "analysis": analysis}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ==================== MOTIVATION AGENT ====================

@app.post("/api/motivation/mood-feedback")
async def get_mood_feedback(request: MoodFeedbackRequest):
    """Get AI feedback based on mood"""
    if not motivation_agent:
        raise HTTPException(status_code=503, detail="Motivation agent not available")
    
    try:
        feedback = await motivation_agent.generate_motivational_message(
            user_id=request.user_id,
            mood=request.mood,
            streak=request.streak
        )
        return {"success": True, "feedback": feedback}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/motivation/burnout-check")
async def check_burnout(request: BurnoutCheckRequest):
    """Detect burnout risk"""
    if not motivation_agent:
        raise HTTPException(status_code=503, detail="Motivation agent not available")
    
    try:
        risk_analysis = motivation_agent.calculate_burnout_risk(
            weekly_study_hours=request.weekly_study_hours,
            consecutive_days=request.consecutive_days,
            avg_session_duration=request.avg_session_duration
        )
        return {"success": True, "risk": risk_analysis}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ==================== PROGRESS AGENT ====================

@app.post("/api/progress/mastery")
async def calculate_mastery(request: MasteryRequest):
    """Calculate subject mastery from quiz history"""
    if not progress_agent:
        raise HTTPException(status_code=503, detail="Progress agent not available")
    
    try:
        mastery = progress_agent.calculate_subject_mastery(
            quiz_results=request.quiz_results
        )
        return {"success": True, "mastery": mastery}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/progress/time-distribution")
async def analyze_time_distribution(request: TimeDistributionRequest):
    """Analyze study time distribution"""
    if not progress_agent:
        raise HTTPException(status_code=503, detail="Progress agent not available")
    
    try:
        distribution = progress_agent.analyze_time_distribution(
            study_sessions=request.study_sessions
        )
        return {"success": True, "distribution": distribution}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/progress/weekly-report")
async def generate_weekly_report(request: WeeklyReportRequest):
    """AI-generated weekly insights"""
    if not progress_agent:
        raise HTTPException(status_code=503, detail="Progress agent not available")
    
    try:
        report = await progress_agent.generate_weekly_report(
            user_id=request.user_id,
            mastery_data=request.mastery_data,
            time_data=request.time_data,
            weak_topics=request.weak_topics
        )
        return {"success": True, "report": report}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ==================== REVISION AGENT ====================

@app.post("/api/revision/generate-plan")
async def generate_revision_plan(request: RevisionPlanRequest):
    """AI creates revision schedule"""
    if not revision_agent:
        raise HTTPException(status_code=503, detail="Revision agent not available")
    
    try:
        plan = await revision_agent.generate_revision_plan(
            user_id=request.user_id,
            weak_topics=request.weak_topics
        )
        return {"success": True, "plan": plan}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ==================== TUTOR AGENT (ORIGINAL) ====================

@app.post("/api/tutor/ask")
async def ask_tutor(request: TutorRequest):
    """AI Tutor - Answer questions"""
    if not model:
        raise HTTPException(status_code=503, detail="Model not available")
    
    try:
        prompt = f"""
You are a patient, expert tutor.

**Question:** {request.question}
**Context:** {request.context}

Provide:
1. Simple explanation
2. Step-by-step breakdown
3. Key takeaway

Be encouraging and supportive.
"""
        
        response = model.generate_content(prompt)
        return {"success": True, "answer": response.text}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ==================== RUN SERVER ====================

if __name__ == "__main__":
    import uvicorn
    print("\n" + "="*60)
    print("🚀 StudyMitra API Enhanced v2.0")
    print("="*60)
    print("✅ All 5 AI Agents Ready")
    print(f"📍 Server: http://localhost:8080")
    print(f"📚 API Docs: http://localhost:8080/docs")
    print("="*60 + "\n")
    
    uvicorn.run(app, host="0.0.0.0", port=8080)
