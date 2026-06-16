// lib/screens/auth_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'wasalni_home_screen.dart';
import 'driver_home_screen.dart';
import 'driver_profile_setup_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isLogin = true;
  bool _isDriver = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  // لون الهوية
  final Color _neonColor = const Color(0xFF00E5FF);

  String _phoneToEmail(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'\D'), '');
    return '$cleaned@wasalni.com';
  }

  Future<void> _submit() async {
    final phone = _phoneController.text.trim();
    final password = _passwordController.text.trim();
    
    if (phone.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'يرجى إدخال رقم الهاتف وكلمة المرور');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorMessage = 'كلمة المرور يجب أن تكون 6 أحرف/أرقام على الأقل');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final supabase = Supabase.instance.client;
      final email = _phoneToEmail(phone);

      if (_isLogin) {
        final response = await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
        if (response.user != null) {
          await _redirectUser(response.user!, phone);
        } else {
          throw Exception('بيانات الدخول غير صحيحة');
        }
      } else {
        final response = await supabase.auth.signUp(
          email: email,
          password: password,
        );
        if (response.user != null) {
          final user = response.user!;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_id', user.id);

          if (_isDriver) {
            await supabase.from('drivers').insert({
              'id': user.id,
              'full_name': '',
              'phone_number': phone,
              'car_model': '',
              'car_plate': '',
              'car_color': '',
            });
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const DriverProfileSetupScreen()),
              );
            }
          } else {
            await supabase.from('profiles').upsert({
              'id': user.id,
              'phone_number': phone,
            });
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const WasalniHomeScreen()),
              );
            }
          }
        } else {
          throw Exception('فشل إنشاء الحساب');
        }
      }
    } on AuthException catch (e) {
      String message = e.message;
      if (message.contains('User already registered')) {
        message = 'هذا الرقم مسجل مسبقاً، يرجى تسجيل الدخول';
        setState(() => _isLogin = true);
      } else if (message.contains('Invalid login credentials')) {
        message = 'رقم الهاتف أو كلمة المرور غير صحيحة';
      }
      setState(() => _errorMessage = message);
    } catch (e) {
      setState(() => _errorMessage = "حدث خطأ غير متوقع، حاول مجدداً");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _redirectUser(User user, String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', user.id);
    final supabase = Supabase.instance.client;

    final driverData = await supabase
        .from('drivers')
        .select('id')
        .eq('id', user.id)
        .maybeSingle();

    if (driverData != null) {
      await supabase.from('drivers').update({'phone_number': phone}).eq('id', user.id);
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DriverHomeScreen()));
      }
    } else {
      await supabase.from('profiles').upsert({'id': user.id, 'phone_number': phone});
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WasalniHomeScreen()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff0A0F1F), Color(0xff050914)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    children: [
                      // 🔥 اللوغو مكبر وبدون خلفية صفراء مع توهج خفيف
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _neonColor.withAlpha(25), // توهج خفيف جداً
                              blurRadius: 50,
                              spreadRadius: 10,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 130, // تكبير اللوغو
                          fit: BoxFit.contain, // للحفاظ على الأبعاد بدون قص
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.directions_car,
                            size: 80,
                            color: _neonColor,
                          ),
                        ),
                      ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                      
                      const SizedBox(height: 24),
                      
                      Text(
                        'وصلني',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: _neonColor,
                          letterSpacing: 1.5,
                          shadows: [
                            Shadow(color: _neonColor.withAlpha(77), blurRadius: 20),
                          ],
                        ),
                      ).animate().fade().slideY(begin: 0.5, duration: 500.ms),
                    ],
                  ),
                  
                  const SizedBox(height: 30),
                  
                  Text(
                    _isLogin ? 'أهلاً بك في وصلني' : 'إنشاء حساب جديد',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2),
                  ).animate().fade().slideY(begin: 0.5, delay: 100.ms, duration: 500.ms),
                  
                  const SizedBox(height: 10),
                  
                  Text(
                    _isLogin ? 'سجل دخولك للاستمتاع بالخدمة' : 'أنشئ حسابك الآن وابدأ الرحلة',
                    style: const TextStyle(fontSize: 16, color: Colors.white54),
                  ).animate().fade().slideY(begin: 0.5, delay: 200.ms, duration: 500.ms),
                  
                  const SizedBox(height: 40),
                  
                  if (!_isLogin) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildChoiceChip('راكب', !_isDriver),
                        const SizedBox(width: 16),
                        _buildChoiceChip('سائق', _isDriver),
                      ],
                    ).animate().fade().scale(delay: 300.ms),
                    const SizedBox(height: 30),
                  ],

                  // بطاقة الحقول الزجاجية
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(13),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white.withAlpha(26)),
                        ),
                        child: Column(
                          children: [
                            TextField(
                              controller: _phoneController,
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: 'رقم الهاتف',
                                labelStyle: const TextStyle(color: Colors.white54),
                                prefixIcon: Icon(Icons.phone, color: _neonColor),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withAlpha(26))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _neonColor, width: 2)),
                                filled: true,
                                fillColor: Colors.black.withAlpha(77),
                              ),
                            ),
                            const SizedBox(height: 20),
                            
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                              decoration: InputDecoration(
                                labelText: 'كلمة المرور',
                                labelStyle: const TextStyle(color: Colors.white54),
                                prefixIcon: Icon(Icons.lock, color: _neonColor),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                    color: Colors.white54,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withAlpha(26))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _neonColor, width: 2)),
                                filled: true,
                                fillColor: Colors.black.withAlpha(77),
                              ),
                            ),
                            const SizedBox(height: 24),
                            
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _neonColor,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  elevation: 5,
                                  shadowColor: _neonColor.withAlpha(102),
                                ),
                                child: _isLoading
                                  ? const CircularProgressIndicator(color: Colors.black)
                                  : Text(
                                      _isLogin ? 'دخول' : 'تأكيد وتسجيل',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fade().slideY(begin: 0.2, delay: 400.ms, duration: 600.ms),
                  
                  const SizedBox(height: 20),
                  
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.red.withAlpha(26),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.withAlpha(77)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ).animate().shake(duration: 400.ms),

                  TextButton(
                    onPressed: () => setState(() {
                      _isLogin = !_isLogin;
                      _errorMessage = null;
                      _passwordController.clear();
                    }),
                    child: Text(
                      _isLogin ? 'ليس لديك حساب؟ سجل الآن' : 'لديك حساب مسبقاً؟ سجل دخول',
                      style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ).animate().fade(delay: 500.ms),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceChip(String label, bool selected) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(color: selected ? Colors.black : Colors.white70, fontWeight: FontWeight.bold, fontSize: 15),
      ),
      selected: selected,
      onSelected: (_) => setState(() {
        _isDriver = label == 'سائق';
      }),
      selectedColor: _neonColor,
      backgroundColor: Colors.white.withAlpha(13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      elevation: selected ? 5 : 0,
      shadowColor: _neonColor.withAlpha(77),
      side: BorderSide(color: selected ? _neonColor : Colors.transparent),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}