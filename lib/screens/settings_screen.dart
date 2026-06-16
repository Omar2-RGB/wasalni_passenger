// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // ✅ اللون الأساسي الجديد (أزرق سماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);

  Future<void> _logout(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (context.mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff050914),
      appBar: AppBar(
        title: const Text('الإعدادات', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xff090D1A),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        physics: const BouncingScrollPhysics(),
        children: [
          const SizedBox(height: 20),
          // ✅ اللغة
          ListTile(
            leading: Icon(Icons.language, color: _primaryColor),
            title: const Text('اللغة', style: TextStyle(color: Colors.white)),
            trailing: const Text('العربية', style: TextStyle(color: Colors.white54)),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('سيتم إضافة خيارات اللغة قريباً')),
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          const Divider(color: Colors.white24),
          
          // ✅ الإشعارات
          ListTile(
            leading: Icon(Icons.notifications, color: _primaryColor),
            title: const Text('الإشعارات', style: TextStyle(color: Colors.white)),
            trailing: Switch(
              value: true,
              onChanged: (_) {},
              activeColor: Colors.black,
              activeTrackColor: _primaryColor,
              inactiveThumbColor: Colors.white54,
              inactiveTrackColor: Colors.white10,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          const Divider(color: Colors.white24),
          
          // ✅ تسجيل الخروج
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
            onTap: () => _logout(context),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          
          const SizedBox(height: 40),
          
          // ✅ إصدار التطبيق
          Center(
            child: Text(
              'الإصدار 1.0.0',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}