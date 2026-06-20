import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_screen.dart';
import 'wasalni_home_screen.dart';
import 'driver_home_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
Future<Widget> _getCorrectHomeScreen(User user) async {
    final supabase = Supabase.instance.client;
    try {
      // جلب البيانات كـ List عادية مع حد أقصى 1 لتجنب الخطأ 406
      final List<dynamic> result = await supabase
          .from('drivers')
          .select('id')
          .eq('id', user.id)
          .limit(1);

      if (result.isNotEmpty) {
        return const DriverHomeScreen(); // توجيه الكابتن
      } else {
        return const WasalniHomeScreen(); // توجيه الراكب
      }
    } catch (e) {
      debugPrint("❌ خطأ في تحديد هوية المستخدم: $e");
      return const WasalniHomeScreen(); 
    }
  }
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // 1. شاشة تحميل فخمة أثناء فحص التوكن في الذاكرة
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xff050914),
            body: Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))),
          );
        }

        final session = snapshot.data?.session;

        // 2. إذا كان هناك جلسة نشطة (مسجل دخول مسبقاً)
        if (session != null) {
          return FutureBuilder<Widget>(
            future: _getCorrectHomeScreen(session.user),
            builder: (context, futureSnapshot) {
              if (futureSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: Color(0xff050914),
                  body: Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))),
                );
              }
              // يفتح الشاشة المناسبة لهويته بالضبط
              return futureSnapshot.data ?? const WasalniHomeScreen();
            },
          );
        } else {
          // 3. إذا لم يكن مسجلاً، نأخذه لشاشة تسجيل الدخول
          return const AuthScreen();
        }
      },
    );
  }
}