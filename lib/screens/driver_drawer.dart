// lib/screens/driver_drawer.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_screen.dart';
import 'driver_wallet_screen.dart';
import 'driver_history_screen.dart';
import 'driver_profile_setup_screen.dart';

class DriverDrawer extends StatefulWidget {
  const DriverDrawer({super.key});

  @override
  State<DriverDrawer> createState() => _DriverDrawerState();
}

class _DriverDrawerState extends State<DriverDrawer> {
  // ✅ اللون الأساسي الجديد (أزرق سماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);
  String _driverName = 'جاري التحميل...';
  String _carInfo = '';
  double _rating = 5.0;

  @override
  void initState() {
    super.initState();
    _loadDriverData();
  }

  // ============== جلب بيانات السائق ==============
  Future<void> _loadDriverData() async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    
    if (driverId != null) {
      try {
        final data = await Supabase.instance.client
            .from('drivers')
            .select('full_name, car_model, car_plate, rating')
            .eq('id', driverId)
            .maybeSingle();

        if (data != null && mounted) {
          setState(() {
            _driverName = data['full_name'] != null && data['full_name'].toString().isNotEmpty 
                ? data['full_name'] 
                : 'كابتن وصلني';
            _carInfo = '${data['car_model']} - ${data['car_plate']}';
            _rating = (data['rating'] ?? 5.0).toDouble();
          });
        }
      } catch (e) {
        debugPrint("خطأ في جلب بيانات السائق: $e");
      }
    }
  }

  // ============== الدعم الفني (واتساب) ==============
  Future<void> _launchWhatsApp() async {
    final Uri whatsappUrl = Uri.parse("whatsapp://send?phone=+963995339401");
    final Uri webUrl = Uri.parse("https://wa.me/963995339401");
    
    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl);
      } else {
        await launchUrl(webUrl);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح الواتساب، تأكد من تثبيت التطبيق.')));
      }
    }
  }

  // ============== تسجيل الخروج ==============
  Future<void> _confirmLogout(BuildContext context) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xff0F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.3)),
        ),
        title: const Row(
          children: [
            Icon(Icons.logout, color: Colors.redAccent),
            SizedBox(width: 10),
            Text("تسجيل الخروج", style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
        content: const Text(
          "هل أنت متأكد أنك تريد إيقاف العمل وتسجيل الخروج؟",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("إلغاء", style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("نعم، خروج", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _logout();
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    if (driverId != null) {
      await Supabase.instance.client.from('drivers').update({'is_online': false}).eq('id', driverId);
    }

    await Supabase.instance.client.auth.signOut();
    await prefs.clear();
    
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xff050914),
      child: Column(
        children: [
          // الترويسة الخاصة بالكابتن (Header)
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        child: Icon(Icons.directions_car, size: 35, color: Colors.white),
                      ),
                    ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                    
                    // التقييم
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Text(_rating.toString(), style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 4),
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                        ],
                      ),
                    ).animate().fade().slideX(begin: 0.2, delay: 200.ms),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  _driverName,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ).animate().fade().slideX(begin: 0.2),
                const SizedBox(height: 4),
                Text(
                  _carInfo.isNotEmpty ? _carInfo : 'بيانات السيارة غير مكتملة',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ).animate().fade().slideX(begin: 0.2, delay: 100.ms),
              ],
            ),
          ),
          
          // عناصر القائمة الخاصة بالسائق
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildDrawerItem(
                  icon: Icons.dashboard_rounded,
                  title: 'بوابة العمل (الرئيسية)',
                  onTap: () => Navigator.pop(context),
                  delay: 0,
                ),
                _buildDrawerItem(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'الأرباح والرصيد',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const DriverWalletScreen()));
                  },
                  delay: 50,
                ),
                _buildDrawerItem(
                  icon: Icons.history_rounded,
                  title: 'سجل الرحلات',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const DriverHistoryScreen()));
                  },
                  delay: 100,
                ),
                _buildDrawerItem(
                  icon: Icons.car_repair,
                  title: 'بيانات السيارة',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const DriverProfileSetupScreen()));
                  },
                  delay: 150,
                ),
                _buildDrawerItem(
                  icon: Icons.support_agent,
                  title: 'الدعم الفني للكباتن',
                  onTap: () {
                    Navigator.pop(context);
                    _launchWhatsApp();
                  },
                  delay: 200,
                ),
              ],
            ),
          ),
          
          // زر تسجيل الخروج
          Container(
            padding: const EdgeInsets.all(20),
            child: ElevatedButton.icon(
              onPressed: () => _confirmLogout(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                foregroundColor: Colors.redAccent,
                minimumSize: const Size(double.infinity, 50),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.3)),
                ),
              ),
              icon: const Icon(Icons.power_settings_new),
              label: const Text('إيقاف العمل والخروج', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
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
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: _primaryColor, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.white24, size: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      onTap: onTap,
    ).animate().fade(delay: Duration(milliseconds: delay)).slideX(begin: 0.1);
  }
}