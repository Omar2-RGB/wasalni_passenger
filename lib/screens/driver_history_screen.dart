// lib/screens/driver_history_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DriverHistoryScreen extends StatefulWidget {
  const DriverHistoryScreen({super.key});

  @override
  State<DriverHistoryScreen> createState() => _DriverHistoryScreenState();
}

class _DriverHistoryScreenState extends State<DriverHistoryScreen> {
  // ✅ اللون الأساسي الجديد (أزرق سماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);
  List<Map<String, dynamic>> _historyRides = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHistoryRides();
  }

  Future<void> _fetchHistoryRides() async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    if (driverId == null) return;

    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('rides')
          .select('*, passenger:passenger_id(full_name, phone_number)')
          .eq('driver_id', driverId)
          .inFilter('status', ['completed', 'cancelled'])
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _historyRides = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("خطأ في جلب السجل: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate).toLocal();
      final today = DateTime.now();
      final difference = today.difference(date).inDays;

      String dayString = '';
      if (difference == 0 && today.day == date.day) {
        dayString = 'اليوم';
      } else if (difference == 1 || (difference == 0 && today.day != date.day)) {
        dayString = 'الأمس';
      } else {
        dayString = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      }

      final timeString = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
      return '$dayString  |  $timeString';
    } catch (e) {
      return 'تاريخ غير معروف';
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
            color: const Color(0xff1E293B).withValues(alpha: 0.5), // ✅ withValues
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)), // ✅ withValues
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
        title: const Text('سجل الرحلات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
          else if (_historyRides.isEmpty)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 80, color: Colors.white.withValues(alpha: 0.1)), // ✅ withValues
                  const SizedBox(height: 16),
                  const Text('لا يوجد رحلات سابقة في سجلك حتى الآن.', style: TextStyle(color: Colors.white54, fontSize: 16)),
                ],
              ),
            ).animate().fade(duration: 600.ms)
          else
            SafeArea(
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                itemCount: _historyRides.length,
                itemBuilder: (context, index) {
                  final ride = _historyRides[index];
                  final passenger = ride['passenger'] as Map? ?? {};
                  final name = passenger['full_name'] ?? 'راكب';
                  final pickup = ride['pickup_location'] ?? 'غير محدد';
                  final dropoff = ride['dropoff_location'] ?? 'غير محدد';
                  final price = (ride['price'] ?? 0).toDouble();
                  final status = ride['status'];
                  final date = ride['created_at'] != null ? _formatDate(ride['created_at']) : 'تاريخ غير معروف';

                  final isCompleted = status == 'completed';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: _buildGlassContainer(
                      padding: const EdgeInsets.all(0),
                      radius: 20,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xff131C2E),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.05)), // ✅ withValues
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 10)], // ✅ withValues
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // الترويسة: التاريخ والحالة
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.calendar_month, color: Colors.white54, size: 14),
                                      const SizedBox(width: 6),
                                      Text(date, style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isCompleted ? Colors.greenAccent.withValues(alpha: 0.1) : Colors.redAccent.withValues(alpha: 0.1), // ✅ withValues
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: isCompleted ? Colors.greenAccent.withValues(alpha: 0.3) : Colors.redAccent.withValues(alpha: 0.3)), // ✅ withValues
                                    ),
                                    child: Text(
                                      isCompleted ? 'مكتملة ✓' : 'ملغاة ✗',
                                      style: TextStyle(color: isCompleted ? Colors.greenAccent : Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: Colors.white10, height: 1)),
                              
                              // المسار
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Column(
                                    children: [
                                      const Icon(Icons.my_location, color: Colors.white54, size: 16),
                                      Container(height: 20, width: 2, color: Colors.white10, margin: const EdgeInsets.symmetric(vertical: 4)),
                                      const Icon(Icons.flag, color: Colors.redAccent, size: 16),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(pickup, style: const TextStyle(color: Colors.white, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 14),
                                        Text(dropoff, style: const TextStyle(color: Colors.white, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              
                              // التذييل: اسم الراكب والسعر
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(12)), // ✅ withValues
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.person, color: Colors.white38, size: 16),
                                        const SizedBox(width: 6),
                                        Text(name, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                      ],
                                    ),
                                    Text(
                                      '${price.toStringAsFixed(0)} ل.س',
                                      style: TextStyle(
                                        color: isCompleted ? _primaryColor : Colors.white38, 
                                        fontSize: 16, 
                                        fontWeight: FontWeight.bold,
                                        decoration: isCompleted ? TextDecoration.none : TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
}