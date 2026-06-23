// lib/screens/driver_home_screen.dart
import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

// 🔥 مكتبة تشغيل الصوت
import 'package:just_audio/just_audio.dart'; 

import 'driver_ride_details_screen.dart';
import 'driver_drawer.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final MapController _mapController = MapController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  LatLng _currentPosition = const LatLng(34.7304, 36.7136);
  bool _isLoadingLocation = true;
  bool _isOnline = false;
  bool _isDarkMode = true; 
  
  List<Map<String, dynamic>> _pendingRides = [];
  RealtimeChannel? _ridesChannel;
  StreamSubscription<Position>? _locationSubscription;

  final Color _primaryColor = const Color(0xFF00E5FF);

  List<LatLng> _routeToPassenger = [];
  bool _isLoadingRoute = false;
  String? _activeRideId;
  LatLng? _passengerPickupLocation;
  Map<String, dynamic>? _activeRideData;
  
  String _driverVehicleClass = 'standard';

  // 🔥 مشغل الصوت
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentlyPlayingUrl;

  @override
  void initState() {
    super.initState();
    _initDriverData();
    
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        setState(() {
          _currentlyPlayingUrl = null;
        });
        _audioPlayer.stop();
      }
    });
  }

  Future<void> _initDriverData() async {
    await _getCurrentLocation();
    await _loadDriverProfile();
    await _loadOnlineStatus();
    _setupRealtimeListener();
    _startLocationUpdates();
  }

  Future<void> _loadDriverProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    if (driverId == null) return;
    try {
      final supabase = Supabase.instance.client;
      final data = await supabase
          .from('drivers')
          .select('vehicle_class')
          .eq('id', driverId)
          .maybeSingle();
      if (data != null && data['vehicle_class'] != null) {
        setState(() {
          _driverVehicleClass = data['vehicle_class'];
        });
      }
    } catch (e) {
      debugPrint("خطأ في جلب بيانات السائق: $e");
    }
  }

  Map<String, dynamic> _getClassDetails(String? classType) {
    switch (classType) {
      case 'vip': return {'name': 'طلب VIP', 'icon': Icons.star, 'color': Colors.purpleAccent};
      case 'family': return {'name': 'طلب عائلي', 'icon': Icons.family_restroom, 'color': Colors.tealAccent};
      case 'motorcycle': return {'name': 'طلب توصيل/دباب', 'icon': Icons.two_wheeler, 'color': Colors.orangeAccent};
      case 'standard':
      default: return {'name': 'تكسي عادي', 'icon': Icons.local_taxi, 'color': _primaryColor};
    }
  }

  // 🔥 إضافة الدالة الآمنة لقراءة طريقة الدفع
  Map<String, dynamic> _getPaymentInfo(String? method) {
    switch (method) {
      case 'wallet':
        return {'text': 'شام كاش 💳 (مدفوع)', 'color': Colors.greenAccent};
      case 'family_wallet':
        return {'text': 'محفظة العائلة 👨‍👩‍👧 (مدفوع)', 'color': Colors.tealAccent};
      case 'cash':
      default:
        return {'text': 'دفع كاش 💵 (نقداً)', 'color': Colors.orangeAccent};
    }
  }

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

  void _openEarnings() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('صفحة الأرباح والمحفظة ستفتح هنا 💰'), backgroundColor: Colors.blue));
  }

  void _openSettings() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('صفحة الإعدادات ستفتح هنا ⚙️'), backgroundColor: Colors.blue));
  }

  Future<void> _loadOnlineStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    if (driverId == null) return;
    final supabase = Supabase.instance.client;
    final data = await supabase.from('drivers').select('is_online').eq('id', driverId).maybeSingle();
    setState(() => _isOnline = data?['is_online'] ?? false);
  }

  Future<void> _toggleOnline(bool value) async {
    setState(() => _isOnline = value);
    await _updateDriverOnlineStatus();
  }

  Future<void> _updateDriverOnlineStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    if (driverId == null) return;
    await Supabase.instance.client
        .from('drivers')
        .update({'is_online': _isOnline, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', driverId);
  }

  Future<void> _getCurrentLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) await Geolocator.requestPermission();
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(pos.latitude, pos.longitude);
          _isLoadingLocation = false;
        });
        _mapController.move(_currentPosition, 14.5);
      }
    } catch (e) {
      setState(() => _isLoadingLocation = false);
    }
  }

  void _startLocationUpdates() {
    _locationSubscription = Geolocator.getPositionStream(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high))
        .listen((pos) async {
          final prefs = await SharedPreferences.getInstance();
          final driverId = prefs.getString('user_id');
          if (driverId != null && _isOnline) {
            await Supabase.instance.client
                .from('drivers')
                .update({'current_lat': pos.latitude, 'current_lng': pos.longitude, 'updated_at': DateTime.now().toIso8601String()})
                .eq('id', driverId);
            setState(() => _currentPosition = LatLng(pos.latitude, pos.longitude));
            _mapController.move(_currentPosition, 14.5);
            if (_activeRideId != null && _passengerPickupLocation != null) {
              _fetchRoute(_currentPosition, _passengerPickupLocation!);
            }
          }
        });
  }

  Future<void> _fetchRoute(LatLng driverStart, LatLng passengerEnd) async {
    if (driverStart == passengerEnd) return;
    setState(() => _isLoadingRoute = true);
    try {
      final url = 'https://router.project-osrm.org/route/v1/driving/${driverStart.longitude},${driverStart.latitude};${passengerEnd.longitude},${passengerEnd.latitude}?overview=full&geometries=geojson';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
          final points = coordinates.map<LatLng>((coord) => LatLng(coord[1], coord[0])).toList();
          setState(() => _routeToPassenger = points);
        }
      }
    } catch (e) {
      debugPrint("خطأ في جلب المسار: $e");
    } finally {
      setState(() => _isLoadingRoute = false);
    }
  }

  void _setupRealtimeListener() async {
    final supabase = Supabase.instance.client;
    _ridesChannel = supabase.channel('driver_pending_rides');
    _ridesChannel!
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'rides',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'status', value: 'pending'),
          callback: (_) async => await _fetchPendingRides(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'rides',
          callback: (payload) async {
            await _fetchPendingRides();
            final newStatus = payload.newRecord['status'];
            final rideId = payload.newRecord['id'].toString();
            final driverIdPayload = payload.newRecord['driver_id'];
            final prefs = await SharedPreferences.getInstance();
            final currentDriverId = prefs.getString('user_id');

            if (newStatus == 'accepted' && driverIdPayload == currentDriverId) {
              final supabase = Supabase.instance.client;
              final fullRideData = await supabase
                  .from('rides')
                  .select('*, passenger:passenger_id(full_name, phone_number)')
                  .eq('id', rideId)
                  .maybeSingle();

              if (fullRideData != null) {
                setState(() {
                  _activeRideId = rideId;
                  _activeRideData = fullRideData; 
                  _passengerPickupLocation = LatLng(
                    fullRideData['pickup_lat']?.toDouble() ?? _currentPosition.latitude,
                    fullRideData['pickup_lng']?.toDouble() ?? _currentPosition.longitude,
                  );
                });
                
                if (_passengerPickupLocation != null) {
                  _fetchRoute(_currentPosition, _passengerPickupLocation!);
                }
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('✅ الراكب وافق على السعر! يمكنك التوجه إليه.'), backgroundColor: Colors.green),
                  );
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DriverRideDetailsScreen(
                        rideId: rideId,
                        rideData: _activeRideData!, 
                      ),
                    ),
                  );
                }
              }
            } else if (newStatus == 'cancelled' || newStatus == 'completed') {
              if (rideId == _activeRideId) {
                setState(() {
                  _activeRideId = null;
                  _activeRideData = null;
                  _passengerPickupLocation = null;
                  _routeToPassenger = [];
                });
              }
            }
          },
        )
        .subscribe();
    await _fetchPendingRides();
  }

  Future<void> _fetchPendingRides() async {
    try {
      final supabase = Supabase.instance.client;
      final res = await supabase
          .from('rides')
          .select('*, passenger:passenger_id(full_name, phone_number)')
          .eq('status', 'pending')
          .eq('requested_class', _driverVehicleClass)
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() => _pendingRides = List<Map<String, dynamic>>.from(res));
      }
    } catch (e) {
      debugPrint("خطأ في جلب الطلبات: $e");
    }
  }

  Future<void> _acceptRide(Map<String, dynamic> ride) async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    if (driverId == null) return;
    
    final priceController = TextEditingController();
    
    final price = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          top: 24, left: 24, right: 24,
        ),
        decoration: const BoxDecoration(
          color: Color(0xff090D1A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            Icon(Icons.local_offer, color: _primaryColor, size: 40),
            const SizedBox(height: 12),
            const Text('أرسل عرض سعر للراكب', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              style: TextStyle(color: _primaryColor, fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: 'مثال: 15000',
                hintStyle: const TextStyle(color: Colors.white24, fontSize: 20),
                filled: true,
                fillColor: const Color(0xff1E293B),
                suffixText: 'ل.س',
                suffixStyle: const TextStyle(color: Colors.white54, fontSize: 16),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final val = double.tryParse(priceController.text);
                      if (val != null && val > 0) {
                        Navigator.pop(ctx, val);
                      } else {
                        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('يرجى إدخال سعر صحيح')));
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: const Text('إرسال العرض 🔥', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );

    if (price != null) {
      try {
        await Supabase.instance.client.from('rides').update({
          'driver_id': driverId,
          'price': price,
          'status': 'price_proposed',
        }).eq('id', ride['id']);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: const Text('تم إرسال السعر للراكب بانتظار الموافقة ⏳'), backgroundColor: _primaryColor),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _toggleAudio(String url) async {
    if (_currentlyPlayingUrl == url && _audioPlayer.playing) {
      await _audioPlayer.pause();
      setState(() => _currentlyPlayingUrl = null);
    } else {
      try {
        await _audioPlayer.setUrl(url);
        await _audioPlayer.play();
        setState(() => _currentlyPlayingUrl = url);
      } catch (e) {
        debugPrint("خطأ في تشغيل الصوت: $e");
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تشغيل المقطع الصوتي')));
      }
    }
  }

  void _showPendingRidesSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateSheet) => Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.only(top: 20, left: 16, right: 16),
          decoration: const BoxDecoration(
            color: Color(0xff090D1A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [
              Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.radar, color: _primaryColor, size: 24),
                  const SizedBox(width: 8),
                  const Text('الطلبات المتاحة حالياً', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _pendingRides.isEmpty
                    ? Center(child: Text("لا يوجد طلبات حالياً، ابقَ متصلاً...", style: TextStyle(color: Colors.white.withValues(alpha: 0.5))))
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: _pendingRides.length,
                        itemBuilder: (_, i) {
                          final ride = _pendingRides[i];
                          final passenger = ride['passenger'] as Map?;
                          final name = passenger?['full_name'] ?? 'راكب';
                          final phone = passenger?['phone_number'] ?? 'غير متوفر';
                          final pickup = ride['pickup_location'] ?? 'غير محدد';
                          final dropoff = ride['dropoff_location'] ?? 'غير محدد';
                          
                          // 🔥 تطبيق الدالة الجديدة هنا
                          final paymentData = _getPaymentInfo(ride['payment_method']);
                          
                          final notes = ride['notes']?.toString().trim() ?? '';
                          final voiceUrl = ride['voice_note_url']?.toString(); 
                          final classDetails = _getClassDetails(ride['requested_class']);
                          
                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xff1E293B),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 10)],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(color: _primaryColor.withValues(alpha: 0.15), shape: BoxShape.circle),
                                        child: Icon(Icons.person, color: _primaryColor, size: 24),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                const Icon(Icons.phone, color: Colors.white54, size: 14),
                                                const SizedBox(width: 4),
                                                Text(phone, style: const TextStyle(color: Colors.white54, fontSize: 13, letterSpacing: 1)),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(color: paymentData['color'].withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                                        child: Text(paymentData['text'], style: TextStyle(color: paymentData['color'], fontSize: 11, fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ),
                                  const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: Colors.white10, height: 1)),
                                  
                                  Row(
                                    children: [
                                      const Icon(Icons.my_location, color: Colors.white54, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text("من: $pickup", style: const TextStyle(color: Colors.white, fontSize: 13))),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(Icons.flag, color: Colors.redAccent, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text("إلى: $dropoff", style: const TextStyle(color: Colors.white, fontSize: 13))),
                                    ],
                                  ),

                                  const SizedBox(height: 12),
                                  
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: classDetails['color'].withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: classDetails['color'].withValues(alpha: 0.5)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(classDetails['icon'], color: classDetails['color'], size: 14),
                                        const SizedBox(width: 6),
                                        Text(classDetails['name'], style: TextStyle(color: classDetails['color'], fontSize: 11, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),

                                  if (voiceUrl != null && voiceUrl.isNotEmpty)
                                    Container(
                                      margin: const EdgeInsets.only(top: 12),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.greenAccent.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.5)),
                                      ),
                                      child: Row(
                                        children: [
                                          GestureDetector(
                                            onTap: () {
                                              _toggleAudio(voiceUrl);
                                              setStateSheet((){}); 
                                            },
                                            child: CircleAvatar(
                                              backgroundColor: Colors.greenAccent,
                                              radius: 18,
                                              child: Icon(
                                                _currentlyPlayingUrl == voiceUrl ? Icons.pause : Icons.play_arrow,
                                                color: Colors.black,
                                                size: 24,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          const Text("يوجد تسجيل صوتي للطلب 🎧", style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                                        ],
                                      ),
                                    ),

                                  if (notes.isNotEmpty)
                                    Container(
                                      margin: const EdgeInsets.only(top: 12),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
                                      ),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Icon(Icons.info_outline, color: Colors.amber, size: 18),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              "ملاحظة الراكب:\n$notes",
                                              style: const TextStyle(color: Colors.amber, fontSize: 13, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  
                                  const SizedBox(height: 16),
                                  
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () => _acceptRide(ride),
                                      style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                      child: const Text('تقديم عرض سعر', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ).animate().fade().slideY(begin: 0.1, delay: Duration(milliseconds: 100 * i));
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlassContainer({required Widget child, double radius = 24, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xff090D1A).withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildActionIcon(IconData icon, String label, VoidCallback onTap, {bool hasBadge = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), shape: BoxShape.circle),
                child: Icon(icon, color: _primaryColor, size: 24),
              ),
              if (hasBadge)
                Positioned(
                  top: -2, right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                    child: Text('${_pendingRides.length}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: const Offset(1,1), end: const Offset(1.2, 1.2), duration: 600.ms),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _toggleMapMode() => setState(() => _isDarkMode = !_isDarkMode);

  @override
  Widget build(BuildContext context) {
    final tileLayer = _isDarkMode
        ? 'https://{s}.basemaps.cartocdn.com/rastertiles/dark_all/{z}/{x}/{y}{r}.png'
        : 'https://{s}.basemaps.cartocdn.com/rastertiles/light_all/{z}/{x}/{y}{r}.png';

    // 🔥 استخراج بيانات الدفع للرحلة النشطة
    final activePaymentInfo = _getPaymentInfo(_activeRideData?['payment_method']);

    return Scaffold(
      key: _scaffoldKey,
      extendBodyBehindAppBar: true, 
      backgroundColor: const Color(0xff050914),
      drawer: const DriverDrawer(),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: _currentPosition, initialZoom: 14.5),
            children: [
              TileLayer(
                urlTemplate: tileLayer,
                subdomains: const ['a', 'b', 'c', 'd'],
              ),
              MarkerLayer(markers: [
                Marker(
                  point: _currentPosition, 
                  width: 60, height: 60, 
                  child: Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: _primaryColor.withValues(alpha: 0.2), border: Border.all(color: _primaryColor, width: 2)), 
                    child: Icon(Icons.directions_car, color: _primaryColor, size: 28)
                  ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 2000.ms)
                )
              ]),
              if (_passengerPickupLocation != null)
                MarkerLayer(markers: [
                  Marker(
                    point: _passengerPickupLocation!, 
                    width: 60, height: 60, 
                    child: const Icon(Icons.location_on, color: Colors.redAccent, size: 40)
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .slideY(begin: -0.2, end: 0, duration: 500.ms, curve: Curves.easeOut)
                  )
                ]),
              if (_routeToPassenger.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(points: _routeToPassenger, color: _primaryColor, strokeWidth: 4),
                  ],
                ),
              if (_isLoadingRoute)
                const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))),
            ],
          ),
          if (_isLoadingLocation) const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))),

          Positioned(
            top: 0, left: 0, right: 0, height: 140,
            child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent]))),
          ),

          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 20, right: 20,
            child: _buildGlassContainer(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => _scaffoldKey.currentState?.openDrawer(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle),
                          child: const Icon(Icons.menu, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text("بوابة الكابتن", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Row(
                    children: [
                      Text(_isOnline ? "متاح للعمل" : "مشغول", style: TextStyle(color: _isOnline ? _primaryColor : Colors.white54, fontWeight: FontWeight.bold, fontSize: 12)),
                      const SizedBox(width: 8),
                      Switch(
                        value: _isOnline, 
                        onChanged: _toggleOnline, 
                        activeColor: Colors.black, 
                        activeTrackColor: _primaryColor,
                        inactiveThumbColor: Colors.white54,
                        inactiveTrackColor: Colors.white10,
                      ),
                    ],
                  ),
                ],
              ),
            ).animate().slideY(begin: -1),
          ),

          Positioned(
            bottom: 150, right: 20,
            child: Column(
              children: [
                FloatingActionButton(
                  heroTag: "theme_btn",
                  backgroundColor: const Color(0xff1E293B),
                  mini: true,
                  child: Icon(_isDarkMode ? Icons.wb_sunny : Icons.nightlight_round, color: _primaryColor, size: 20),
                  onPressed: _toggleMapMode,
                ).animate().scale(delay: 200.ms),
                const SizedBox(height: 12),
                FloatingActionButton(
                  heroTag: "loc_btn",
                  backgroundColor: const Color(0xff1E293B),
                  child: Icon(Icons.my_location, color: _primaryColor),
                  onPressed: () => _mapController.move(_currentPosition, 14.5),
                ).animate().scale(delay: 300.ms),
              ],
            ),
          ),

          if (_pendingRides.isNotEmpty && _activeRideId == null)
            Positioned(
              bottom: 110, left: 20, right: 20,
              child: GestureDetector(
                onTap: _showPendingRidesSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: _primaryColor.withValues(alpha: 0.4), blurRadius: 15, spreadRadius: 2)],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.local_taxi, color: Colors.black),
                      const SizedBox(width: 10),
                      Text("🚀 لديك ${_pendingRides.length} طلبات جديدة! اضغط للرد", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: const Offset(1,1), end: const Offset(1.02, 1.02), duration: 800.ms),
              ),
            ),

          if (_activeRideId == null)
            Positioned(
              bottom: 20, left: 20, right: 20,
              child: _buildGlassContainer(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
                radius: 25,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionIcon(Icons.inbox, "الطلبات", _showPendingRidesSheet, hasBadge: _pendingRides.isNotEmpty),
                    _buildActionIcon(Icons.account_balance_wallet, "الأرباح", _openEarnings),
                    _buildActionIcon(Icons.settings, "الإعدادات", _openSettings),
                    _buildActionIcon(Icons.support_agent, "الدعم", _launchWhatsApp),
                  ],
                ),
              ).animate().slideY(begin: 1, duration: 600.ms),
            ),

          if (_activeRideId != null && _activeRideData != null)
            Positioned(
              bottom: 30, left: 20, right: 20, 
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DriverRideDetailsScreen(
                        rideId: _activeRideId!,
                        rideData: _activeRideData!,
                      ),
                    ),
                  );
                },
                child: _buildGlassContainer(
                  padding: const EdgeInsets.all(16),
                  radius: 20,
                  child: Row(
                    children: [
                      const Icon(Icons.navigation, color: Colors.greenAccent, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('أنت في طريقك للراكب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            // 🔥 تمييز نوع الدفع في الشريط السفلي مباشرة
                            Row(
                              children: [
                                const Text("الحساب: ", style: TextStyle(color: Colors.white70, fontSize: 11)),
                                Text(activePaymentInfo['text'], style: TextStyle(color: activePaymentInfo['color'], fontSize: 11, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.white),
                    ],
                  ),
                ),
              ).animate().slideY(begin: 1, curve: Curves.easeOutBack),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _ridesChannel?.unsubscribe();
    _locationSubscription?.cancel();
    _audioPlayer.dispose(); 
    super.dispose();
  }
}