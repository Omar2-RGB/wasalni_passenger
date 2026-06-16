// lib/screens/my_rides_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyRidesScreen extends StatefulWidget {
  const MyRidesScreen({super.key});

  @override
  State<MyRidesScreen> createState() => _MyRidesScreenState();
}

class _MyRidesScreenState extends State<MyRidesScreen> {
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
    final data = await supabase
        .from('rides')
        .select('*')
        .eq('passenger_id', userId)
        .order('created_at', ascending: false);

    setState(() {
      _rides = List<Map<String, dynamic>>.from(data);
      _isLoading = false;
    });
  }

  Color _getStatusColor(String status) {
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

  String _getStatusText(String status) {
    switch (status) {
      case 'pending': return 'قيد الانتظار';
      case 'accepted': return 'تم القبول';
      case 'started': return 'بدأت الرحلة';
      case 'completed': return 'منتهية';
      case 'cancelled': return 'ملغية';
      case 'scheduled': return 'محجوزة';
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff050914),
      appBar: AppBar(
        title: const Text('رحلاتي', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xff090D1A),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _primaryColor))
          : _rides.isEmpty
              ? const Center(child: Text('لا توجد رحلات', style: TextStyle(color: Colors.white70)))
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _rides.length,
                  itemBuilder: (context, index) {
                    final ride = _rides[index];
                    final price = (ride['price'] ?? 0).toDouble();
                    final date = ride['created_at'] != null
                        ? ride['created_at'].toString().substring(0, 16)
                        : '';

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      color: const Color(0xff131C2E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text(
                          '${ride['pickup_location'] ?? 'غير محدد'} → ${ride['dropoff_location'] ?? 'غير محدد'}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'السعر: ${price.toStringAsFixed(0)} ل.س',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'التاريخ: $date',
                                style: const TextStyle(color: Colors.white54),
                              ),
                            ],
                          ),
                        ),
                        trailing: Chip(
                          label: Text(
                            _getStatusText(ride['status'] ?? ''),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                          ),
                          backgroundColor: (_getStatusColor(ride['status'] ?? '')).withValues(alpha: 0.2),
                          side: BorderSide(
                            color: (_getStatusColor(ride['status'] ?? '')).withValues(alpha: 0.5),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}