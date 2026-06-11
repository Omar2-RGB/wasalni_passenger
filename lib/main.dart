import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart'; // مكتبة فايربيس الأساسية
import 'package:firebase_messaging/firebase_messaging.dart'; // مكتبة الإشعارات
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

// 1. الدالة المسؤولة عن استقبال الإشعارات عندما يكون التطبيق مغلقاً أو في الخلفية
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("📩 إشعار في الخلفية (راكب): ${message.notification?.title}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 2. تهيئة Firebase قبل تشغيل التطبيق
  await Firebase.initializeApp();

  // 3. تفعيل مستقبل الإشعارات في الخلفية
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // 4. طلب صلاحية إرسال الإشعارات من الراكب
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  // 5. جلب وطباعة الـ Token السري الخاص بالراكب
  String? token = await messaging.getToken();
  debugPrint("🔑 Firebase Token (Passenger): $token");

  // تهيئة Supabase
  await Supabase.initialize(
    url: 'https://ioibmpzageijxvmsqpem.supabase.co',
    publishableKey: 'sb_publishable_3jNA9wjj8Ns3YB2y7AT48g_ZmmNfJQW',
  );

  // فحص إذا المستخدم مسجل دخول مسبقاً
  final prefs = await SharedPreferences.getInstance();
  final String? userId = prefs.getString('user_id');

  runApp(WasalniApp(initialRoute: userId == null ? 'login' : 'home'));
}

class WasalniApp extends StatelessWidget {
  final String initialRoute;
  
  const WasalniApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'وصلني',
      theme: ThemeData(
        fontFamily: 'Cairo', // يفضل لاحقاً إضافة خط عربي مثل كايرو
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E1E1E)),
        useMaterial3: true,
      ),
      home: initialRoute == 'login' ? const LoginScreen() : const HomeScreen(),
    );
  }
}