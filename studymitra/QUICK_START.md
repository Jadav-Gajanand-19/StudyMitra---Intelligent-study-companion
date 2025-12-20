# 🚀 StudyMitra - Quick Start Guide

## Prerequisites (One-Time Setup)

✅ Flutter SDK installed ([Download](https://docs.flutter.dev/get-started/install))  
✅ Python 3.9+ installed ([Download](https://www.python.org/downloads/))  
⚠️ **Need Gemini API Key** (Get free at: https://aistudio.google.com/app/apikey)

---

## Step 1: Get Gemini API Key (2 minutes)

1. Visit: **https://aistudio.google.com/app/apikey**
2. Click **"Create API Key"**
3. Copy the key (starts with `AIzaSy...`)
4. Keep it ready for Step 3

---

## Step 2: Setup Backend (3 minutes)

Open Terminal 1:

```bash
# Navigate to backend folder
cd D:\Agentathon\studymitra\backend

# Create virtual environment
python -m venv venv

# Activate virtual environment
venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt
```

---

## Step 3: Configure API Key

Create `.env` file in `backend` folder:

```bash
# In backend folder
copy .env.example .env
```

Then **edit `.env`** and add your Gemini API key:

```
GEMINI_API_KEY=your_actual_key_here
FIREBASE_PROJECT_ID=studymitra-prod
```

---

## Step 4: Run Backend Server

In Terminal 1 (backend folder):

```bash
python main.py
```

You should see:
```
🚀 StudyMitra API Server
✅ 5 AI Agents Ready
📍 Server: http://localhost:8080
```

**✅ Leave this terminal running!**

---

## Step 5: Run Flutter App

Open Terminal 2 (new terminal):

```bash
# Navigate to project root
cd D:\Agentathon\studymitra

# Run app in Chrome (fastest for testing)
flutter run -d chrome
```

**OR** run on Android emulator:

```bash
flutter run
```

---

## What You'll See

1. **Login Screen** - Purple gradient with Google Sign-In button
2. Click **"Sign in with Google"**
3. **Dashboard** - Home screen with metrics and navigation

**⚠️ Note:** Google Sign-In won't work without Firebase setup (optional for now)

---

## Test AI Features (Without Firebase)

The AI features require the backend to be running:

### Test Tutor Agent
1. Go to **Tutor** tab
2. Type: "Explain Newton's first law"
3. Click send
4. AI will respond with detailed explanation

### Test Quiz Generator
1. Go to **Quiz** tab
2. Fill in: Subject, Topic, Questions, Difficulty
3. Click **"Generate Quiz"**
4. AI creates custom quiz

---

## Troubleshooting

### Backend Issues

**"GEMINI_API_KEY not set"**
- Edit `backend\.env` and add your API key

**"Module not found"**
```bash
cd backend
pip install -r requirements.txt
```

### Flutter Issues

**"No devices found"**
```bash
# Run in Chrome
flutter run -d chrome

# Or start Android emulator first
flutter emulators --launch <emulator_name>
```

**"Failed to connect to backend"**
- Check backend is running on port 8080
- Check Terminal 1 for errors

---

## Quick Command Reference

**Start Backend:**
```bash
cd D:\Agentathon\studymitra\backend
venv\Scripts\activate
python main.py
```

**Start Flutter:**
```bash
cd D:\Agentathon\studymitra
flutter run -d chrome
```

**Check Backend Health:**
Open browser: http://localhost:8080

**API Documentation:**
Open browser: http://localhost:8080/docs

---

## Optional: Firebase Setup (For Google Sign-In)

If you want working authentication:

1. Go to https://console.firebase.google.com
2. Create project: `studymitra-prod`
3. Add Web app
4. Copy Firebase config
5. Add to Flutter app
6. Enable Google Sign-In in Authentication

(Full guide in `implementation_plan.md`)

---

## Success Checklist

- [ ] Backend running on http://localhost:8080
- [ ] Flutter app loaded in Chrome/Android
- [ ] Can see login screen
- [ ] Can navigate between tabs
- [ ] AI Tutor responds to questions
- [ ] Quiz generator works

---

**🎉 You're all set! Enjoy using StudyMitra!**

Need help? Check:
- Backend logs (Terminal 1)
- Flutter logs (Terminal 2)
- API docs: http://localhost:8080/docs
