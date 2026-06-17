// lib/screens/drawer.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:wasalni_passenger/screens/settings_screen.dart';
import 'family_wallet_screen.dart';
import 'auth_screen.dart';
import 'wallet_screen.dart';
import 'admin_recharge_requests_screen.dart';
import 'admin_ads_manager_screen.dart'; // ✅ استيراد صفحة إدارة الإعلانات
import 'about_screen.dart';
import 'rides_history_screen.dart';
import 'assistant_bot_screen.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  final Color _primaryColor = const Color(0xFF00E5FF);
  String _userName = 'جاري التحميل...';
  String _userPhone = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    
    if (userId != null) {
      try {
        final data = await Supabase.instance.client
            .from('profiles')
            .select('full_name, phone_number')
            .eq('id', userId)
            .maybeSingle();

        if (data != null && mounted) {
          setState(() {
            _userName = data['full_name'] != null && data['full_name'].toString().isNotEmpty 
                ? data['full_name'] 
                : 'مستخدم وصلني';
            _userPhone = data['phone_number'] ?? '';
          });
        }
      } catch (e) {
        debugPrint("خطأ في جلب بيانات المستخدم: $e");
      }
    }
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthScreen()),
        (route) => false,
      );
    }
  }

  void _showAdminPasswordDialog(BuildContext context) {
    final TextEditingController passwordController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xff090D1A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.3)),
        ),
        title: const Row(
          children: [
            Icon(Icons.admin_panel_settings, color: Colors.redAccent),
            SizedBox(width: 10),
            Text('صلاحية المدير', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('يرجى إدخال رمز المرور السري للوصول إلى لوحة التحكم', style: TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 20, letterSpacing: 5),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xff1E293B),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              if (passwordController.text == "nexor2026") {
                Navigator.pop(ctx);
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminRechargeRequestsScreen()));
              } else {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('كلمة المرور خاطئة ❌'), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text('دخول', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xff050914),
      child: Column(
        children: [
          // الترويسة
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 60, bottom: 20, left: 20, right: 20),
            decoration: BoxDecoration(
              color: const Color(0xff0A0F1F),
              border: Border(bottom: BorderSide(color: _primaryColor.withValues(alpha: 0.2), width: 1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _primaryColor, width: 2),
                    boxShadow: [
                      BoxShadow(color: _primaryColor.withValues(alpha: 0.2), blurRadius: 15, spreadRadius: 2),
                    ],
                  ),
                  child: const CircleAvatar(
                    radius: 35,
                    backgroundColor: Color(0xff1E293B),
                    child: Icon(Icons.person, size: 35, color: Colors.white),
                  ),
                ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                const SizedBox(height: 16),
                Text(
                  _userName,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ).animate().fade().slideX(begin: 0.2),
                const SizedBox(height: 4),
                Text(
                  _userPhone,
                  style: const TextStyle(color: Colors.white54, fontSize: 14),
                ).animate().fade().slideX(begin: 0.2, delay: 100.ms),
              ],
            ),
          ),
          
          // العناصر
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildDrawerItem(
                  icon: Icons.home,
                  title: 'الرئيسية',
                  onTap: () => Navigator.pop(context),
                  delay: 0,
                ),
                _buildDrawerItem(
                  icon: Icons.account_balance_wallet,
                  title: 'محفظتي',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen()));
                  },
                  delay: 50,
                ),
                _buildDrawerItem(
                  icon: Icons.family_restroom,
                  title: 'المحفظة العائلية',
                  iconColor: Colors.tealAccent,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyWalletScreen()));
                  },
                  delay: 75,
                ),
                _buildDrawerItem(
                  icon: Icons.history,
                  title: 'الرحلات السابقة',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const RidesHistoryScreen()));
                  },
                  delay: 100,
                ),
                _buildDrawerItem(
                  icon: Icons.settings,
                  title: 'الإعدادات',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));

                  },
                  delay: 150,
                ),
                _buildDrawerItem(
                  icon: Icons.info_outline,
                  title: 'حول التطبيق',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
                  },
                  delay: 175,
                ),
                _buildDrawerItem(
                  icon: Icons.smart_toy,
                  title: 'البوت المساعد',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AssistantBotScreen()));
                  },
                  delay: 200,
                ),
                
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  child: Divider(color: Colors.white10),
                ),

                // زر لوحة طلبات الشحن
                _buildDrawerItem(
                  icon: Icons.admin_panel_settings,
                  title: 'لوحة الإدارة (للمدير)',
                  iconColor: Colors.redAccent, 
                  onTap: () => _showAdminPasswordDialog(context),
                  delay: 225,
                ),
                
                // ✅ زر إدارة الإعلانات الجديد
                _buildDrawerItem(
                  icon: Icons.campaign,
                  title: 'إدارة الإعلانات',
                  iconColor: Colors.orangeAccent, 
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminAdsManagerScreen()));
                  },
                  delay: 250,
                ),
              ],
            ),
          ),
          
          // تسجيل الخروج
          Container(
            padding: const EdgeInsets.all(20),
            child: ElevatedButton.icon(
              onPressed: _logout,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.05),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                ),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('تسجيل الخروج', style: TextStyle(fontSize: 15)),
            ).animate().fade(delay: 300.ms),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required int delay,
    Color? iconColor,
  }) {
    final finalColor = iconColor ?? _primaryColor;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: finalColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: finalColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(color: iconColor != null ? finalColor : Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      onTap: onTap,
    ).animate().fade(delay: Duration(milliseconds: delay)).slideX(begin: 0.1);
  }
}