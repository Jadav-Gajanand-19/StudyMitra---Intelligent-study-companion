# Firestore Security Rules Setup

## The Error
You're seeing: `Error: [cloud_firestore/permission-denied] Missing or insufficient permissions.`

This happens because Firestore requires security rules to allow read/write access.

---

## Quick Fix (Option 1): Deploy Rules via Firebase CLI

### Step 1: Install Firebase CLI (if not already installed)
```bash
npm install -g firebase-tools
```

### Step 2: Login to Firebase
```bash
firebase login
```

### Step 3: Initialize Firestore in your project
```bash
cd D:\Agentathon\studymitra
firebase init firestore
```

Select:
- Use existing project → `studymitra-prod`
- Firestore rules file → `firestore.rules` (already created)

### Step 4: Deploy the rules
```bash
firebase deploy --only firestore:rules
```

---

## Alternative Fix (Option 2): Manual Setup in Firebase Console

### Step 1: Go to Firebase Console
1. Open https://console.firebase.google.com
2. Select your `studymitra-prod` project

### Step 2: Navigate to Firestore
1. Click **Firestore Database** in the left sidebar
2. Click on the **Rules** tab

### Step 3: Replace the rules
Copy and paste these rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // User profiles - users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
      allow read, write: if userId == 'demo_user'; // Allow demo user access
    }
    
    // Study plans - users can read/write their own plans
    match /study_plans/{planId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
      allow create: if request.auth != null;
    }
    
    // Quiz history - users can read/write their own quiz data
    match /quiz_history/{quizId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
      allow create: if request.auth != null;
    }
    
    // Tutor conversations - users can read/write their own conversations
    match /tutor_conversations/{conversationId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
      allow create: if request.auth != null;
    }
    
    // Progress tracking - users can read/write their own progress
    match /progress/{progressId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
      allow create: if request.auth != null;
    }
  }
}
```

### Step 4: Click "Publish"

---

## Temporary Fix for Testing (Option 3): Open Mode

⚠️ **WARNING: This allows anyone to read/write your database. Use ONLY for testing!**

In Firebase Console → Firestore → Rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

**Remember to change this back to secure rules before deploying to production!**

---

## Verify It's Working

1. After deploying rules, refresh your app
2. Click "Continue" on the exam selection screen
3. You should navigate to the dashboard without errors
4. Check Firestore Console → Data tab to see your user document created

---

## What These Rules Do

- **Users Collection**: Users can only read/write their own user profiles
- **Demo User**: Special access for `demo_user` ID to work without authentication
- **Study Plans, Quizzes, etc.**: Users can only access their own data
- **Security**: Prevents unauthorized access to other users' data

---

## Next Steps After Fixing

Once the rules are deployed:
1. ✅ Exam selection will work
2. ✅ User profile will be saved to Firestore
3. ✅ Dashboard will load correctly
4. ✅ All features requiring Firestore will function

---

**Recommended:** Use Option 1 (Firebase CLI) or Option 2 (Manual Console) for production.
