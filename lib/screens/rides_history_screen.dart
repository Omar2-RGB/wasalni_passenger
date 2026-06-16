// lib/screens/rides_history_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class RidesHistoryScreen extends StatefulWidget {
  const RidesHistoryScreen({super.key});

  @override
  State<RidesHistoryScreen> createState() => _RidesHistoryScreenState();
}

class _RidesHistoryScreenState extends State<RidesHistoryScreen> {
  // ✅ اللون الأساسي الجديد (أزرق سماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);
  
  List<Map<String, dynamic>> _rides = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRides();
  }

  Future<void> _fetchRides() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;
    final supabase = Supabase.instance.client;
    final res = await supabase
        .from('rides')
        .select('*')
        .eq('passenger_id', userId)
        .order('created_at', ascending: false);
    setState(() {
      _rides = List<Map<String, dynamic>>.from(res);
      _isLoading = false;
    });
  }

  String _statusText(String status) {
    switch (status) {
      case 'pending': return 'قيد الانتظار';
      case 'accepted': return 'تم القبول';
      case 'started': return 'بدأت';
      case 'completed': return 'منتهية';
      case 'cancelled': return 'ملغية';
      case 'scheduled': return 'محجوزة';
      default: return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending': return Colors.orange;
      case 'accepted': return Colors.blue;
      case 'started': return Colors.green;
      case 'completed': return Colors.grey;
      case 'cancelled': return Colors.red;
      case 'scheduled': return Colors.purple;
      default: return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff050914),
      appBar: AppBar(
        title: const Text('رحلاتي', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xff090D1A),
        centerTitle: true,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _primaryColor))
          : _rides.isEmpty
              ? const Center(child: Text('لا توجد رحلات', style: TextStyle(color: Colors.white70)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _rides.length,
                  itemBuilder: (_, i) {
                    final ride = _rides[i];
                    final price = (ride['price'] ?? 0).toDouble();
                    final pickup = ride['pickup_location'] ?? 'غير محدد';
                    final dropoff = ride['dropoff_location'] ?? 'غير محدد';
                    final date = ride['created_at'] != null 
                        ? DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(ride['created_at'])) 
                        : '';
                    final status = ride['status'] ?? '';

                    return Card(
                      color: const Color(0xff131C2E),
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text(
                          '$pickup → $dropoff',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Text(
                              'السعر: ${price.toStringAsFixed(0)} ل.س',
                              style: TextStyle(color: _primaryColor),
                            ),
                            Text(
                              'التاريخ: $date',
                              style: const TextStyle(color: Colors.white54),
                            ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _statusColor(status).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _statusColor(status).withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            _statusText(status),
                            style: TextStyle(
                              color: _statusColor(status),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}