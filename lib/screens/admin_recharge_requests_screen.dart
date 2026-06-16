// lib/screens/admin_recharge_requests_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminRechargeRequestsScreen extends StatefulWidget {
  const AdminRechargeRequestsScreen({super.key});

  @override
  State<AdminRechargeRequestsScreen> createState() => _AdminRechargeRequestsScreenState();
}

class _AdminRechargeRequestsScreenState extends State<AdminRechargeRequestsScreen> {
  // ✅ تحديد اللون الأساسي (أزرق سماوي جديد)
  final Color _primaryColor = const Color(0xFF00E5FF);
  List<Map<String, dynamic>> _pendingRequests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPendingRequests();
  }

  Future<void> _fetchPendingRequests() async {
    try {
      final supabase = Supabase.instance.client;
      List<dynamic> response = [];
      
      try {
        // المحاولة الأولى: جلب الطلبات مع رقم هاتف الراكب
        response = await supabase
            .from('recharge_requests')
            .select('*, profiles(phone_number)')
            .eq('status', 'pending')
            .order('created_at', ascending: false);
      } catch (e) {
        // المحاولة الثانية: إذا فشل الربط (Foreign Key غير موجود)، جلب الطلبات فقط
        debugPrint("فشل الربط مع profiles، جاري جلب الطلبات فقط...");
        response = await supabase
            .from('recharge_requests')
            .select('*')
            .eq('status', 'pending')
            .order('created_at', ascending: false);
      }

      if (mounted) {
        setState(() {
          _pendingRequests = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("خطأ نهائي في جلب طلبات الشحن: $e");
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في جلب الطلبات: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _approveRequest(Map<String, dynamic> request) async {
    final supabase = Supabase.instance.client;
    final requestId = request['id'];
    final userId = request['user_id'];
    final amount = (request['amount'] ?? 0).toDouble();

    try {
      // 1. جلب الرصيد الحالي للمستخدم
      final profileData = await supabase.from('profiles').select('balance').eq('id', userId).maybeSingle();
      final currentBalance = (profileData?['balance'] ?? 0).toDouble();

      // 2. تحديث الرصيد الجديد
      final newBalance = currentBalance + amount;
      await supabase.from('profiles').update({'balance': newBalance}).eq('id', userId);

      // 3. تحديث حالة الطلب إلى "approved"
      await supabase.from('recharge_requests').update({'status': 'approved'}).eq('id', requestId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت الموافقة وإضافة الرصيد للراكب بنجاح ✅'), backgroundColor: Colors.green),
        );
        _fetchPendingRequests(); // تحديث القائمة
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في الموافقة: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _rejectRequest(String requestId) async {
    try {
      await Supabase.instance.client.from('recharge_requests').update({'status': 'rejected'}).eq('id', requestId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم رفض طلب الشحن ❌'), backgroundColor: Colors.redAccent),
        );
        _fetchPendingRequests(); // تحديث القائمة
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في الرفض: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Widget _buildGlassContainer({required Widget child, double radius = 24, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xff1E293B).withValues(alpha: 0.5), // ✅ استخدام withValues
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff050914),
      appBar: AppBar(
        title: const Text('لوحة إدارة الشحن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              setState(() => _isLoading = true);
              _fetchPendingRequests();
            },
          )
        ],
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
          else if (_pendingRequests.isEmpty)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 80, color: _primaryColor.withValues(alpha: 0.2)),
                  const SizedBox(height: 16),
                  const Text('لا يوجد طلبات شحن معلقة!', style: TextStyle(color: Colors.white54, fontSize: 16)),
                ],
              ),
            ).animate().fade()
          else
            SafeArea(
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                itemCount: _pendingRequests.length,
                itemBuilder: (context, index) {
                  final req = _pendingRequests[index];
                  final amount = (req['amount'] ?? 0).toDouble();
                  final transactionId = req['transaction_id'] ?? 'غير متوفر';
                  final senderPhone = req['sender_phone'] ?? 'غير متوفر';
                  
                  final profile = req['profiles'] as Map?;
                  final userPhone = profile?['phone_number'] ?? 'غير متوفر (يحتاج ربط SQL)';

                  final dateStr = req['created_at'] != null ? req['created_at'].toString().split('T') : ['',''];
                  final date = dateStr[0];
                  final time = dateStr[1].length >= 5 ? dateStr[1].substring(0, 5) : '';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: _buildGlassContainer(
                      padding: const EdgeInsets.all(0),
                      radius: 20,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xff131C2E),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(color: _primaryColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                                        child: Icon(Icons.account_balance_wallet, color: _primaryColor, size: 20),
                                      ),
                                      const SizedBox(width: 10),
                                      Text('${amount.toStringAsFixed(0)} ل.س', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  Text('$date | $time', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                ],
                              ),
                              const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(color: Colors.white10, height: 1)),
                              
                              _buildDetailRow(Icons.person, 'حساب الراكب:', userPhone),
                              const SizedBox(height: 10),
                              _buildDetailRow(Icons.phone_android, 'محول من رقم:', senderPhone, isHighlight: true),
                              const SizedBox(height: 10),
                              _buildDetailRow(Icons.receipt_long, 'رقم العملية:', transactionId, isHighlight: true),
                              
                              const SizedBox(height: 24),
                              
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _approveRequest(req),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.greenAccent.withValues(alpha: 0.2),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        side: BorderSide(color: Colors.greenAccent.withValues(alpha: 0.5)),
                                      ),
                                      child: const Text('موافقة وإضافة', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _rejectRequest(req['id'].toString()),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.redAccent.withValues(alpha: 0.2),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.5)),
                                      ),
                                      child: const Text('رفض الطلب', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      ),
                    ),
                  ).animate().fade().slideY(begin: 0.1, delay: Duration(milliseconds: 100 * index));
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value, {bool isHighlight = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white54, size: 16),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(color: Colors.white54, fontSize: 13)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value, 
            style: TextStyle(
              color: isHighlight ? _primaryColor : Colors.white, 
              fontSize: 13, 
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
              fontFamily: isHighlight ? 'monospace' : null,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}