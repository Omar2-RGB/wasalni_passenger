// lib/main.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/splash_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // هذا السطر لازم يكون موجود
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تغليف عملية التحميل بـ try-catch لمنع انهيار التطبيق
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("⚠️ لم يتم العثور على ملف .env (هذا طبيعي في بعض إصدارات الـ APK).");
  }

  await Supabase.initialize(
    url: 'https://ioibmpzageijxvmsqpem.supabase.co',
    anonKey: 'sb_publishable_3jNA9wjj8Ns3YB2y7AT48g_ZmmNfJQW',
  );
  
  runApp(const WasalniApp());
}
class WasalniApp extends StatelessWidget {
  const WasalniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'وصلني',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xff050914),
        primaryColor: const Color(0xFF00E5FF),
        // ✅ تم إزالة fontFamily من هنا، ويمكن إضافته في textTheme إن أردت
        // fontFamily: 'Cairo', // <-- هذا السطر يسبب خطأ، يجب وضعه داخل textTheme
        textTheme: const TextTheme(
          headlineLarge: TextStyle(fontFamily: 'Cairo'),
          headlineMedium: TextStyle(fontFamily: 'Cairo'),
          bodyLarge: TextStyle(fontFamily: 'Cairo'),
          bodyMedium: TextStyle(fontFamily: 'Cairo'),
          labelLarge: TextStyle(fontFamily: 'Cairo'),
        ),
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}