// lib/screens/wallet_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  // ✅ اللون الأساسي الجديد (أزرق سماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);
  
  double _balance = 0.0;
  List<Map<String, dynamic>> _rechargeRequests = [];
  bool _isLoading = true;
  RealtimeChannel? _rechargeChannel;

  @override
  void initState() {
    super.initState();
    _loadWalletData();
    _setupRealtimeListener();
  }

  Future<void> _loadWalletData() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;
    
    final supabase = Supabase.instance.client;
    final profile = await supabase.from('profiles').select('balance').eq('id', userId).maybeSingle();
    
    if (mounted) {
      setState(() => _balance = (profile?['balance'] ?? 0).toDouble());
    }
    await _fetchRechargeRequests();
    
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchRechargeRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;
    
    final supabase = Supabase.instance.client;
    final res = await supabase
        .from('recharge_requests')
        .select('id, amount, status, created_at, transaction_id, sender_phone')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
        
    if (mounted) {
      setState(() => _rechargeRequests = List<Map<String, dynamic>>.from(res));
    }
  }

  void _setupRealtimeListener() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;
    
    final supabase = Supabase.instance.client;
    _rechargeChannel = supabase.channel('recharge_requests_$userId');
    _rechargeChannel!
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'recharge_requests',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (payload) async {
            await _fetchRechargeRequests();
            await _loadWalletData();
          },
        )
        .subscribe();
  }

  // 🔥 نافذة الشحن المطورة (طريقة شام كاش) 🔥
  Future<void> _createRechargeRequest() async {
    final amountController = TextEditingController();
    final phoneController = TextEditingController();
    final transactionController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Color(0xff090D1A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
                const SizedBox(height: 20),
                Icon(Icons.account_balance_wallet, color: _primaryColor, size: 50),
                const SizedBox(height: 16),
                const Text('طلب شحن الرصيد', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                
                // 💎 تعليمات الدفع الخاصة بشام كاش
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.greenAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      const Text('يرجى تحويل المبلغ أولاً عبر تطبيق شام كاش إلى الرقم التالي:', style: TextStyle(color: Colors.white70, fontSize: 12), textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.copy, color: Colors.greenAccent, size: 16),
                          const SizedBox(width: 8),
                          const Text('df6eb1645887d45fe6538cdd24ad0999', style: TextStyle(color: Colors.greenAccent, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 2)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text('ثم أدخل بيانات التحويل بالأسفل للتأكيد.', style: TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                TextFormField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'المبلغ المحول (ل.س)',
                    labelStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(Icons.money, color: Colors.white54),
                    filled: true,
                    fillColor: const Color(0xff1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty || double.tryParse(v) == null || double.parse(v) <= 0) ? 'يرجى إدخال مبلغ صحيح' : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'رقم الموبايل الذي حولت منه',
                    labelStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(Icons.phone_android, color: Colors.white54),
                    filled: true,
                    fillColor: const Color(0xff1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب للمطابقة' : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: transactionController,
                  keyboardType: TextInputType.text,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'رقم العملية (Transaction ID)',
                    labelStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(Icons.receipt_long, color: Colors.white54),
                    filled: true,
                    fillColor: const Color(0xff1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'رقم العملية مطلوب للتأكيد' : null,
                ),
                const SizedBox(height: 24),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        Navigator.pop(ctx, {
                          'amount': double.parse(amountController.text),
                          'sender_phone': phoneController.text.trim(),
                          'transaction_id': transactionController.text.trim(),
                        });
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('إرسال للتأكيد من الإدارة 🚀', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );

    if (result != null) {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId == null) return;
      
      final supabase = Supabase.instance.client;
      try {
        await supabase.from('recharge_requests').insert({
          'user_id': userId, 
          'amount': result['amount'], 
          'sender_phone': result['sender_phone'],
          'transaction_id': result['transaction_id'],
          'status': 'pending'
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: const Text('تم إرسال طلب الشحن للإدارة بنجاح ⏳', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)), backgroundColor: _primaryColor),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.redAccent));
        }
      }
    }
  }

  // ============== الواجهة المرئية الأساسية ==============
  Widget _buildGlassContainer({required Widget child, double radius = 24, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xff1E293B).withValues(alpha: 0.5),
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
        title: const Text('محفظتي الرقمية', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), 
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
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xff0A0F1F), Color(0xff050914)],
              ),
            ),
          ),
          
          if (_isLoading)
            Center(child: CircularProgressIndicator(color: _primaryColor))
          else
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                          BoxShadow(color: _primaryColor.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('الرصيد الحالي المتاح', style: TextStyle(color: Colors.black54, fontSize: 14, fontWeight: FontWeight.w600)),
                              Icon(Icons.wifi, color: Colors.black.withValues(alpha: 0.3)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${_balance.toStringAsFixed(0)} ل.س', 
                            style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: Colors.black, letterSpacing: 1)
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _createRechargeRequest, 
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.black,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    elevation: 0,
                                  ),
                                  icon: const Icon(Icons.add_circle, color: Colors.white, size: 20),
                                  label: const Text('شحن المحفظة (شام كاش)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fade().slideY(begin: -0.2, duration: 500.ms, curve: Curves.easeOutExpo),
                    
                    const SizedBox(height: 32),
                    
                    Row(
                      children: [
                        const Icon(Icons.history, color: Colors.white54, size: 20),
                        const SizedBox(width: 8),
                        const Text('سجل الشحن والعمليات', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ).animate().fade(delay: 200.ms),
                    
                    const SizedBox(height: 16),
                    
                    if (_rechargeRequests.isEmpty) 
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Column(
                            children: [
                              Icon(Icons.receipt_long, size: 60, color: Colors.white.withValues(alpha: 0.1)),
                              const SizedBox(height: 12),
                              const Text('لا توجد أي حركات مالية سابقة', style: TextStyle(color: Colors.white54)),
                            ],
                          ),
                        )
                      ).animate().fade(delay: 300.ms)
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _rechargeRequests.length,
                        itemBuilder: (_, i) {
                          final req = _rechargeRequests[i];
                          final amount = (req['amount'] ?? 0).toDouble();
                          final status = req['status'];
                          final transactionId = req['transaction_id'] ?? 'غير متوفر';
                          
                          final dateStr = req['created_at'] != null ? req['created_at'].toString().split('T') : ['',''];
                          final date = dateStr[0];
                          final time = dateStr[1].length >= 5 ? dateStr[1].substring(0, 5) : '';

                          Color statusColor;
                          String statusText;
                          IconData statusIcon;

                          if (status == 'pending') {
                            statusColor = Colors.orangeAccent;
                            statusText = 'قيد المراجعة';
                            statusIcon = Icons.hourglass_empty;
                          } else if (status == 'approved') {
                            statusColor = Colors.greenAccent;
                            statusText = 'تم الشحن';
                            statusIcon = Icons.check_circle;
                          } else {
                            statusColor = Colors.redAccent;
                            statusText = 'مرفوض';
                            statusIcon = Icons.cancel;
                          }

                          return _buildGlassContainer(
                            padding: const EdgeInsets.all(0),
                            radius: 20,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xff131C2E),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                leading: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(statusIcon, color: statusColor, size: 24),
                                ),
                                title: Text('${amount.toStringAsFixed(0)} ل.س', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.receipt, size: 12, color: Colors.white38),
                                          const SizedBox(width: 4),
                                          Text('رقم العملية: $transactionId', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.calendar_today, size: 12, color: Colors.white38),
                                          const SizedBox(width: 4),
                                          Text('$date  |  $time', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                                  ),
                                  child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ),
                          ).animate().fade().slideX(begin: 0.1, delay: Duration(milliseconds: 100 * i));
                        },
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _rechargeChannel?.unsubscribe();
    super.dispose();
  }
}