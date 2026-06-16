// lib/screens/driver_wallet_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DriverWalletScreen extends StatefulWidget {
  const DriverWalletScreen({super.key});

  @override
  State<DriverWalletScreen> createState() => _DriverWalletScreenState();
}

class _DriverWalletScreenState extends State<DriverWalletScreen> {
  // ✅ اللون الأساسي الجديد (أزرق سماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);
  
  double _totalEarnings = 0.0;
  int _completedRidesCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDriverEarnings();
  }

  Future<void> _fetchDriverEarnings() async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    if (driverId == null) return;

    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('rides')
          .select('price')
          .eq('driver_id', driverId)
          .eq('status', 'completed');

      double total = 0;
      for (var ride in response) {
        total += (ride['price'] ?? 0).toDouble();
      }

      if (mounted) {
        setState(() {
          _totalEarnings = total;
          _completedRidesCount = response.length;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff050914),
      appBar: AppBar(
        title: const Text('أرباح الكابتن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xff0A0F1F), Color(0xff050914)]),
            ),
          ),
          if (_isLoading)
            Center(child: CircularProgressIndicator(color: _primaryColor))
          else
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // ✅ كرت الأرباح الكلية مع التدرج الجديد
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_primaryColor, const Color(0xFF00BFFF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: _primaryColor.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.account_balance_wallet, size: 40, color: Colors.black54),
                          const SizedBox(height: 12),
                          const Text('إجمالي الأرباح', style: TextStyle(color: Colors.black54, fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('${_totalEarnings.toStringAsFixed(0)} ل.س', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.black)),
                        ],
                      ),
                    ).animate().fade().slideY(begin: -0.2),
                    
                    const SizedBox(height: 24),
                    
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard('رحلات منجزة', '$_completedRidesCount', Icons.check_circle, Colors.greenAccent),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildStatCard('التقييم', 'ممتاز', Icons.star, Colors.amber),
                        ),
                      ],
                    ).animate().fade(delay: 200.ms),
                    
                    const SizedBox(height: 40),
                    
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('سيتم تفعيل ميزة سحب الأرباح قريباً!')),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff1E293B),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          side: BorderSide(color: _primaryColor.withValues(alpha: 0.3)),
                        ),
                        icon: Icon(Icons.money_off, color: _primaryColor),
                        label: Text(
                          'طلب سحب الأرباح',
                          style: TextStyle(color: _primaryColor, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ).animate().fade(delay: 400.ms),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color iconColor) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xff131C2E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Column(
            children: [
              Icon(icon, color: iconColor, size: 30),
              const SizedBox(height: 12),
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(title, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}