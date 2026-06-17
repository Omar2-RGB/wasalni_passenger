// lib/screens/about_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;

  // 🎨 الألوان الرئيسية (تدرج الأزرق السماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);
  final Color _secondaryColor = const Color(0xFF00B8D4);
  final Color _accentColor = const Color(0xFF18FFFF);
  final Color _deepBlack = const Color(0xff030509);

  final String appVersion = '2.1.0';
  final String appName = 'وصلني';
  final String description =
      'منصة ذكية تُعيد تعريف النقل الفاخر. نمنحك تجربة تنقل استثنائية تجمع بين الرفاهية، الأمان، والدقة.';
  // تم إزالة الموقع الرسمي
  final String email = 'info@wasalni.app';
  final String phone = '+963 955 339 401';
  final String developerName = 'المهندس عمر شعلان عبد العزيز';
  final String developerTitle = 'مطور ومصمم تطبيقات';

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      throw 'تعذر فتح الرابط: $url';
    }
  }

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📋 $message'),
        backgroundColor: _primaryColor.withOpacity(0.8),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _deepBlack,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.share_rounded, color: _primaryColor),
            onPressed: () => _launchUrl('https://wasalni.app'), // يمكن تغيير الرابط أو حذفه
          ),
        ],
      ),
      body: Stack(
        children: [
          // 🌟 بقع ضوئية متحركة (خلفية)
          ...List.generate(6, (index) {
            final size = 150.0 + index * 40;
            final top = (index * 0.15) * MediaQuery.of(context).size.height;
            final left = (index * 0.2) * MediaQuery.of(context).size.width;
            final color = index.isEven ? _primaryColor : _secondaryColor;
            return Positioned(
              top: top,
              left: left,
              child: AnimatedBuilder(
                animation: _glowController,
                builder: (context, _) {
                  final scale = 1.0 + 0.3 * _glowController.value;
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withOpacity(0.12),
                        boxShadow: [
                          BoxShadow(
                            color: color.withOpacity(0.3),
                            blurRadius: 60,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          }),

          // 🌫️ طبقة الضباب (Blur)
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
            child: Container(color: Colors.transparent),
          ),

          // 📄 المحتوى الرئيسي
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 🏷️ الشعار مع هالة متحركة
                  AnimatedBuilder(
                    animation: _glowController,
                    builder: (context, _) {
                      final glowIntensity = 0.6 + 0.4 * _glowController.value;
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _primaryColor.withOpacity(glowIntensity * 0.5),
                              blurRadius: 50,
                              spreadRadius: 15,
                            ),
                          ],
                        ),
                        child: Transform.rotate(
                          angle: 0.02 * _glowController.value,
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 110,
                            height: 110,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.local_taxi,
                              size: 80,
                              color: _primaryColor,
                            ),
                          ),
                        ),
                      );
                    },
                  ).animate().scaleXY(
                    duration: 600.ms,
                    curve: Curves.easeOutBack,
                    begin: 0.0,
                    end: 1.0,
                  ),

                  const SizedBox(height: 24),

                  // 📛 اسم التطبيق (بتدرج الأزرق)
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [_primaryColor, _secondaryColor, _accentColor],
                      stops: const [0.0, 0.5, 1.0],
                    ).createShader(bounds),
                    child: Text(
                      appName,
                      style: GoogleFonts.cairo(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 3,
                        shadows: [
                          Shadow(
                            color: _primaryColor.withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 0),
                          ),
                        ],
                      ),
                    ),
                  ).animate().fade(delay: 200.ms).slideY(begin: 0.3),

                  const SizedBox(height: 8),

                  // 🏷️ الإصدار (بلون أزرق سماوي)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_primaryColor.withOpacity(0.2), _secondaryColor.withOpacity(0.2)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: _primaryColor.withOpacity(0.5), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: _primaryColor.withOpacity(0.2),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: Text(
                      'الإصدار $appVersion • مستقر',
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        color: _primaryColor,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ).animate().fade(delay: 300.ms),

                  const SizedBox(height: 40),

                  // 📝 وصف التطبيق
                  _buildGlassCard(
                    child: Column(
                      children: [
                        Icon(
                          Icons.format_quote_rounded,
                          color: _primaryColor.withOpacity(0.6),
                          size: 32,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          style: GoogleFonts.cairo(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 17,
                            height: 1.9,
                            fontWeight: FontWeight.w400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ).animate().fade(delay: 400.ms).slideX(begin: -0.1),

                  const SizedBox(height: 30),

                  // 📞 بطاقة التواصل (بالأزرق السماوي)
                  _buildGlassCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [_primaryColor, _secondaryColor]),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.headset_mic_rounded,
                                color: Colors.black,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              'الدعم السريع',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Divider(color: Colors.white12, height: 1),
                        ),
                        // ❌ تم إزالة الموقع الرسمي
                        _buildPremiumContactTile(
                          Icons.email_rounded,
                          'البريد الإلكتروني',
                          email,
                          () => _launchUrl('mailto:$email'),
                          onCopy: () => _copyToClipboard(email, 'تم نسخ البريد الإلكتروني'),
                        ),
                        _buildPremiumContactTile(
                          Icons.phone_in_talk_rounded,
                          'رقم الهاتف',
                          phone,
                          () => _launchUrl('tel:$phone'),
                          onCopy: () => _copyToClipboard(phone, 'تم نسخ رقم الهاتف'),
                        ),
                      ],
                    ),
                  ).animate().fade(delay: 500.ms).slideX(begin: 0.1),

                  const SizedBox(height: 30),

                  // 🌐 أزرار التواصل الاجتماعي (تم إزالة فيسبوك)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildSocialButton(
                        Icons.camera_alt_rounded,
                        'https://www.instagram.com/wasalni_taxi/?utm_source=ig_web_button_share_sheet',
                        const Color(0xFFE4405F), // إنستغرام
                      ),
                      const SizedBox(width: 30),
                      _buildSocialButton(
                        Icons.chat_bubble_rounded,
                        'https://wa.me/963955339401',
                        const Color(0xFF25D366), // واتساب
                      ),
                      // ❌ تم إزالة فيسبوك
                    ],
                  ).animate().scaleXY(
                    delay: 600.ms,
                    curve: Curves.easeOutBack,
                    begin: 0.0,
                    end: 1.0,
                  ),

                  const SizedBox(height: 35),

                  // 👨‍💻 كرت المطور (بتدرج أزرق)
                  _buildGlassCard(
                    padding: const EdgeInsets.all(2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [_primaryColor, _secondaryColor]),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: _primaryColor.withOpacity(0.6),
                                  blurRadius: 25,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.diamond_rounded,
                              color: Colors.black,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  developerName,
                                  style: GoogleFonts.cairo(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  developerTitle,
                                  style: GoogleFonts.cairo(
                                    color: _primaryColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.verified_rounded,
                            color: _primaryColor,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ).animate().fade(delay: 700.ms).slideY(begin: 0.2),

                  const SizedBox(height: 30),

                  // 📌 حقوق النشر
                  Column(
                    children: [
                      Text(
                        '© 2026 WASALNI. جميع الحقوق محفوظة.',
                        style: GoogleFonts.cairo(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 12,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'شُيدت بكل ❤️ في سوريا',
                        style: GoogleFonts.cairo(
                          color: Colors.white.withOpacity(0.2),
                          fontSize: 11,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ).animate().fade(delay: 800.ms),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🔲 بطاقة الزجاج (Glassmorphism)
  Widget _buildGlassCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding ?? const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.07),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: _primaryColor.withOpacity(0.1),
                blurRadius: 40,
                spreadRadius: 5,
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  // 📇 عنصر التواصل
  Widget _buildPremiumContactTile(
    IconData icon,
    String label,
    String value,
    VoidCallback onTap, {
    VoidCallback? onCopy,
    bool copyable = true,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_primaryColor.withOpacity(0.2), _secondaryColor.withOpacity(0.2)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: _primaryColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.cairo(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (copyable && onCopy != null)
              IconButton(
                icon: Icon(Icons.copy_rounded, color: _primaryColor.withOpacity(0.6), size: 20),
                onPressed: onCopy,
                tooltip: 'نسخ',
              ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white.withOpacity(0.15),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // 🟣 زر وسائل التواصل (مع تأثير ارتداد)
  Widget _buildSocialButton(IconData icon, String url, Color brandColor) {
    return GestureDetector(
      onTapDown: (_) => HapticFeedback.lightImpact(),
      onTap: () => _launchUrl(url),
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          shape: BoxShape.circle,
          border: Border.all(
            color: brandColor.withOpacity(0.7),
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: brandColor.withOpacity(0.4),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Icon(icon, color: brandColor, size: 32),
      ),
    ).animate().scaleXY(
      duration: 400.ms,
      curve: Curves.elasticOut,
      begin: 0.5,
      end: 1.0,
    );
  }
}