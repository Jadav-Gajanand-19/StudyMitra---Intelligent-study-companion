import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Chat Service - Handles conversation storage in Firestore
/// 
/// Features:
/// - Create and manage conversations
/// - Save and retrieve messages
/// - Load chat history
class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Get conversations collection for a user
  CollectionReference<Map<String, dynamic>> _conversationsCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('conversations');
  
  /// Get messages collection for a conversation
  CollectionReference<Map<String, dynamic>> _messagesCollection(String userId, String conversationId) =>
      _conversationsCollection(userId).doc(conversationId).collection('messages');
  
  /// Create a new conversation
  /// Returns the conversation ID
  Future<String> createConversation({
    required String userId,
    String? title,
  }) async {
    try {
      final docRef = await _conversationsCollection(userId).add({
        'title': title ?? 'AI Tutor Chat',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'messageCount': 0,
      });
      
      if (kDebugMode) {
        print('✅ Created conversation: ${docRef.id}');
      }
      
      return docRef.id;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating conversation: $e');
      }
      rethrow;
    }
  }
  
  /// Get or create the default AI Tutor conversation
  Future<String> getOrCreateTutorConversation(String userId) async {
    try {
      // Check for existing tutor conversation
      final querySnapshot = await _conversationsCollection(userId)
          .where('title', isEqualTo: 'AI Tutor Chat')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs.first.id;
      }
      
      // Create new conversation
      return await createConversation(userId: userId, title: 'AI Tutor Chat');
    } catch (e) {
      // If index doesn't exist, just create a new one
      if (kDebugMode) {
        print('⚠️ Query failed, creating new conversation: $e');
      }
      return await createConversation(userId: userId, title: 'AI Tutor Chat');
    }
  }
  
  /// Save a message to a conversation
  Future<String> saveMessage({
    required String userId,
    required String conversationId,
    required String text,
    required bool isUser,
    bool hasFileContext = false,
    String? sourceFile,
  }) async {
    try {
      // Add message to subcollection
      final messageRef = await _messagesCollection(userId, conversationId).add({
        'text': text,
        'isUser': isUser,
        'timestamp': FieldValue.serverTimestamp(),
        'hasFileContext': hasFileContext,
        'sourceFile': sourceFile,
      });
      
      // Update conversation metadata
      await _conversationsCollection(userId).doc(conversationId).update({
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': text.length > 100 ? '${text.substring(0, 100)}...' : text,
        'messageCount': FieldValue.increment(1),
      });
      
      if (kDebugMode) {
        print('💬 Saved message: ${messageRef.id}');
      }
      
      return messageRef.id;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving message: $e');
      }
      rethrow;
    }
  }
  
  /// Load chat history for a conversation
  /// Returns messages ordered by timestamp (oldest first)
  Future<List<ChatMessageData>> loadChatHistory({
    required String userId,
    required String conversationId,
    int limit = 50,
  }) async {
    try {
      final querySnapshot = await _messagesCollection(userId, conversationId)
          .orderBy('timestamp', descending: false)
          .limit(limit)
          .get();
      
      final messages = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return ChatMessageData(
          id: doc.id,
          text: data['text'] ?? '',
          isUser: data['isUser'] ?? false,
          timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
          hasFileContext: data['hasFileContext'] ?? false,
          sourceFile: data['sourceFile'],
        );
      }).toList();
      
      if (kDebugMode) {
        print('📜 Loaded ${messages.length} messages from history');
      }
      
      return messages;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error loading chat history: $e');
      }
      return [];
    }
  }
  
  /// Get all conversations for a user
  Future<List<ConversationData>> getConversations(String userId) async {
    try {
      final querySnapshot = await _conversationsCollection(userId)
          .orderBy('updatedAt', descending: true)
          .get();
      
      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return ConversationData(
          id: doc.id,
          title: data['title'] ?? 'Untitled',
          lastMessage: data['lastMessage'] ?? '',
          messageCount: data['messageCount'] ?? 0,
          updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting conversations: $e');
      }
      return [];
    }
  }
  
  /// Delete a conversation and all its messages
  Future<void> deleteConversation({
    required String userId,
    required String conversationId,
  }) async {
    try {
      // Delete all messages first
      final messages = await _messagesCollection(userId, conversationId).get();
      for (var doc in messages.docs) {
        await doc.reference.delete();
      }
      
      // Delete conversation
      await _conversationsCollection(userId).doc(conversationId).delete();
      
      if (kDebugMode) {
        print('🗑️ Deleted conversation: $conversationId');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error deleting conversation: $e');
      }
      rethrow;
    }
  }
}

/// Data class for chat messages
class ChatMessageData {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool hasFileContext;
  final String? sourceFile;
  
  ChatMessageData({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.hasFileContext = false,
    this.sourceFile,
  });
}

/// Data class for conversations
class ConversationData {
  final String id;
  final String title;
  final String lastMessage;
  final int messageCount;
  final DateTime updatedAt;
  
  ConversationData({
    required this.id,
    required this.title,
    required this.lastMessage,
    required this.messageCount,
    required this.updatedAt,
  });
}
