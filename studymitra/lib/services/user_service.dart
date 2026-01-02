import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// User Service - Handles user document management in Firestore
/// 
/// Features:
/// - Auto-create user document on first sign-in
/// - Update last active timestamp
/// - Fetch user profile
class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Collection reference for users
  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');
  
  /// Creates a user document if it doesn't exist (called on first sign-in)
  /// Returns true if new user was created, false if already exists
  Future<bool> createUserIfNotExists(User user) async {
    try {
      final docRef = _usersCollection.doc(user.uid);
      final docSnapshot = await docRef.get();
      
      if (!docSnapshot.exists) {
        // Create new user document
        await docRef.set({
          'userId': user.uid,
          'name': user.displayName ?? 'Student',
          'email': user.email ?? '',
          'photoUrl': user.photoURL,
          'createdAt': FieldValue.serverTimestamp(),
          'lastActive': FieldValue.serverTimestamp(),
          'authProvider': _getAuthProvider(user),
          'onboardingComplete': false,
          'examType': null,
          'subjects': [],
          'personality': null,
        });
        
        if (kDebugMode) {
          print('✅ Created new user document for: ${user.email}');
        }
        return true;
      } else {
        // Update last active for existing user
        await docRef.update({
          'lastActive': FieldValue.serverTimestamp(),
        });
        
        if (kDebugMode) {
          print('📝 Updated last active for: ${user.email}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating/updating user: $e');
      }
      rethrow;
    }
  }
  
  /// Get auth provider from user
  String _getAuthProvider(User user) {
    if (user.providerData.isNotEmpty) {
      return user.providerData.first.providerId;
    }
    return 'unknown';
  }
  
  /// Update user's last active timestamp
  Future<void> updateLastActive(String userId) async {
    try {
      await _usersCollection.doc(userId).update({
        'lastActive': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating last active: $e');
      }
    }
  }
  
  /// Check if user has completed onboarding
  Future<bool> hasCompletedOnboarding(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();
      if (!doc.exists) return false;
      return doc.data()?['onboardingComplete'] == true;
    } catch (e) {
      return false;
    }
  }
  
  /// Get user profile data
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();
      return doc.data();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting user profile: $e');
      }
      return null;
    }
  }
  
  /// Update user profile with onboarding data
  Future<void> completeOnboarding({
    required String userId,
    required String examType,
    required List<String> subjects,
    String? personality,
  }) async {
    try {
      await _usersCollection.doc(userId).update({
        'onboardingComplete': true,
        'examType': examType,
        'subjects': subjects,
        'personality': personality,
      });
      
      if (kDebugMode) {
        print('✅ Onboarding completed for user: $userId');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error completing onboarding: $e');
      }
      rethrow;
    }
  }
}
