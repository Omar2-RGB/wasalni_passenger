import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animate_do/animate_do.dart'; 
import 'wasalni_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  bool _isLoading = false;

  // ألوان الثيم الناري والفخم (Nexor Style)
  final Color bgColor = const Color(0xFF070709); 
  final Color accentColor = const Color(0xFFFF5722); 
  final Color secondaryAccent = const Color(0xFFFF9800); 
  final Color textColor = Colors.white;
  final Color inputFillColor = const Color(0xFF13131A); 

  Future<void> _registerUser() async {
    // إغلاق الكيبورد عند بدء التسجيل
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      _showSnackBar('الرجاء إدخال الاسم ورقم الموبايل ✋');
      return;
    }

    if (phone.length < 9) {
      _showSnackBar('تأكد من إدخال رقم موبايل صحيح 📱');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;
      String userId;
      // دمج مفتاح الدولة مع الرقم للتخزين
      final fullPhoneNumber = '+963${phone.startsWith('0') ? phone.substring(1) : phone}';

      final existingUser = await supabase
          .from('profiles')
          .select()
          .eq('phone_number', fullPhoneNumber)
          .maybeSingle();

      if (existingUser != null) {
        userId = existingUser['id'];
        if (existingUser['full_name'] != name) {
          await supabase.from('profiles').update({'full_name': name}).eq('id', userId);
        }
      } else {
        final newUser = await supabase
            .from('profiles')
            .insert({
              'full_name': name,
              'phone_number': fullPhoneNumber,
              'user_type': 'passenger',
            })
            .select()
            .single();
        userId = newUser['id'];
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_id', userId);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const WasalniHomeScreen()),
        );
      }
    } catch (e) {
      _showSnackBar('حدث خطأ فني أثناء الاتصال بالخادم! 🥺');
      debugPrint('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          ],
        ),
        backgroundColor: accentColor.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        margin: const EdgeInsets.all(20),
        elevation: 10,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool isPhone = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: inputFillColor.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 15, offset: const Offset(0, 5)),
        ],
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(color: textColor, fontSize: 16, letterSpacing: isPhone ? 2 : 0),
        textDirection: isPhone ? TextDirection.ltr : TextDirection.rtl,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 14),
          prefixIcon: Icon(icon, color: secondaryAccent),
          // إضافة مفتاح الدولة إذا كان الحقل لرقم الهاتف
          prefixText: isPhone ? '+963 | ' : null,
          prefixStyle: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(), // إغلاق الكيبورد عند اللمس بالخارج
      child: Scaffold(
        backgroundColor: bgColor,
        body: Stack(
          children: [
            // 1. الإضاءة النارية العلوية
            Positioned(
              top: -150, right: -100,
              child: Container(
                width: 400, height: 400,
                decoration: BoxDecoration(shape: BoxShape.circle, color: accentColor.withValues(alpha: 0.15)),
              ),
            ),
            // 2. الإضاءة الذهبية السفلية
            Positioned(
              bottom: -100, left: -100,
              child: Container(
                width: 300, height: 300,
                decoration: BoxDecoration(shape: BoxShape.circle, color: secondaryAccent.withValues(alpha: 0.1)),
              ),
            ),
            // 3. فلتر الزجاج الضبابي (Glassmorphism) الذي يعطي الفخامة
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
              child: Container(color: Colors.transparent),
            ),
            
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 30.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // الأيقونة العلوية
                      FadeInDown(
                        duration: const Duration(milliseconds: 800),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: inputFillColor,
                              border: Border.all(color: accentColor.withValues(alpha: 0.3), width: 2),
                              boxShadow: [
                                BoxShadow(color: accentColor.withValues(alpha: 0.2), blurRadius: 30, spreadRadius: 5)
                              ]
                            ),
                            child: Icon(Icons.local_taxi_rounded, size: 65, color: secondaryAccent),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 40),
                      
                      // النصوص الترحيبية
                      FadeInLeft(
                        duration: const Duration(milliseconds: 800),
                        delay: const Duration(milliseconds: 200),
                        child: Text(
                          'انطلق مع وصلني',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: textColor, letterSpacing: 0.5),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FadeInLeft(
                        duration: const Duration(milliseconds: 800),
                        delay: const Duration(milliseconds: 400),
                        child: Text(
                          'مشوارك أسهل، أسرع، وأوفر في كل مكان',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, color: textColor.withValues(alpha: 0.6)),
                        ),
                      ),
                      
                      const SizedBox(height: 50),
                      
                      // حقول الإدخال
                      FadeInUp(
                        duration: const Duration(milliseconds: 800),
                        delay: const Duration(milliseconds: 600),
                        child: _buildTextField(
                          controller: _nameController,
                          label: 'الاسم الكامل',
                          icon: Icons.person_outline_rounded,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FadeInUp(
                        duration: const Duration(milliseconds: 800),
                        delay: const Duration(milliseconds: 800),
                        child: _buildTextField(
                          controller: _phoneController,
                          label: 'رقم الموبايل',
                          icon: Icons.phone_android_rounded,
                          keyboardType: TextInputType.phone,
                          isPhone: true,
                        ),
                      ),
                      
                      const SizedBox(height: 50),

                      // زر الانطلاق
                      FadeInUp(
                        duration: const Duration(milliseconds: 800),
                        delay: const Duration(milliseconds: 1000),
                        child: Container(
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              colors: [accentColor, secondaryAccent],
                              begin: Alignment.centerRight,
                              end: Alignment.centerLeft,
                            ),
                            boxShadow: [
                              BoxShadow(color: accentColor.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10)),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _registerUser,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                            child: _isLoading
                                ? const SizedBox(width: 25, height: 25, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('ابدأ الرحلة الآن', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                                      SizedBox(width: 10),
                                      Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 22),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}