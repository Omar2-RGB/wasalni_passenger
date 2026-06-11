import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'search_screen.dart';
import 'chat_screen.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'notification_service.dart';
import 'package:geolocator/geolocator.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _availableCars = [];
  Map<String, dynamic>? _activeRide;
  bool _isLoading = true;

  // إعدادات الخريطة والتتبع اللحظي
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};

  String? _selectedDestinationName;
  int? _fixedPrice;

  @override
  void initState() {
    super.initState();
    _fetchCars();
    _listenToRideStatus();
  }

  Future<void> _fetchCars() async {
    try {
      final data = await supabase.from('driver_profiles').select();
      if (mounted) {
        setState(() {
          _availableCars = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching cars: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // الاستماع اللحظي للرحلة (هنا يتم استقبال حركة الكابتن)
  void _listenToRideStatus() {
    // استخدمنا stream للاستماع لأي تغيير في جدول الرحلات
    supabase.from('rides')
        .stream(primaryKey: ['id'])
        .eq('status', 'accepted')
        .listen((data) {
      if (mounted) {
        setState(() {
          _activeRide = data.isNotEmpty ? data.first : null;
          
          // إذا كان هناك رحلة نشطة، قم بتحديث موقع السيارة على الخريطة
          if (_activeRide != null) {
            double? driverLat = _activeRide!['driver_lat']?.toDouble();
            double? driverLng = _activeRide!['driver_lng']?.toDouble();
            
            if (driverLat != null && driverLng != null) {
              _updateCarMarker(driverLat, driverLng);
            }
          }
        });
      }
    });
  }

  // دالة تحريك مؤشر السيارة (الكابتن) على الشاشة
  void _updateCarMarker(double lat, double lng) {
    final newPosition = LatLng(lat, lng);
    
    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('driver_car'),
          position: newPosition,
          // يمكننا لاحقاً استبدال هذا بأيقونة سيارة حقيقية
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: 'كابتن وصلني 🚖'),
        )
      };
    });

    // تحريك الكاميرا بسلاسة لتلحق بموقع الكابتن
    _mapController?.animateCamera(CameraUpdate.newLatLng(newPosition));
  }

  // طلب الرحلة (مع طباعة الخطأ 400 في حال حدوثه لمعرفة الحقل الناقص)
 Future<void> _requestRide(String driverId) async {
    if (_selectedDestinationName == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار وجهة أولاً', style: TextStyle(fontFamily: 'Cairo'))));
      return;
    }
    
    try {
      // 1. جلب موقع الراكب الحالي قبل إرسال الطلب
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء تفعيل الـ GPS (الموقع)', style: TextStyle(fontFamily: 'Cairo'))));
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      // أخذ الإحداثيات الحالية للراكب
      Position passengerPosition = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

      // 2. إرسال الطلب لقاعدة البيانات متضمناً موقع الراكب (start_lat, start_lng)
      await supabase.from('rides').insert({
        'driver_id': driverId,
        'status': 'pending',
        'destination': _selectedDestinationName,
        'agreed_price': _fixedPrice ?? 5000,
        'start_lat': passengerPosition.latitude,
        'start_lng': passengerPosition.longitude,
      });

      // 3. جلب التوكن الخاص بالكابتن من جدول driver_profiles
      final driverData = await supabase
          .from('driver_profiles')
          .select('fcm_token')
          .eq('user_id', driverId)
          .maybeSingle();

      // 4. إرسال الإشعار للكابتن
      if (driverData != null && driverData['fcm_token'] != null) {
        await NotificationService.sendNotificationToDriver(
          driverData['fcm_token'],
          'طلب رحلة جديد 🚖',
          'لديك طلب جديد للذهاب إلى $_selectedDestinationName',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الطلب بنجاح!', style: TextStyle(fontFamily: 'Cairo'))));
      }
    } on PostgrestException catch (e) {
      debugPrint("خطأ من السيرفر (Supabase): ${e.message}");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: ${e.message}', style: const TextStyle(fontFamily: 'Cairo'))));
      }
    } catch (e) {
      debugPrint("خطأ في تحديد الموقع أو الإشعار: $e");
    }
  }

  Future<void> _cancelRide() async {
    final rideId = _activeRide!['id'];
    await supabase.from('rides').update({'status': 'cancelled'}).eq('id', rideId);
    setState(() {
      _activeRide = null;
      _markers.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        backgroundColor: Colors.transparent, 
        elevation: 0, 
        title: const Text('كباتن وصلني', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontFamily: 'Cairo'))
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF38BDF8)))
        : _activeRide != null 
          ? Center(child: _buildActiveRideCard())
          : Column(
              children: [
                // زر اختيار الوجهة
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: ElevatedButton(
                    onPressed: () async {
                      final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchScreen()));
                      if (result != null) {
                        setState(() => _selectedDestinationName = result);
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white10, padding: const EdgeInsets.all(20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                    child: Row(children: [const Icon(Icons.location_on, color: Colors.blue), const SizedBox(width: 10), Text(_selectedDestinationName ?? 'حدد وجهتك...', style: const TextStyle(color: Colors.white, fontFamily: 'Cairo'))]),
                  ),
                ),
                
                // قائمة الكباتن المتاحين
                Expanded(
                  child: ListView.builder(
                    itemCount: _availableCars.length,
                    itemBuilder: (context, index) {
                      final car = _availableCars[index];
                      return _buildDriverCard(car);
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildDriverCard(Map<String, dynamic> car) {
    return Container(
      height: 250,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30), 
        image: DecorationImage(image: NetworkImage(car['car_image_url'] ?? 'https://via.placeholder.com/400x200?text=Car'), fit: BoxFit.cover)
      ),
      child: Stack(
        children: [
          Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), gradient: const LinearGradient(colors: [Colors.black87, Colors.transparent], begin: Alignment.bottomCenter, end: Alignment.center))),
          Positioned(bottom: 20, left: 20, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(car['driver_name'] ?? 'كابتن', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Cairo')), Text('${car['car_model']}', style: const TextStyle(color: Colors.white70, fontFamily: 'Cairo'))])),
          Positioned(bottom: 20, right: 20, child: IconButton(onPressed: () => _requestRide(car['user_id']), icon: const Icon(Icons.arrow_forward, color: Colors.white, size: 30), style: IconButton.styleFrom(backgroundColor: Colors.blue)))
        ],
      ),
    );
  }

  Widget _buildActiveRideCard() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(40)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('الكابتن في الطريق إليك! 🚖', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
          const SizedBox(height: 20),
          
          // الخريطة اللحظية التي تعرض حركة الكابتن
          SizedBox(
            height: 250,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: GoogleMap(
                initialCameraPosition: const CameraPosition(target: LatLng(33.51, 36.27), zoom: 16),
                markers: _markers,
                onMapCreated: (GoogleMapController controller) {
                  _mapController = controller;
                },
              ),
            ),
          ),
          
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatScreen(
                    rideId: _activeRide!['id'].toString(),
                    myUserId: 'passenger', 
                  ),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_rounded),
            label: const Text('مراسلة الكابتن 💬', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, fontSize: 18)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF38BDF8),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 60),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
          const SizedBox(height: 15),
          TextButton(
            onPressed: _cancelRide,
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent, padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20)),
            child: const Text('إلغاء الرحلة', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}