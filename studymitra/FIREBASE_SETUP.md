# 🔐 Firebase Google Sign-In Setup Guide

## Current Issue
Google Sign-In fails with "canceled or failed" error.

## Solution: Enable Google Authentication in Firebase

### Step 1: Enable Google Sign-In Method

1. Go to Firebase Console: https://console.firebase.google.com/project/studymitra-prod/authentication/providers

2. Click on **"Get Started"** (if first time) or **"Sign-in method"** tab

3. Find **Google** in the list of providers

4. Click on **Google** → Click **Enable**

5. Configure:
   - **Project support email**: Select your email
   - **Project public-facing name**: "StudyMitra"
   
6. Click **Save**

---

### Step 2: Add Authorized Domains for Web

1. In Firebase Console, go to: **Authentication** → **Settings** tab

2. Scroll to **Authorized domains**

3. By default, `localhost` should already be there. If not, click **Add domain** and add:
   - `localhost`

4. For production (later), you'll add your deployed domain

---

### Step 3: Verify Configuration

After enabling Google Sign-In:

1. In your terminal where Flutter is running, press **'r'** to hot reload

2. Try clicking **"Sign in with Google"** again

3. You should see a Google account picker popup

---

## Alternative: Test Without Authentication (For Now)

If you want to test the app without setting up authentication:

I can create a "Skip Login" button that goes directly to the dashboard for testing purposes.

Would you like me to:
- **Option A**: Wait while you enable Google Sign-In (takes 2 minutes)
- **Option B**: Add a temporary "Skip Login" button for testing

Let me know!

---

## Troubleshooting

**Still not working after enabling?**

Check browser console for errors:
1. In Chrome, press **F12**
2. Go to **Console** tab
3. Look for red error messages
4. Share them with me if you see any

**Common issues:**
- Firebase config not updated in `firebase_options.dart`
- Google Sign-In not enabled in Firebase Console
- Pop-up blocker preventing Google sign-in window
