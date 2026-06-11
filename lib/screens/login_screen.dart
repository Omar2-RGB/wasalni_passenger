import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animate_do/animate_do.dart'; // مكتبة الحركات النارية
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  bool _isLoading = false;

  // ألوان الثيم الناري والفخم
  final Color bgColor = const Color(0xFF0A0A0A); // أسود شبه مطلق فخم
  final Color accentColor = const Color(0xFFFF5722); // برتقالي ناري
  final Color secondaryAccent = const Color(0xFFFF9800); // برتقالي ذهبي
  final Color textColor = Colors.white;
  final Color inputFillColor = const Color(0xFF1E1E1E); // رمادي غامق جداً للحقول
Future<void> _registerUser() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      _showSnackBar('الرجاء إدخال الاسم ورقم الموبايل ✋');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;
      String userId;

      // 1. فحص إذا الرقم مسجل مسبقاً في قاعدة البيانات
      final existingUser = await supabase
          .from('users')
          .select()
          .eq('phone_number', phone)
          .maybeSingle();

      if (existingUser != null) {
        // المستخدم موجود مسبقاً -> تسجيل دخول
        userId = existingUser['id'];
        
        // (اختياري) تحديث الاسم إذا الراكب كتب اسم جديد
        if (existingUser['full_name'] != name) {
          await supabase.from('users').update({'full_name': name}).eq('id', userId);
        }
      } else {
        // المستخدم جديد -> إنشاء حساب جديد
        final newUser = await supabase
            .from('users')
            .insert({
              'full_name': name,
              'phone_number': phone,
              'role': 'passenger',
            })
            .select()
            .single();
        userId = newUser['id'];
      }

      // 2. حفظ الـ ID بذاكرة الموبايل
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_id', userId);

      // 3. الانتقال لشاشة الخريطة
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } catch (e) {
      _showSnackBar('حدث خطأ فني أثناء الاتصال بالخادم! 🥺');
      print('Error: $e'); // عشان لو صار خطأ ثاني نقدر نعرف سببه من التيرمينال
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Cairo',color: Colors.white)),
        backgroundColor: accentColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ويلجت مخصصة لتصميم حقول الإدخال الفخمة
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: inputFillColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(color: textColor, fontSize: 16),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: textColor.withOpacity(0.6), fontFamily: 'Cairo'),
          prefixIcon: Icon(icon, color: secondaryAccent),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: Stack( // لاستخدام الـ Stack لإضافة تأثيرات خلفية
        children: [
          // تأثير إضاءة خلفي ناعم
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [accentColor.withOpacity(0.15), Colors.transparent],
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: SingleChildScrollView( // لتجنب مشاكل ظهور الكيبورد
              padding: const EdgeInsets.all(30.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 60),
                  
                  // شعار أو أيقونة متحركة أسطورية
                  FadeInDown(
                    duration: const Duration(milliseconds: 800),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: inputFillColor,
                          border: Border.all(color: accentColor.withOpacity(0.5), width: 2),
                        ),
                        child: Icon(Icons.local_taxi_rounded, size: 60, color: accentColor),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 40),
                  
                  // عنوان ناري جذاب
                  FadeInLeft(
                    duration: const Duration(milliseconds: 800),
                    delay: const Duration(milliseconds: 200),
                    child: Text(
                      'انطلق مع وصلني',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32, 
                        fontWeight: FontWeight.w900, 
                        color: textColor, 
                        fontFamily: 'Cairo', // تأكد من إضافة الخط لاحقاً
                        letterSpacing: 1
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FadeInLeft(
                    duration: const Duration(milliseconds: 800),
                    delay: const Duration(milliseconds: 400),
                    child: Text(
                      'رحلتك الأسطورية تبدأ من هنا',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: textColor.withOpacity(0.7), fontFamily: 'Cairo'),
                    ),
                  ),
                  
                  const SizedBox(height: 60),
                  
                  // حقول الإدخال مع حركات دخول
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
                    ),
                  ),
                  
                  const SizedBox(height: 50),

                  // زر الدخول الناري الأسطوري
                  FadeInUp(
                    duration: const Duration(milliseconds: 800),
                    delay: const Duration(milliseconds: 1000),
                    child: Container(
                      height: 58,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient( // تدرج ناري
                          colors: [secondaryAccent, accentColor],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withOpacity(0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _registerUser,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent, // شفاف لإظهار التدرج
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text(
                                'ابدأ الرحلة الآن 🔥',
                                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Cairo'),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}