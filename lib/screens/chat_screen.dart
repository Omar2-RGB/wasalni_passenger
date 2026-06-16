// lib/screens/chat_screen.dart
// نسخة محسّنة مع إصلاح مشكلة RLS (403 Forbidden) وألوان جديدة
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatScreen extends StatefulWidget {
  final String rideId;
  final String otherUserId;
  final String otherUserName;
  const ChatScreen({
    super.key,
    required this.rideId,
    required this.otherUserId,
    required this.otherUserName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  String? _currentUserId;
  RealtimeChannel? _chatChannel;
  Timer? _pollingTimer;

  // ✅ اللون الأساسي (أزرق سماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _setupRealtimeListener();
    _fetchMessages();
    _startPolling();
  }

  Future<void> _loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user != null && user.id != userId) {
      await prefs.setString('user_id', user.id);
      setState(() => _currentUserId = user.id);
    } else {
      setState(() => _currentUserId = userId);
    }
    debugPrint("✅ Current user ID: $_currentUserId");
    debugPrint("✅ Auth user ID: ${supabase.auth.currentUser?.id}");
  }

  void _setupRealtimeListener() {
    final supabase = Supabase.instance.client;
    _chatChannel = supabase.channel('chat_${widget.rideId}');
    _chatChannel!
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'chat_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'ride_id',
            value: widget.rideId,
          ),
          callback: (payload) {
            final newMessage = payload.newRecord;
            if (mounted) {
              setState(() {
                _messages.add(Map<String, dynamic>.from(newMessage));
              });
              _scrollToBottom();
            }
          },
        )
        .subscribe();
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _fetchMessages();
    });
  }

  Future<void> _fetchMessages() async {
    final supabase = Supabase.instance.client;
    try {
      final response = await supabase
          .from('chat_messages')
          .select('*')
          .eq('ride_id', widget.rideId)
          .order('created_at', ascending: true);
      if (mounted) {
        setState(() {
          _messages = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint("خطأ في جلب الرسائل: $e");
      if (mounted) setState(() => _isLoading = false);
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

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _currentUserId == null) {
      debugPrint("⚠️ لا يمكن الإرسال: _currentUserId is null أو النص فارغ");
      return;
    }

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول مجدداً'), backgroundColor: Colors.red),
      );
      return;
    }

    final senderId = user.id;
    debugPrint("📤 إرسال رسالة من: $senderId إلى: ${widget.otherUserId}");

    try {
      await supabase.from('chat_messages').insert({
        'ride_id': widget.rideId,
        'sender_id': senderId,
        'receiver_id': widget.otherUserId,
        'message': text,
        'is_read': false,
      });
      _messageController.clear();
    } catch (e) {
      debugPrint("❌ فشل إرسال الرسالة: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل إرسال الرسالة: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff050914),
      appBar: AppBar(
        title: Text('الدردشة مع ${widget.otherUserName}', style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xff090D1A),
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: _primaryColor))
                : _messages.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_outline, color: Colors.white24, size: 50),
                            SizedBox(height: 12),
                            Text('لا توجد رسائل بعد', style: TextStyle(color: Colors.white54)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(12),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMe = msg['sender_id'] == _currentUserId;
                          return _buildMessageBubble(msg, isMe);
                        },
                      ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? _primaryColor : const Color(0xff1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isMe ? Colors.transparent : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg['message'] ?? '',
              style: TextStyle(color: isMe ? Colors.black87 : Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              msg['created_at'] != null
                  ? DateTime.parse(msg['created_at']).toString().substring(11, 16)
                  : '',
              style: TextStyle(
                color: isMe ? Colors.black54 : Colors.white54,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xff131C2E),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'اكتب رسالة...',
                hintStyle: TextStyle(color: Colors.white54),
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          IconButton(
            icon: Icon(Icons.send, color: _primaryColor),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _chatChannel?.unsubscribe();
    _pollingTimer?.cancel();
    super.dispose();
  }
}