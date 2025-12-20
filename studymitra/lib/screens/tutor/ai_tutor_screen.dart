import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:file_picker/file_picker.dart';

/// AI Tutor Screen - Modern chat interface
/// 
/// Features:
/// - Beautiful chat UI with message bubbles
/// - Quick action chips (Explain Simply, Give Example)
/// - Thumbs up/down feedback
/// - Formula rendering
/// - File attachment support
class AITutorScreen extends StatefulWidget {
  const AITutorScreen({super.key});

  @override
  State<AITutorScreen> createState() => _AITutorScreenState();
}

class _AITutorScreenState extends State<AITutorScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocusNode = FocusNode();
  final List<ChatMessage> _messages = [];
  final ApiService _apiService = ApiService();
  bool _isTyping = false;
  
  // Voice input
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _speechEnabled = false;
  
  // File attachment state
  PlatformFile? _attachedFile;
  String? _fileSessionId;
  bool _isUploadingFile = false;
  bool _isAnalyzingFile = false;
  String? _fileAnalysisSummary;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    // Add welcome message
    Future.delayed(Duration.zero, () {
      final authService = Provider.of<AuthService>(context, listen: false);
      final userName = authService.userName?.split(' ')[0] ?? 'there';
      _messages.add(ChatMessage(
        text: 'Hello, $userName! 👋 ready to crush some Physics problems today? You can type or use the 🎤 button to ask questions by voice!',
        isUser: false,
        timestamp: DateTime.now(),
      ));
      setState(() {});
    });
  }

  Future<void> _initSpeech() async {
    _speechEnabled = await _speech.initialize(
      onStatus: (status) {
        if (status == 'notListening' && _isListening) {
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        setState(() => _isListening = false);
        debugPrint('Speech error: $error');
      },
    );
    setState(() {});
  }

  void _startListening() async {
    if (!_speechEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech recognition not available'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isListening = true);
    await _speech.listen(
      onResult: (result) {
        setState(() {
          _messageController.text = result.recognizedWords;
        });
        if (result.finalResult) {
          setState(() => _isListening = false);
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      localeId: 'en_US',
    );
  }

  void _stopListening() {
    _speech.stop();
    setState(() => _isListening = false);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _sendMessage([String? prefilledText]) async {
    final text = prefilledText ?? _messageController.text.trim();
    if (text.isEmpty) return;

    // Add user message
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
        hasFileContext: _fileSessionId != null,
      ));
      _messageController.clear();
      _isTyping = true;
    });

    _scrollToBottom();

    // Get AI response with file context if available
    final authService = Provider.of<AuthService>(context, listen: false);
    final response = await _apiService.askTutor(
      question: text,
      userId: authService.userId ?? 'demo_user',
      fileSessionId: _fileSessionId,
    );

    setState(() {
      _isTyping = false;
      if (response['success'] == true) {
        _messages.add(ChatMessage(
          text: response['answer'] ?? 'No response received',
          isUser: false,
          timestamp: DateTime.now(),
          hasFileContext: _fileSessionId != null,
          sourceFile: _attachedFile?.name,
        ));
      } else {
        _messages.add(ChatMessage(
          text: 'Sorry, I couldn\'t process that. Please try again!',
          isUser: false,
          timestamp: DateTime.now(),
        ));
      }
    });

    _scrollToBottom();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a1a2e),
              Color(0xFF16213e),
              Color(0xFF0f3460),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(),

              // Messages
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return const _AIThinkingIndicator();
                    }

                    final message = _messages[index];
                    final showTimestamp = index == 0 ||
                        _messages[index - 1]
                                .timestamp
                                .difference(message.timestamp)
                                .inMinutes
                                .abs() >
                            5;

                    return Column(
                      children: [
                        if (showTimestamp) _buildTimestamp(message.timestamp),
                        _ChatBubble(
                          message: message,
                          onQuickAction: _sendMessage,
                        ),
                      ],
                    );
                  },
                ),
              ),

              // Input area
              SafeArea(
                top: false,
                child: _buildInputArea(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1a1a2e).withOpacity(0.8),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF4ecdc4).withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF4ecdc4),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.psychology,
              color: Color(0xFF4ecdc4),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mitra AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Online • AI Tutoring Agent',
                  style: TextStyle(
                    color: Color(0xFF4ecdc4),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.more_vert, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildTimestamp(DateTime timestamp) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        DateFormat('EEEE, h:mm a').format(timestamp),
        style: TextStyle(
          color: Colors.white.withOpacity(0.4),
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1a1a2e),
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // File attachment preview
            if (_attachedFile != null)
              _buildFilePreview(),
              
            // File analyzing indicator
            if (_isAnalyzingFile)
              _buildAnalyzingIndicator(),
            
            // Listening indicator
            if (_isListening)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF667eea).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFff6b6b),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xFFff6b6b),
                            blurRadius: 6,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Listening... Speak now',
                      style: TextStyle(
                        color: Color(0xFF667eea),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Attachment Button
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _isUploadingFile ? null : _pickFile,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: _isUploadingFile
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF667eea),
                              ),
                            )
                          : Icon(
                              _attachedFile != null 
                                  ? Icons.attach_file 
                                  : Icons.add_circle_outline,
                              color: _attachedFile != null
                                  ? const Color(0xFF667eea)
                                  : Colors.white.withOpacity(0.6),
                              size: 26,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Main Input Field with FIXED TEXT VISIBILITY
                Expanded(
                  child: Focus(
                    onFocusChange: (hasFocus) => setState(() {}),
                    child: Container(
                      decoration: BoxDecoration(
                        // FIXED: Darker background for better text contrast
                        color: const Color(0xFF1e2338),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: _inputFocusNode.hasFocus
                              ? const Color(0xFF667eea)
                              : _isListening 
                                  ? const Color(0xFF667eea) 
                                  : const Color(0xFF3a4262),
                          width: _inputFocusNode.hasFocus || _isListening ? 2 : 1,
                        ),
                        // Focus glow effect
                        boxShadow: _inputFocusNode.hasFocus ? [
                          BoxShadow(
                            color: const Color(0xFF667eea).withOpacity(0.2),
                            blurRadius: 12,
                            spreadRadius: 0,
                          ),
                        ] : null,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              focusNode: _inputFocusNode,
                              // FIXED: Explicit white text styling
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                height: 1.4,
                              ),
                              // FIXED: Explicit cursor color
                              cursorColor: const Color(0xFF667eea),
                              cursorWidth: 2.0,
                              decoration: InputDecoration(
                                hintText: _attachedFile != null 
                                    ? 'Ask about ${_attachedFile!.name}...'
                                    : 'Ask anything...',
                                // FIXED: Brighter hint text for visibility
                                hintStyle: const TextStyle(
                                  color: Color(0xFF8b92a8),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 14,
                                ),
                                isDense: false,
                              ),
                              maxLines: 4,
                              minLines: 1,
                              textCapitalization: TextCapitalization.sentences,
                              onSubmitted: (_) => _sendMessage(),
                            ),
                          ),
                          // Mic Button (Inside)
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _isListening ? _stopListening : _startListening,
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.all(10.0),
                                child: Icon(
                                  _isListening ? Icons.mic : Icons.mic_none_rounded,
                                  color: _isListening 
                                      ? const Color(0xFF667eea) 
                                      : const Color(0xFF8b92a8),
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Send Button
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF667eea).withOpacity(0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _sendMessage,
                      customBorder: const CircleBorder(),
                      child: const Center(
                        child: Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // File preview chip widget
  Widget _buildFilePreview() {
    final extension = _attachedFile!.extension?.toLowerCase() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF252a41),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          // File type icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _getFileColor(extension).withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _getFileIcon(extension),
              color: _getFileColor(extension),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          // File info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _attachedFile!.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _formatFileSize(_attachedFile!.size),
                  style: const TextStyle(
                    color: Color(0xFF8b92a8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // Status indicator
          if (_fileSessionId != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF4ecdc4).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF4ecdc4), size: 14),
                  SizedBox(width: 4),
                  Text(
                    'Ready',
                    style: TextStyle(color: Color(0xFF4ecdc4), fontSize: 11),
                  ),
                ],
              ),
            ),
          const SizedBox(width: 8),
          // Remove button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _removeFile,
              borderRadius: BorderRadius.circular(20),
              child: const Padding(
                padding: EdgeInsets.all(8.0),
                child: Icon(Icons.close, color: Color(0xFF8b92a8), size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Analyzing file indicator
  Widget _buildAnalyzingIndicator() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF667eea).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF667eea),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Analyzing document...',
                  style: TextStyle(
                    color: Color(0xFF667eea),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Extracting text and identifying key concepts',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // File picker handler
  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'txt', 'csv', 'png', 'jpg', 'jpeg'],
        withData: true, // Required for web
      );
      
      if (result != null) {
        final file = result.files.single;
        
        // Validate file size (10MB limit)
        if (file.size > 10 * 1024 * 1024) {
          _showError('File too large. Maximum size is 10MB.');
          return;
        }
        
        setState(() {
          _attachedFile = file;
          _isUploadingFile = true;
          _fileSessionId = null;
        });
        
        await _uploadFile();
      }
    } catch (e) {
      _showError('Could not pick file: $e');
    }
  }

  // Upload file to backend
  Future<void> _uploadFile() async {
    if (_attachedFile == null) return;
    
    setState(() => _isAnalyzingFile = true);
    
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final response = await _apiService.uploadFileForAnalysis(
        fileBytes: _attachedFile!.bytes!,
        fileName: _attachedFile!.name,
        userId: authService.userId ?? 'demo_user',
      );
      
      setState(() {
        _isUploadingFile = false;
        _isAnalyzingFile = false;
      });
      
      if (response['success'] == true) {
        setState(() {
          _fileSessionId = response['session_id'];
          _fileAnalysisSummary = response['summary'];
        });
        
        // Add system message about file
        _messages.add(ChatMessage(
          text: '📄 **File uploaded:** ${_attachedFile!.name}\n\n${response['summary'] ?? 'I\'ve analyzed this document. You can now ask me questions about its content!'}',
          isUser: false,
          timestamp: DateTime.now(),
          isSystemMessage: true,
        ));
        setState(() {});
        _scrollToBottom();
      } else {
        _showError(response['error'] ?? 'Could not analyze file');
        _removeFile();
      }
    } catch (e) {
      setState(() {
        _isUploadingFile = false;
        _isAnalyzingFile = false;
      });
      _showError('Upload failed: $e');
      _removeFile();
    }
  }

  // Remove attached file
  void _removeFile() {
    setState(() {
      _attachedFile = null;
      _fileSessionId = null;
      _fileAnalysisSummary = null;
      _isUploadingFile = false;
      _isAnalyzingFile = false;
    });
  }

  // Show error snackbar
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFff6b6b),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // Helper: Get file icon based on extension
  IconData _getFileIcon(String extension) {
    switch (extension) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'docx':
      case 'doc':
        return Icons.description;
      case 'txt':
        return Icons.text_snippet;
      case 'csv':
        return Icons.table_chart;
      case 'png':
      case 'jpg':
      case 'jpeg':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  // Helper: Get file color based on extension
  Color _getFileColor(String extension) {
    switch (extension) {
      case 'pdf':
        return const Color(0xFFff6b6b);
      case 'docx':
      case 'doc':
        return const Color(0xFF4dabf7);
      case 'txt':
        return const Color(0xFF8b92a8);
      case 'csv':
        return const Color(0xFF4ecdc4);
      case 'png':
      case 'jpg':
      case 'jpeg':
        return const Color(0xFFffd43b);
      default:
        return const Color(0xFF667eea);
    }
  }

  // Helper: Format file size
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  int? feedback; // 1 for thumbs up, -1 for thumbs down
  final bool hasFileContext;
  final String? sourceFile;
  final bool isSystemMessage;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.feedback,
    this.hasFileContext = false,
    this.sourceFile,
    this.isSystemMessage = false,
  });
}

class _ChatBubble extends StatefulWidget {
  final ChatMessage message;
  final Function(String) onQuickAction;

  const _ChatBubble({
    required this.message,
    required this.onQuickAction,
  });

  @override
  State<_ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<_ChatBubble> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: widget.message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          // AI avatar (left side)
          if (!widget.message.isUser) ...[
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF4ecdc4).withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.psychology,
                color: Color(0xFF4ecdc4),
                size: 18,
              ),
            ),
          ],

          // Message bubble
          Flexible(
            child: Column(
              crossAxisAlignment: widget.message.isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: widget.message.isUser
                        ? const Color(0xFF4ecdc4)
                        : Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.message.text,
                        style: TextStyle(
                          color: widget.message.isUser
                              ? const Color(0xFF1a1a2e)
                              : Colors.white,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),

                      // Highlighted formula example (if message contains formula)
                      if (!widget.message.isUser &&
                          widget.message.text.toLowerCase().contains('f = ma'))
                        ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(8),
                            border: Border(
                              left: BorderSide(
                                color: const Color(0xFF4ecdc4),
                                width: 3,
                              ),
                            ),
                          ),
                          child: const Text(
                            'F = m × a',
                            style: TextStyle(
                              color: Color(0xFF4ecdc4),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                            children: [
                              const TextSpan(text: 'Think of it simply: '),
                              TextSpan(
                                text: 'Pushing a heavier object requires more force',
                                style: TextStyle(
                                  backgroundColor: Colors.orange.shade800,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const TextSpan(
                                  text: ' to move it at the same speed.'),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Feedback and actions (for AI messages)
                if (!widget.message.isUser) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      // Thumbs up/down
                      _buildFeedbackButton(Icons.thumb_up, 1),
                      const SizedBox(width: 8),
                      _buildFeedbackButton(Icons.thumb_down, -1),
                      const SizedBox(width: 16),

                      // Read button
                      TextButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.volume_up, size: 16),
                        label: const Text('Read'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF667eea),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ],
                  ),

                  // Quick action chips
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildQuickActionChip(
                        '☀️ Explain Simply',
                        () => widget.onQuickAction('Explain this more simply'),
                      ),
                      _buildQuickActionChip(
                        'Give Example',
                        () => widget.onQuickAction('Give me an example'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // User avatar (right side)
          if (widget.message.isUser) ...[
            const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildFeedbackButton(IconData icon, int value) {
    final isSelected = widget.message.feedback == value;
    return InkWell(
      onTap: () {
        setState(() {
          widget.message.feedback = isSelected ? null : value;
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF667eea).withOpacity(0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isSelected ? const Color(0xFF667eea) : Colors.white54,
        ),
      ),
    );
  }

  Widget _buildQuickActionChip(String label, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Premium AI Thinking Indicator
/// 
/// Uses AnimationController.repeat() for infinite looping animation.
/// Features:
/// - Wave-style staggered three-dot animation
/// - Optional "Mitra AI is thinking..." text
/// - Pulsing glow on AI avatar
/// - Smooth, calm animation that feels like a thoughtful mentor
class _AIThinkingIndicator extends StatefulWidget {
  const _AIThinkingIndicator();

  @override
  State<_AIThinkingIndicator> createState() => _AIThinkingIndicatorState();
}

class _AIThinkingIndicatorState extends State<_AIThinkingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Pulsing glow intensity for avatar
        final glowOpacity = 0.2 + (0.15 * (0.5 + 0.5 * 
            (1 - ((_controller.value - 0.5).abs() * 2))));
        
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // AI Avatar with pulsing glow
              Container(
                width: 32,
                height: 32,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF4ecdc4).withOpacity(glowOpacity),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4ecdc4).withOpacity(glowOpacity * 0.6),
                      blurRadius: 8 + (4 * _controller.value),
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.psychology,
                  color: Color(0xFF4ecdc4),
                  size: 18,
                ),
              ),
              
              // Thinking bubble
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated dots
                    _buildDot(0),
                    const SizedBox(width: 6),
                    _buildDot(1),
                    const SizedBox(width: 6),
                    _buildDot(2),
                    const SizedBox(width: 12),
                    // Thinking text
                    Text(
                      'Mitra AI is thinking…',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDot(int index) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Staggered wave animation for each dot
        // Each dot is offset by 0.2 in the animation cycle
        final phase = (_controller.value + (index * 0.25)) % 1.0;
        
        // Calculate opacity: smooth wave from 0.3 to 1.0
        double opacity;
        if (phase < 0.5) {
          opacity = 0.3 + (0.7 * (phase * 2)); // 0.3 → 1.0
        } else {
          opacity = 1.0 - (0.7 * ((phase - 0.5) * 2)); // 1.0 → 0.3
        }
        
        // Calculate scale: subtle bounce effect
        final scale = 0.8 + (0.4 * (1 - (phase - 0.5).abs() * 2));
        
        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity.clamp(0.3, 1.0),
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFF4ecdc4),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4ecdc4).withOpacity(opacity * 0.4),
                    blurRadius: 4,
                    spreadRadius: 0,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
