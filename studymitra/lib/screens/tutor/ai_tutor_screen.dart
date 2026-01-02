import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import 'package:file_picker/file_picker.dart';

/// Redesigned AI Tutor Screen
/// 
/// Features:
/// - Dark theme chat interface matching mockup
/// - "AI is thinking" animation when waiting for response
/// - Typewriter effect for AI responses
/// - Beautiful message bubbles with gradients
class AITutorScreen extends StatefulWidget {
  const AITutorScreen({super.key});

  @override
  State<AITutorScreen> createState() => _AITutorScreenState();
}

class _AITutorScreenState extends State<AITutorScreen> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  final ApiService _apiService = ApiService();
  String? _currentFileSessionId;
  
  late AnimationController _thinkingController;

  @override
  void initState() {
    super.initState();
    
    _thinkingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    
    // Initial greeting
    _messages.add(ChatMessage(
      sender: MessageSender.ai,
      text: "Hello! I'm your StudyMitra. I can help you summarize notes, solve problems, or quiz you.",
      isTyping: false,
      isFullyTyped: true,
    ));
  }

  @override
  void dispose() {
    _thinkingController.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    final userMessage = _controller.text;
    setState(() {
      _messages.add(ChatMessage(
        sender: MessageSender.user,
        text: userMessage,
        isTyping: false,
        isFullyTyped: true,
      ));
      _isLoading = true;
      _controller.clear();
    });
    _scrollToBottom();

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final userId = authService.userId ?? 'demo_user';
      
      final response = await _apiService.askTutor(
        question: userMessage,
        userId: userId, 
        fileSessionId: _currentFileSessionId,
      );
      
      debugPrint('Tutor response: $response');

      if (mounted) {
        setState(() => _isLoading = false);
        
        String aiResponse;
        if (response['success'] == true) {
          final data = response['data'];
          aiResponse = data?['explanation'] ?? 
                       data?['response'] ?? 
                       response['response'] ??
                       response['explanation'] ??
                       "I couldn't generate an explanation.";
        } else {
          aiResponse = "Error: ${response['error'] ?? 'Unknown error'}";
        }
        
        // Add message with typing animation
        final newMessage = ChatMessage(
          sender: MessageSender.ai,
          text: aiResponse,
          isTyping: true,
          isFullyTyped: false,
        );
        setState(() => _messages.add(newMessage));
        _scrollToBottom();
        
        // Start typewriter animation
        _startTypewriterAnimation(_messages.length - 1, aiResponse);
      }
    } catch (e) {
      debugPrint('Tutor error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _messages.add(ChatMessage(
            sender: MessageSender.ai,
            text: "Connection error: $e",
            isTyping: false,
            isFullyTyped: true,
          ));
        });
      }
    }
  }

  void _startTypewriterAnimation(int messageIndex, String fullText) async {
    const charDelay = Duration(milliseconds: 15); // Fast but visible
    
    for (int i = 0; i <= fullText.length; i++) {
      if (!mounted) return;
      
      await Future.delayed(charDelay);
      
      if (mounted && messageIndex < _messages.length) {
        setState(() {
          _messages[messageIndex] = ChatMessage(
            sender: MessageSender.ai,
            text: fullText.substring(0, i),
            isTyping: i < fullText.length,
            isFullyTyped: i >= fullText.length,
          );
        });
        
        // Auto-scroll during typing
        if (i % 20 == 0) _scrollToBottom();
      }
    }
    _scrollToBottom();
  }

  Future<void> _uploadFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'txt', 'md'],
      withData: true, 
    );

    if (result != null) {
      PlatformFile file = result.files.first;
      if (file.bytes == null) return;

      setState(() {
        _messages.add(ChatMessage(
          sender: MessageSender.user,
          text: 'Uploaded: ${file.name}',
          isTyping: false,
          isFullyTyped: true,
        ));
        _isLoading = true;
      });

      try {
        final response = await _apiService.uploadFileForAnalysis(
          fileBytes: file.bytes!, 
          fileName: file.name, 
          userId: 'current_user_id'
        );

        setState(() {
          _isLoading = false;
          if (response['success'] == true) {
            _currentFileSessionId = response['session_id'];
            _messages.add(ChatMessage(
              sender: MessageSender.ai,
              text: 'File analyzed successfully! You can now ask questions about it.',
              isTyping: false,
              isFullyTyped: true,
            ));
          } else {
            _messages.add(ChatMessage(
              sender: MessageSender.ai,
              text: 'File upload failed: ${response['error']}',
              isTyping: false,
              isFullyTyped: true,
            ));
          }
        });
      } catch (e) {
        setState(() {
          _isLoading = false;
          _messages.add(ChatMessage(
            sender: MessageSender.ai,
            text: 'Upload error: $e',
            isTyping: false,
            isFullyTyped: true,
          ));
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(),
              
              // Date badge
              _buildDateBadge(),
              
              // Initial greeting (if first message)
              if (_messages.length == 1) _buildWelcomeSection(),
              
              // Messages
              Expanded(child: _buildMessageList()),
              
              // Thinking indicator
              if (_isLoading) _buildThinkingIndicator(),
              
              // Input field
              _buildInputSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Back button
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          
          // Title - centered
          const Expanded(
            child: Column(
              children: [
                Text(
                  'StudyMitra AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.circle, color: Color(0xFF4ecdc4), size: 8),
                    SizedBox(width: 4),
                    Text(
                      'Online',
                      style: TextStyle(
                        color: Color(0xFF4ecdc4),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Spacer to balance layout (back button on left)
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildDateBadge() {
    final now = DateTime.now();
    final timeStr = '${now.hour}:${now.minute.toString().padLeft(2, '0')} ${now.hour >= 12 ? 'PM' : 'AM'}';
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Today, $timeStr',
        style: TextStyle(
          color: Colors.white.withOpacity(0.6),
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Logo
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF667eea).withOpacity(0.3),
                  const Color(0xFF764ba2).withOpacity(0.3),
                ],
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF667eea).withOpacity(0.5),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.school,
              size: 32,
              color: Color(0xFFffd93d),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _messages[0].text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    // Skip first message if showing welcome section
    final startIndex = _messages.length == 1 ? 1 : 0;
    
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _messages.length - startIndex,
      itemBuilder: (context, index) {
        final msg = _messages[index + startIndex];
        return _buildMessageBubble(msg);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.sender == MessageSender.user;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Sender label for AI
          if (!isUser)
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 4),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: const Color(0xFF667eea).withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.smart_toy,
                      size: 14,
                      color: Color(0xFF667eea),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'StudyMitra',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          
          // Message bubble
          Container(
            margin: EdgeInsets.only(
              left: isUser ? 60 : 0,
              right: isUser ? 0 : 60,
            ),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: isUser
                  ? const LinearGradient(
                      colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                    )
                  : null,
              color: isUser ? null : Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isUser ? 18 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 18),
              ),
              border: isUser
                  ? null
                  : Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: isUser ? Colors.white : Colors.white.withOpacity(0.9),
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
                // Typing cursor for AI
                if (!isUser && message.isTyping)
                  Container(
                    margin: const EdgeInsets.only(left: 2),
                    width: 2,
                    height: 16,
                    color: const Color(0xFF4ecdc4),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThinkingIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF667eea).withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.smart_toy,
              size: 18,
              color: Color(0xFF667eea),
            ),
          ),
          const SizedBox(width: 12),
          
          // Animated dots
          AnimatedBuilder(
            animation: _thinkingController,
            builder: (context, child) {
              return Row(
                children: List.generate(3, (index) {
                  final delay = index * 0.2;
                  final progress = (_thinkingController.value + delay) % 1.0;
                  final scale = 0.5 + 0.5 * (1 - (progress * 2 - 1).abs());
                  
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    child: Transform.scale(
                      scale: scale,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFF4ecdc4),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
          
          const SizedBox(width: 8),
          Text(
            'AI is thinking...',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
      ),
      child: Row(
        children: [
          // Add button
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: IconButton(
              icon: Icon(Icons.add, color: Colors.white.withOpacity(0.7)),
              onPressed: _uploadFile,
            ),
          ),
          
          const SizedBox(width: 12),
          
          // Text field - black themed
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Ask StudyMitra...',
                        hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.mic, color: Colors.white.withOpacity(0.5)),
                    onPressed: () {}, // Voice input placeholder
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(width: 12),
          
          // Send button
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              ),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_upward, color: Colors.white),
              onPressed: _isLoading ? null : _sendMessage,
            ),
          ),
        ],
      ),
    );
  }
}

// Message model
enum MessageSender { user, ai }

class ChatMessage {
  final MessageSender sender;
  final String text;
  final bool isTyping;
  final bool isFullyTyped;

  ChatMessage({
    required this.sender,
    required this.text,
    required this.isTyping,
    required this.isFullyTyped,
  });
}
