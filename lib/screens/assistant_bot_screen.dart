// lib/screens/assistant_bot_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
class AssistantBotScreen extends StatefulWidget {
  const AssistantBotScreen({super.key});

  @override
  State<AssistantBotScreen> createState() => _AssistantBotScreenState();
}

class _AssistantBotScreenState extends State<AssistantBotScreen> with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  
  // 🔥 الحل الأول: جعل المتغيرات Nullable لحماية التطبيق من الانهيار إذا تأخر الاتصال
  GenerativeModel? _model; 
  ChatSession? _chatSession;
  
  final Color _primaryColor = const Color(0xFF00E5FF);
  final Color _secondaryColor = const Color(0xFF00B8D4);
  final Color _deepBlack = const Color(0xff030509);

  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  // 🔥 الحل الثاني: المفتاح المباشر فوراً لضمان عدم حدوث خطأ DotEnv
  final String _apiKey = 'AQ.Ab8RN6LscmkxqXWW3JcOCjbUL7F-YSHv6Zh0Xp7V7qNc6JTNfQ';

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _initSafeBot();

    _messages.add({
      'text': 'مرحباً بك في تطبيق وصلني! 👋\nأنا مساعدك الذكي، كيف بقدر أخدمك اليوم؟',
      'isBot': true,
      'time': DateTime.now(),
    });
  }

  // دالة محمية بـ try-catch
  void _initSafeBot() {
    try {
      _model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: _apiKey,
        systemInstruction: Content.system(
            '''أنت مساعد ذكي واسمك "مساعد وصلني". أنت تعمل لدى تطبيق "وصلني" للنقل الذكي وتوصيل الطلبات في سوريا.
            تحدث بأسلوب ودود ومحترم، ويمكنك فهم العامية السورية والرد بلهجة بيضاء لطيفة ومختصرة.'''
        ),
      );
      _chatSession = _model!.startChat();
    } catch (e) {
      debugPrint("Bot Error: $e");
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add({'text': text, 'isBot': false, 'time': DateTime.now()});
      _isTyping = true;
    });
    _messageController.clear();
    _scrollToBottom();

    // ⏱️ تأخير وهمي ليعطي المستخدم شعور بأن البوت يفكر
    await Future.delayed(const Duration(milliseconds: 800));

    // 🔥 الذكاء الاصطناعي "المنطقي" (بدون API)
    String reply = "أهلاً بك! أنا مساعد وصلني الرقمي. "
                   "عذراً، هل يمكنك إعادة صياغة سؤالك؟ أنا هنا لأساعدك في (طلب سيارة، الدفع، أو استفسارات عامة).";

    String t = text.toLowerCase();

    if (t.contains('طلب') || t.contains('سيارة') || t.contains('تكسي')) {
      reply = "لطلب سيارة، اضغط على زر 'بحث مسار' في الشاشة الرئيسية، حدد مكان الانطلاق والوصول، واضغط 'اطلب الكابتن'. رح يظهر لك عرض السعر فوراً! 🚕";
    } else if (t.contains('دفع') || t.contains('محفظة') || t.contains('شام كاش')) {
      reply = "للدفع، تأكد من شحن محفظتك عبر 'شام كاش'. عند وصول عرض السعر من الكابتن، أدخل رقم العملية في الحقل المخصص واضغط 'تأكيد الحجز'. 💳";
    } else if (t.contains('توصيل') || t.contains('أغراض')) {
      reply = "طبعاً! في الشاشة الرئيسية، فعل وضع 'جيبلي غرض'، وحدد المتجر والوجهة، وسجل طلبك صوتياً أو كتابياً ورح يوصلك الكابتن بسرعة. 📦";
    } else if (t.contains('شلونك') || t.contains('مرحبا')) {
      reply = "أنا بخير يا طيب، جاهز ومستعد أساعدك بأي شي بيخص تطبيق وصلني! شو في ببالك؟ 😊";
    }

    setState(() {
      _isTyping = false;
      _messages.add({'text': reply, 'isBot': true, 'time': DateTime.now()});
    });
    _scrollToBottom();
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
      backgroundColor: _deepBlack,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [_primaryColor, _secondaryColor]),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.black, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              'البوت المساعد (AI)',
              style: GoogleFonts.cairo(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          // الخلفية المتحركة
          ...List.generate(4, (index) {
            final size = 120.0 + index * 50;
            final top = (index * 0.2) * MediaQuery.of(context).size.height;
            final left = (index * 0.3) * MediaQuery.of(context).size.width;
            final color = index.isEven ? _primaryColor : _secondaryColor;
            return Positioned(
              top: top, left: left,
              child: AnimatedBuilder(
                animation: _glowController,
                builder: (context, _) {
                  return Transform.scale(
                    scale: 1.0 + 0.2 * _glowController.value,
                    child: Container(
                      width: size, height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        // 🔥 الحل الثالث: استخدام withOpacity بدلاً من withValues
                        color: color.withOpacity(0.08),
                        boxShadow: [BoxShadow(color: color.withOpacity(0.2), blurRadius: 60, spreadRadius: 5)],
                      ),
                    ),
                  );
                },
              ),
            );
          }),

          // 🔥 تم إزالة الـ BackdropFilter لأنه يسبب الشاشة الرمادية

          // 🔥 تم تغليف المحتوى بـ SafeArea لحمايته من التداخل مع الشاشة
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isBot = msg['isBot'] as bool;
                      return Animate(
                        effects: [
                          FadeEffect(duration: 300.ms, curve: Curves.easeOut),
                          SlideEffect(begin: Offset(isBot ? -0.1 : 0.1, 0), duration: 300.ms, curve: Curves.easeOut),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            mainAxisAlignment: isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isBot)
                                Container(
                                  margin: const EdgeInsets.only(right: 10), padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(gradient: LinearGradient(colors: [_primaryColor, _secondaryColor]), shape: BoxShape.circle),
                                  child: const Icon(Icons.smart_toy_rounded, color: Colors.black, size: 18),
                                ),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: isBot ? Colors.white.withOpacity(0.08) : _primaryColor.withOpacity(0.2),
                                    borderRadius: BorderRadius.only(
                                      topLeft: Radius.circular(isBot ? 4 : 16),
                                      topRight: Radius.circular(isBot ? 16 : 4),
                                      bottomLeft: const Radius.circular(16),
                                      bottomRight: const Radius.circular(16),
                                    ),
                                    border: Border.all(color: isBot ? Colors.white.withOpacity(0.1) : _primaryColor.withOpacity(0.3), width: 1),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(msg['text'], style: GoogleFonts.cairo(color: Colors.white, fontSize: 15, height: 1.5)),
                                      const SizedBox(height: 6),
                                      Text(_formatTime(msg['time']), style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 10)),
                                    ],
                                  ),
                                ),
                              ),
                              if (!isBot)
                                Container(
                                  margin: const EdgeInsets.only(left: 10), padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                                  child: const Icon(Icons.person_rounded, color: Colors.white, size: 18),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                if (_isTyping)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.smart_toy, color: Colors.white54, size: 16),
                        const SizedBox(width: 8),
                        Text("البوت يفكر ويكتب...", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12))
                            .animate(onPlay: (c) => c.repeat()).shimmer(duration: 1000.ms),
                      ],
                    ),
                  ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildQuickChip('كيف أطلب سيارة؟', Icons.car_rental),
                        const SizedBox(width: 10),
                        _buildQuickChip('كيف أدفع من المحفظة؟', Icons.account_balance_wallet),
                        const SizedBox(width: 10),
                        _buildQuickChip('هل يوجد توصيل طلبات؟', Icons.delivery_dining),
                      ],
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'اكتب سؤالك بالعامية...',
                            hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                            filled: true, fillColor: Colors.white.withOpacity(0.05),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          ),
                          onSubmitted: _sendMessage,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(gradient: LinearGradient(colors: [_primaryColor, _secondaryColor]), shape: BoxShape.circle),
                        child: IconButton(
                          icon: const Icon(Icons.send_rounded, color: Colors.black),
                          onPressed: () => _sendMessage(_messageController.text),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChip(String label, IconData icon) {
    return GestureDetector(
      onTap: () => _sendMessage(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: _primaryColor.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _primaryColor, size: 18),
            const SizedBox(width: 8),
            Text(label, style: GoogleFonts.cairo(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}