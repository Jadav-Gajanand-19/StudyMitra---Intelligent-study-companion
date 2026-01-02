# 📚 StudyMitra - AI-Powered Personalized Learning Companion

<div align="center">

![StudyMitra Logo](https://img.shields.io/badge/StudyMitra-AI%20Learning-667eea?style=for-the-badge&logo=graduation-cap&logoColor=white)

**Study Smarter. Not Harder.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter)](https://flutter.dev)
[![Python](https://img.shields.io/badge/Python-3.10+-3776AB?style=flat-square&logo=python)](https://python.org)
[![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black)](https://firebase.google.com)
[![Google AI](https://img.shields.io/badge/Google%20AI-Gemini-4285F4?style=flat-square&logo=google)](https://ai.google.dev)

[Features](#-features) • [Architecture](#-architecture) • [AI Agents](#-ai-agents) • [Installation](#-installation) • [Screenshots](#-screenshots)

</div>

---

## 📋 Table of Contents

1. [Abstract](#-abstract)
2. [Problem Statement](#-problem-statement)
3. [Our Solution](#-our-solution)
4. [What Makes Us Different](#-what-makes-us-different)
5. [Technology Stack](#-technology-stack)
6. [AI Agent Architecture](#-ai-agent-architecture)
7. [Features](#-features)
8. [Installation](#-installation)
9. [Project Structure](#-project-structure)
10. [API Documentation](#-api-documentation)

---

## 📝 Abstract

**StudyMitra** is an innovative AI-powered educational platform that revolutionizes personalized learning through a sophisticated multi-agent system. Unlike traditional learning apps that rely on static content delivery, StudyMitra employs **15 specialized AI agents** that work collaboratively to understand each student's unique learning patterns, identify knowledge gaps, predict exam questions, and provide real-time adaptive guidance.

The platform leverages **Google's Gemini AI** for natural language understanding, **Firebase** for real-time data synchronization, and **Flutter** for a seamless cross-platform experience. Our multi-agent architecture enables StudyMitra to function as a comprehensive AI study companion that adapts to individual learning styles, prevents burnout, and optimizes study schedules for maximum retention.

---

## 🎯 Problem Statement

### The Education Crisis

Modern students face unprecedented challenges in their academic journey:

| Challenge | Impact |
|-----------|--------|
| **Information Overload** | Students struggle to filter and prioritize vast amounts of study material |
| **One-Size-Fits-All Approach** | Traditional education ignores individual learning styles and paces |
| **Lack of Personalization** | Generic study plans fail to address specific weak areas |
| **Mental Health Concerns** | 78% of students report academic stress leading to burnout |
| **Ineffective Revision** | Students don't know which topics need more attention |
| **No Real-Time Feedback** | Delayed feedback on understanding and progress |
| **Doubt Resolution** | Students accumulate doubts with no immediate help |
| **Exam Anxiety** | Unpredictable exam patterns increase stress |

### Key Statistics

- 📉 **65%** of students use ineffective studying techniques
- 🧠 **45%** of study time is wasted on already-mastered concepts
- 😰 **73%** of students experience exam anxiety
- ⏰ **40%** of students procrastinate due to lack of structured guidance

---

## 💡 Our Solution

StudyMitra addresses these challenges through an **Agentic AI Architecture** where multiple specialized AI agents collaborate to provide a holistic learning experience:

```
┌─────────────────────────────────────────────────────────────────┐
│                      STUDYMITRA PLATFORM                         │
├─────────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐              │
│  │   TUTOR     │  │  PLANNER    │  │ ASSESSMENT  │              │
│  │   AGENT     │  │   AGENT     │  │   AGENT     │              │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘              │
│         │                │                │                      │
│         └────────────────┼────────────────┘                      │
│                          ▼                                       │
│              ┌───────────────────────┐                          │
│              │   CONTEXT MANAGER     │                          │
│              │   (JsonManager)       │                          │
│              └───────────┬───────────┘                          │
│                          │                                       │
│    ┌─────────────────────┼─────────────────────┐                │
│    ▼                     ▼                     ▼                │
│ ┌──────────┐      ┌──────────┐         ┌──────────┐            │
│ │ WELLNESS │      │ PROGRESS │         │  EXAM    │            │
│ │  AGENTS  │      │  AGENTS  │         │ PREDICTOR│            │
│ └──────────┘      └──────────┘         └──────────┘            │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🏆 What Makes Us Different

### Comparison with Existing Solutions

| Feature | Traditional Apps | Tutoring Platforms | **StudyMitra** |
|---------|------------------|-------------------|----------------|
| Personalization | ❌ Static | ⚠️ Manual | ✅ **AI-Driven** |
| Multi-Agent System | ❌ No | ❌ No | ✅ **15 Agents** |
| Real-Time Adaptation | ❌ No | ⚠️ Limited | ✅ **Continuous** |
| Burnout Prevention | ❌ No | ❌ No | ✅ **Proactive** |
| Exam Prediction | ❌ No | ❌ No | ✅ **RAG-Based** |
| Learning Style Analysis | ❌ No | ⚠️ Basic | ✅ **Advanced AI** |
| Context Memory | ❌ No | ❌ No | ✅ **Persistent** |
| Cross-Agent Collaboration | ❌ No | ❌ No | ✅ **Automatic** |

### Our Key Differentiators

1. **🤖 Multi-Agent Intelligence**
   - 15 specialized AI agents working in harmony
   - Each agent is an expert in its domain
   - Agents share context for holistic understanding

2. **🧠 Persistent Memory System**
   - JsonManager maintains user context across sessions
   - Agents remember past interactions and preferences
   - Enables truly personalized long-term learning support

3. **📊 Proactive Interventions**
   - Burnout detection before it happens
   - Procrastination pattern recognition
   - Automatic study schedule optimization

4. **🎯 Exam Intelligence**
   - RAG-based exam question prediction
   - Past paper analysis for pattern recognition
   - Topic frequency analysis for prioritization

5. **💪 Holistic Wellness Integration**
   - Mental health monitoring
   - Break reminders and meditation suggestions
   - Study-life balance optimization

---

## 🛠 Technology Stack

### Frontend - Mobile & Web Application

| Technology | Purpose |
|------------|---------|
| **Flutter 3.x** | Cross-platform UI framework |
| **Dart** | Programming language |
| **Provider** | State management |
| **Firebase Auth** | User authentication |
| **Cloud Firestore** | Real-time database |
| **Firebase Storage** | File storage |

### Backend - AI Agent System

| Technology | Purpose |
|------------|---------|
| **Python 3.10+** | Backend language |
| **FastAPI** | REST API framework |
| **Google Gemini AI** | Large Language Model |
| **LangChain** | Agent orchestration |
| **Render** | Cloud deployment |

### Infrastructure

| Service | Purpose |
|---------|---------|
| **Firebase** | Authentication, Database, Storage |
| **Render** | Backend hosting |
| **Google AI Studio** | AI model access |

---

## 🤖 AI Agent Architecture

StudyMitra employs **15 specialized AI agents**, each designed for a specific aspect of the learning journey:

### Core Learning Agents

| # | Agent Name | Purpose | Key Capabilities |
|---|------------|---------|------------------|
| 1 | **Tutor Agent** | Primary learning companion | Explains concepts, answers doubts, provides examples |
| 2 | **Assessment Agent** | Quiz and test generation | Generates adaptive quizzes, evaluates answers, provides feedback |
| 3 | **Planner Agent** | Study schedule creation | Creates personalized weekly plans, optimizes time allocation |
| 4 | **File Analyzer Agent** | Document understanding | Analyzes PDFs/images, extracts key concepts, summarizes content |

### Progress & Analytics Agents

| # | Agent Name | Purpose | Key Capabilities |
|---|------------|---------|------------------|
| 5 | **Progress Agent** | Performance tracking | Analyzes trends, identifies improvements, generates insights |
| 6 | **Concept Gap Detector** | Knowledge gap identification | Finds weak areas, suggests focused revision topics |
| 7 | **Learning Style Profiler** | Learning preference analysis | Identifies visual/auditory/kinesthetic preferences |

### Wellness & Motivation Agents

| # | Agent Name | Purpose | Key Capabilities |
|---|------------|---------|------------------|
| 8 | **Burnout Prevention Agent** | Mental health monitoring | Detects stress patterns, suggests breaks, monitors wellness |
| 9 | **Motivation Agent** | Encouragement & support | Provides affirmations, celebrates achievements, boosts morale |
| 10 | **Confidence Builder Agent** | Self-efficacy enhancement | Tracks improvements, highlights strengths, builds confidence |
| 11 | **Procrastination Pattern Agent** | Behavior analysis | Identifies delay patterns, suggests interventions |

### Advanced Learning Agents

| # | Agent Name | Purpose | Key Capabilities |
|---|------------|---------|------------------|
| 12 | **Exam Predictor Agent** | Question prediction | Analyzes past papers, predicts likely questions, identifies patterns |
| 13 | **Revision Optimizer Agent** | Spaced repetition | Schedules reviews, optimizes retention, prioritizes weak topics |
| 14 | **Study Session Reflection Agent** | Session analysis | Reviews study sessions, provides feedback, suggests improvements |
| 15 | **Doubt Consolidation Agent** | Doubt management | Consolidates similar doubts, prioritizes resolution, tracks clarity |

### Agent Communication Flow

```
User Input
    │
    ▼
┌─────────────────┐
│  API Gateway    │
│  (FastAPI)      │
└────────┬────────┘
         │
         ▼
┌─────────────────┐     ┌─────────────────┐
│ Context Manager │◄────│  JsonManager    │
│ (Route Handler) │     │  (User State)   │
└────────┬────────┘     └─────────────────┘
         │
    ┌────┴────┬────────┬────────┐
    ▼         ▼        ▼        ▼
┌───────┐ ┌───────┐ ┌───────┐ ┌───────┐
│Tutor  │ │Assess │ │Plan   │ │Well-  │
│Agent  │ │Agent  │ │Agent  │ │ness   │
└───┬───┘ └───┬───┘ └───┬───┘ └───┬───┘
    │         │        │        │
    └─────────┴────────┴────────┘
                  │
                  ▼
         ┌─────────────────┐
         │  Gemini AI      │
         │  (LLM Engine)   │
         └─────────────────┘
```

---

## ✨ Features

### 1. 🎓 AI Tutor
- **Natural Language Conversations**: Ask questions in plain language
- **File Analysis**: Upload PDFs, images, or documents for AI analysis
- **Typewriter Effect**: Beautiful animated responses
- **Context Awareness**: Remembers previous conversations
- **Multi-Subject Support**: Physics, Chemistry, Math, Biology, and more

### 2. 📝 Smart Assessments
- **Adaptive Quizzes**: Difficulty adjusts based on performance
- **Multiple Question Types**: MCQ, True/False, Fill-in-blanks
- **Instant Feedback**: Detailed explanations for each answer
- **Performance Tracking**: Historical quiz data and trends
- **Subject-Specific Tests**: Tailored to exam requirements

### 3. 📅 Intelligent Study Planner
- **AI-Generated Schedules**: Personalized weekly study plans
- **Subject Hour Allocation**: Set hours per subject
- **Exam Countdown**: Visual countdown to upcoming exams
- **YouTube Integration**: Direct links to relevant video tutorials
- **Dynamic Adjustments**: Plans adapt based on progress

### 4. 🔮 Exam Predictor
- **RAG-Based Analysis**: Uses past papers for prediction
- **Topic Frequency**: Shows which topics appear most often
- **Mock Test Generation**: Creates predicted question papers
- **Subject-Wise Insights**: Detailed analysis per subject

### 5. 💆 Wellness Dashboard
- **Burnout Risk Monitor**: Real-time stress level assessment
- **Study-Break Balance**: Recommends optimal break times
- **Mood Tracking**: Monitors emotional well-being
- **Meditation Suggestions**: Guided relaxation exercises
- **Health Tips**: Personalized wellness recommendations

### 6. 📊 Progress Analytics
- **Visual Charts**: Graphs showing performance trends
- **Subject-Wise Analysis**: Breakdown by topic
- **Improvement Tracking**: Week-over-week comparisons
- **Strength/Weakness Identification**: Clear insights

### 7. 🧠 Learning Style Profiler
- **VARK Analysis**: Visual, Auditory, Read/Write, Kinesthetic
- **Personalized Tips**: Study strategies based on style
- **Adaptive Content**: Recommendations match learning preference

### 8. ❓ Doubt Manager
- **Quick Doubt Entry**: Add doubts with one tap
- **AI Consolidation**: Groups similar doubts together
- **In-app Resolution**: Get answers without leaving the app
- **Priority Ranking**: Most important doubts first

### 9. ⏱️ Focus Timer
- **Pomodoro Technique**: Structured study sessions
- **Customizable Intervals**: Set work/break durations
- **Session Tracking**: Records all study sessions
- **Streak Maintenance**: Gamified consistency tracking

### 10. 🔥 Streak System
- **Daily Streaks**: Visual streak counter
- **Heatmap Calendar**: GitHub-style activity visualization
- **Achievements**: Unlock badges for milestones
- **Motivation Boosts**: Encouragement at key moments

### 11. 📖 Revision Scheduler
- **Spaced Repetition**: Science-backed review intervals
- **Topic Prioritization**: Weak areas get more attention
- **Smart Reminders**: Notifications for upcoming revisions

### 12. 💬 Personalized Onboarding
- **Exam Selection**: JEE, NEET, SAT, CBSE, and more
- **AI Personality Choice**: Calm Mentor, Strict Coach, Friendly Buddy, Exam Strategist
- **Subject Configuration**: Based on exam type

---

## 🚀 Installation

### Prerequisites

- Flutter SDK 3.x
- Python 3.10+
- Firebase CLI
- Node.js (for Firebase functions)

### Frontend Setup

```bash
# Clone the repository
git clone https://github.com/yourusername/studymitra.git
cd studymitra

# Navigate to Flutter app
cd studymitra

# Install dependencies
flutter pub get

# Configure Firebase
flutterfire configure

# Run the app
flutter run -d chrome  # For web
flutter run -d <device_id>  # For mobile
```

### Backend Setup

```bash
# Navigate to backend
cd StudyMitra-Agents

# Create virtual environment
python -m venv venv
source venv/bin/activate  # Linux/Mac
.\venv\Scripts\activate   # Windows

# Install dependencies
pip install -r requirements.txt

# Set environment variables
export GOOGLE_API_KEY="your_gemini_api_key"

# Run the server
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

### Environment Variables

Create a `.env` file in the backend directory:

```env
GOOGLE_API_KEY=your_gemini_api_key
FIREBASE_PROJECT_ID=your_firebase_project_id
```

---

## 📁 Project Structure

```
StudyMitra/
├── studymitra/                    # Flutter Frontend
│   ├── lib/
│   │   ├── main.dart             # App entry point
│   │   ├── screens/              # UI Screens
│   │   │   ├── auth/             # Login/Signup
│   │   │   ├── home/             # Dashboard
│   │   │   ├── tutor/            # AI Tutor
│   │   │   ├── assessment/       # Quiz System
│   │   │   ├── planner/          # Study Planner
│   │   │   ├── wellness/         # Wellness Dashboard
│   │   │   ├── exam/             # Exam Predictor
│   │   │   ├── profile/          # Learning Style
│   │   │   ├── progress/         # Analytics
│   │   │   ├── doubt/            # Doubt Manager
│   │   │   ├── timer/            # Focus Timer
│   │   │   ├── revision/         # Revision Manager
│   │   │   └── onboarding/       # User Setup
│   │   ├── services/             # Business Logic
│   │   │   ├── api_service.dart  # Backend Communication
│   │   │   ├── auth_service.dart # Authentication
│   │   │   └── ai/               # AI Integration
│   │   └── widgets/              # Reusable Components
│   └── pubspec.yaml              # Dependencies
│
├── StudyMitra-Agents/             # Python Backend
│   ├── main.py                   # FastAPI Entry Point
│   ├── agents/                   # AI Agents
│   │   ├── tutor_agent.py
│   │   ├── assessment_agent.py
│   │   ├── planner_agent.py
│   │   ├── burnout_prevention_agent.py
│   │   ├── motivation_agent.py
│   │   ├── exam_predictor_agent.py
│   │   ├── concept_gap_detector_agent.py
│   │   ├── learning_style_profiler_agent.py
│   │   ├── progress_agent.py
│   │   ├── confidence_builder_agent.py
│   │   ├── procrastination_pattern_agent.py
│   │   ├── revision_optimizer_agent.py
│   │   ├── study_session_reflection_agent.py
│   │   ├── doubt_consolidation_agent.py
│   │   └── file_analyzer_agent.py
│   ├── routes/                   # API Routes
│   │   └── compatibility.py
│   ├── requirements.txt          # Python Dependencies
│   └── render.yaml               # Deployment Config
│
└── README.md                     # This file
```

---

## 🔌 API Documentation

### Base URL
- **Development**: `http://localhost:8000`
- **Production**: `https://studymitra-agents-prod.onrender.com`

### Core Endpoints

#### Tutor Agent
```http
POST /api/tutor/chat
Content-Type: application/json

{
  "message": "Explain Newton's laws of motion",
  "user_id": "user123",
  "context": {...}
}
```

#### Assessment Agent
```http
POST /api/assessment/generate-quiz
Content-Type: application/json

{
  "subject": "Physics",
  "topic": "Mechanics",
  "difficulty": "medium",
  "num_questions": 10
}
```

#### Study Planner
```http
POST /api/planner/create
Content-Type: application/json

{
  "subjects": ["Physics", "Chemistry", "Math"],
  "exam_dates": {"Physics": "2025-03-15"},
  "daily_hours": 6
}
```

#### Wellness Check
```http
POST /api/wellness/burnout-check
Content-Type: application/json

{
  "user_id": "user123",
  "recent_activity": {...}
}
```

---

## 🎨 UI/UX Design Philosophy

- **Dark Theme**: Easy on eyes during long study sessions
- **Gradient Accents**: Modern, engaging visual style
- **Micro-Animations**: Delightful interaction feedback
- **Accessibility**: High contrast, readable fonts
- **Responsive**: Adapts to all screen sizes

---

## 🔒 Security & Privacy

- **Firebase Authentication**: Secure user management
- **Firestore Rules**: Data access control
- **No Third-Party Data Sharing**: User data stays private
- **Encrypted Communication**: HTTPS for all API calls

---

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md).

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 👥 Team

Built with ❤️ by Team AI101 for Agentathon 2024

---

## 🙏 Acknowledgments

- **Google AI** for Gemini API
- **Firebase** for backend infrastructure
- **Flutter Team** for the amazing framework
- **FastAPI** for efficient API development

---

<div align="center">

**⭐ Star this repository if you find it helpful!**

Made with 💜 in India

</div>
