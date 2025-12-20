"""
StudyMitra AI Agents Package

Contains 5 specialized AI agents:
1. Planner Agent - Study schedule generation
2. Assessment Agent - Quiz generation and evaluation  
3. Motivation Agent - Streak tracking and encouragement
4. Progress Agent - Analytics and insights
5. Revision Agent - Spaced repetition planning
"""

from .planner_agent import PlannerAgent
from .assessment_agent import AssessmentAgent
from .motivation_agent import MotivationAgent
from .progress_agent import ProgressAgent
from .revision_agent import RevisionAgent

__all__ = [
    'PlannerAgent',
    'AssessmentAgent',
    'MotivationAgent',
    'ProgressAgent',
    'RevisionAgent'
]
