// lib/screens/wasalni_home_screen.dart
import 'dart:async';
import 'dart:io';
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
import 'dart:convert';
import 'drawer.dart';
import 'wallet_screen.dart';
import 'chat_screen.dart';
import '../services/cham_cash_service.dart';

import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class WasalniHomeScreen extends StatefulWidget {
  const WasalniHomeScreen({super.key});

  @override
  State<WasalniHomeScreen> createState() => _WasalniHomeScreenState();
}

class _WasalniHomeScreenState extends State<WasalniHomeScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _pickupController = TextEditingController();
  final TextEditingController _dropoffController = TextEditingController();
  final TextEditingController _transactionController = TextEditingController();
  final TextEditingController _ratingCommentController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  final Color _primaryColor = const Color(0xFF00E5FF);
  LatLng _currentPosition = const LatLng(34.7304, 36.7136);
  bool _isLoadingLocation = true;
  String? _currentRideId;
  Map<String, dynamic>? _currentDriver;
  LatLng? _driverPosition;
  RealtimeChannel? _rideChannel;
  RealtimeChannel? _driverLocationChannel;
  List<Map<String, dynamic>> _nearbyDrivers = [];

  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;

  bool _isShared = false;
  int _sharedSeats = 1;
  double _walletBalance = 0.0;
  String _paymentMethod = 'wallet';
  
  String _selectedVehicleClass = 'standard'; 
  bool _isDeliveryMode = false;

  bool _isDarkMode = true;
  List<dynamic> _searchResults = [];

  double? _proposedPrice;
  bool _isWaitingForDriverPrice = false;
  bool _isProcessingPayment = false;
  Timer? _pollingTimer;

  int _driverRating = 0;
  bool _isRatingSubmitted = false;
  
  String _currentPickup = '';
  String _currentDropoff = '';
  double _currentPrice = 0.0;
  String _rideStatus = '';

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _estimatedTime = 'جاري الحساب...';
  double _distanceToDriver = 0.0;

  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  String? _recordedFilePath;
// 🔥 متغيرات المحفظة العائلية
  bool _hasFamilySponsor = false;
  String? _sponsorId;
  double _familyWalletBalance = 0.0;
  // 🔥 متغيرات الإعلانات
  List<Map<String, dynamic>> _adsList = [];
  late PageController _adsPageController;
  Timer? _adsTimer;
  int _currentAdIndex = 0;

  Color _getColorFromName(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'أحمر': case 'احمر': return Colors.red;
      case 'أزرق': case 'ازرق': return Colors.blue;
      case 'أخضر': case 'اخضر': return Colors.green;
      case 'أسود': case 'اسود': return Colors.black;
      case 'أبيض': case 'ابيض': return Colors.white;
      case 'رمادي': return Colors.grey;
      case 'ذهبي': return Colors.amber;
      case 'فضي': return Colors.grey.shade400;
      case 'بني': return Colors.brown;
      case 'بيج': return const Color(0xFFF5F5DC);
      case 'أصفر': case 'اصفر': return Colors.yellow;
      case 'برتقالي': return Colors.orange;
      case 'بنفسجي': return Colors.purple;
      case 'وردي': return Colors.pink;
      default: return Colors.grey.shade600;
    }
  }

 // 🔥 تحديث دالة فئة المركبة لتدعم مشاوير الدباب للركاب
  Map<String, dynamic> _getClassDetails(String? classType) {
    // نحدد إذا كانت الرحلة الحالية هي توصيل أغراض بناءً على حالة الواجهة أو نصوص الرحلة
    bool isDelivery = _isDeliveryMode || _currentPickup.contains('📦');
    
    switch (classType) {
      case 'vip': return {'name': 'VIP', 'icon': Icons.star, 'color': Colors.purpleAccent};
      case 'family': return {'name': 'عائلي', 'icon': Icons.family_restroom, 'color': Colors.tealAccent};
      case 'motorcycle': return {
        'name': isDelivery ? 'توصيل أغراض' : 'مشوار ماتور', 
        'icon': Icons.two_wheeler, 
        'color': Colors.orangeAccent
      };
      case 'standard':
      default: return {'name': 'تكسي', 'icon': Icons.local_taxi, 'color': _primaryColor};
    }
  }

  @override
  void initState() {
    super.initState();
    _adsPageController = PageController(viewportFraction: 0.9); // تهيئة متحكم الإعلانات
    _loadWalletBalance();
    _initUserAndListeners();
    _startPolling();
    _fetchAds(); // 🔥 جلب الإعلانات فور فتح التطبيق
  }

  // 🔥 دالة جلب الإعلانات من قاعدة البيانات
  Future<void> _fetchAds() async {
    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('ads')
          .select()
          .eq('is_active', true)
          .order('priority', ascending: false);

      if (mounted && response.isNotEmpty) {
        setState(() {
          _adsList = List<Map<String, dynamic>>.from(response);
        });
        _startAdsTimer();
      }
    } catch (e) {
      debugPrint("خطأ في جلب الإعلانات: $e");
    }
  }
// 🔥 دالة التحقق من وجود ممول عائلي للراكب
  Future<void> _checkFamilySponsor() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;

    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('family_links')
          .select('sponsor_id, sponsor:profiles!family_links_sponsor_id_fkey(balance)')
          .eq('member_id', userId)
          .eq('status', 'active')
          .maybeSingle();

      if (response != null && mounted) {
        setState(() {
          _hasFamilySponsor = true;
          _sponsorId = response['sponsor_id'];
          // جلب رصيد الممول
          _familyWalletBalance = (response['sponsor']['balance'] ?? 0).toDouble();
        });
      }
    } catch (e) {
      debugPrint("خطأ في التحقق من العائلة: $e");
    }
  }
  // 🔥 مؤقت تقليب الإعلانات التلقائي
  void _startAdsTimer() {
    _adsTimer?.cancel();
    if (_adsList.length > 1) {
      _adsTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
        if (_adsPageController.hasClients) {
          int nextIndex = (_currentAdIndex + 1) % _adsList.length;
          _adsPageController.animateToPage(
            nextIndex,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOutQuart,
          );
        }
      });
    }
  }

  Future<void> _startRecording(StateSetter setStateBottomSheet) async {
    try {
      final status = await Permission.microphone.request();
      if (status.isGranted) {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/voice_note_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(const RecordConfig(), path: path);
        setStateBottomSheet(() => _isRecording = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الرجاء إعطاء صلاحية المايكروفون للتسجيل 🎙️'), backgroundColor: Colors.orange)
        );
      }
    } catch (e) {
      debugPrint("خطأ في بدء التسجيل: $e");
    }
  }

  Future<void> _stopRecording(StateSetter setStateBottomSheet) async {
    try {
      if (await _audioRecorder.isRecording()) {
        final path = await _audioRecorder.stop();
        setStateBottomSheet(() {
          _isRecording = false;
          _recordedFilePath = path;
        });
      }
    } catch (e) {
      debugPrint("خطأ في إيقاف التسجيل: $e");
      setStateBottomSheet(() => _isRecording = false);
    }
  }

  Future<String?> _uploadVoiceNote(String userId) async {
    if (_recordedFilePath == null) return null;
    try {
      final file = File(_recordedFilePath!);
      final fileName = _recordedFilePath!.split('/').last;
      final path = '$userId/$fileName';
      
      final supabase = Supabase.instance.client;
      await supabase.storage.from('voice_notes').upload(path, file);
      return supabase.storage.from('voice_notes').getPublicUrl(path);
    } catch (e) {
      debugPrint("خطأ في رفع الصوت: $e");
      return null;
    }
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_currentRideId != null) {
        _checkRideStatus(_currentRideId!);
      }
    });
  }

  Future<void> _checkRideStatus(String rideId) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;

    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('rides')
          .select('status, price, driver_id, pickup_location, dropoff_location')
          .eq('id', rideId)
          .maybeSingle();

      if (response != null && mounted) {
        final status = response['status'];
        final price = response['price']?.toDouble();
        final pickup = response['pickup_location'] ?? '';
        final dropoff = response['dropoff_location'] ?? '';

        setState(() {
          _currentPickup = pickup;
          _currentDropoff = dropoff;
          _currentPrice = price ?? 0.0;
          _rideStatus = status;
        });

        if (status == 'price_proposed' && price != null && !_isWaitingForDriverPrice) {
          setState(() {
            _proposedPrice = price;
            _isWaitingForDriverPrice = true;
          });
        } else if (status == 'accepted' && _isWaitingForDriverPrice) {
          setState(() {
            _isWaitingForDriverPrice = false;
            _proposedPrice = null;
          });
          if (response['driver_id'] != null) {
            final driverData = await supabase
                .from('drivers')
                .select('id, full_name, phone_number, car_model, car_plate, car_color, car_image_url, rating, vehicle_class')
                .eq('id', response['driver_id'])
                .maybeSingle();
            if (mounted) {
              setState(() {
                _currentDriver = driverData;
                _currentRideId = rideId;
              });
              _showDriverInfoBottomSheet();
              _subscribeToDriverLocation(rideId);
              if (_driverPosition != null) {
                _fetchRoute(_driverPosition!, _currentPosition);
                _calculateDistanceAndTime(_driverPosition!, _currentPosition);
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("🚕 تم قبول رحلتك! الكابتن في الطريق"), backgroundColor: Colors.green),
              );
            }
          }
        } else if (status == 'completed') {
          if (!_isRatingSubmitted) {
            _showRatingDialog();
          }
        } else if (status == 'cancelled') {
          setState(() {
            _currentRideId = null;
            _currentDriver = null;
            _driverPosition = null;
            _routePoints = [];
            _proposedPrice = null;
            _isWaitingForDriverPrice = false;
            _currentPickup = '';
            _currentDropoff = '';
            _currentPrice = 0.0;
            _rideStatus = '';
          });
          _pollingTimer?.cancel();
          _loadWalletBalance();
        }
      }
    } catch (e) {
      debugPrint("خطأ في فحص حالة الرحلة: $e");
    }
  }

  void _setupRideListener() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;
    final supabase = Supabase.instance.client;
    _rideChannel = supabase.channel('rides_channel_$userId');
    _rideChannel!
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'rides',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'passenger_id', value: userId),
          callback: (payload) async {
            final newStatus = payload.newRecord['status'];
            final rideId = payload.newRecord['id'].toString();
            final newPrice = payload.newRecord['price']?.toDouble();
            final pickup = payload.newRecord['pickup_location'] ?? '';
            final dropoff = payload.newRecord['dropoff_location'] ?? '';

            setState(() {
              _currentPickup = pickup;
              _currentDropoff = dropoff;
              _currentPrice = newPrice ?? 0.0;
              _rideStatus = newStatus;
            });

            if (newStatus == 'price_proposed' && newPrice != null) {
              if (mounted) {
                setState(() {
                  _proposedPrice = newPrice;
                  _isWaitingForDriverPrice = true;
                  _currentRideId = rideId;
                });
              }
            } else if (newStatus == 'accepted') {
              if (mounted) {
                final driverId = payload.newRecord['driver_id'];
                if (driverId != null) {
                  final driverData = await supabase
                      .from('drivers')
                      .select('id, full_name, phone_number, car_model, car_plate, car_color, car_image_url, rating, vehicle_class')
                      .eq('id', driverId)
                      .maybeSingle();
                  if (mounted) {
                    setState(() {
                      _currentRideId = rideId;
                      _currentDriver = driverData;
                      _isWaitingForDriverPrice = false;
                      _proposedPrice = null;
                    });
                    _showDriverInfoBottomSheet();
                    _subscribeToDriverLocation(rideId);
                    if (_driverPosition != null) {
                      _fetchRoute(_driverPosition!, _currentPosition);
                      _calculateDistanceAndTime(_driverPosition!, _currentPosition);
                    }
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("🚕 تم قبول رحلتك! الكابتن في الطريق"), backgroundColor: Colors.green));
                  }
                }
              }
            } else if (newStatus == 'completed') {
              if (mounted && !_isRatingSubmitted) {
                _showRatingDialog();
              }
            } else if (newStatus == 'cancelled') {
              if (mounted) {
                setState(() {
                  _currentRideId = null;
                  _currentDriver = null;
                  _driverPosition = null;
                  _routePoints = [];
                  _proposedPrice = null;
                  _isWaitingForDriverPrice = false;
                  _currentPickup = '';
                  _currentDropoff = '';
                  _currentPrice = 0.0;
                  _rideStatus = '';
                });
                _driverLocationChannel?.unsubscribe();
                _pollingTimer?.cancel();
                _loadWalletBalance();
              }
            }
          },
        )
        .subscribe();
  }

  Future<void> _searchLocation(String query) async {
    if (query.length < 3) {
      setState(() => _searchResults = []);
      return;
    }
    try {
      final url = 'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=5&addressdetails=1&countrycodes=SY';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() => _searchResults = data);
      }
    } catch (e) {
      debugPrint("خطأ في البحث: $e");
    }
  }

  Future<void> _fetchRoute(LatLng start, LatLng end) async {
    if (start == end) return;
    setState(() => _isLoadingRoute = true);
    try {
      final url = 'https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
          final points = coordinates.map<LatLng>((coord) => LatLng(coord[1], coord[0])).toList();
          setState(() => _routePoints = points);
        }
      }
    } catch (e) {
      debugPrint("خطأ في جلب المسار: $e");
    } finally {
      setState(() => _isLoadingRoute = false);
    }
  }

  void _calculateDistanceAndTime(LatLng driverPos, LatLng passengerPos) {
    final distance = Geolocator.distanceBetween(
      driverPos.latitude,
      driverPos.longitude,
      passengerPos.latitude,
      passengerPos.longitude,
    );
    _distanceToDriver = distance / 1000;
    final timeInMinutes = (_distanceToDriver / 30) * 60;
    if (timeInMinutes < 1) {
      _estimatedTime = 'أقل من دقيقة';
    } else if (timeInMinutes < 60) {
      _estimatedTime = '${timeInMinutes.round()} دقيقة';
    } else {
      _estimatedTime = '${(timeInMinutes / 60).round()} ساعة';
    }
  }

  Future<void> _loadWalletBalance() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId != null) {
      try {
        final profile = await Supabase.instance.client.from('profiles').select('balance').eq('id', userId).maybeSingle();
        if (mounted) {
          setState(() => _walletBalance = (profile?['balance'] ?? 0).toDouble());
        }
      } catch (e) {
        debugPrint("خطأ في جلب الرصيد: $e");
      }
    }
  }

  void _openWalletScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const WalletScreen()),
    ).then((_) => _loadWalletBalance());
  }

  Future<void> _initUserAndListeners() async {
    await _getCurrentLocation();
    await _fetchNearbyDrivers();
    await _checkActiveRide();
    await _checkFamilySponsor(); // 👈 ضفناها هنا
    _setupRideListener();
  }

  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) await Geolocator.requestPermission();
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
        if (mounted) {
          setState(() {
            _currentPosition = LatLng(position.latitude, position.longitude);
            _isLoadingLocation = false;
          });
          _mapController.move(_currentPosition, 15.0);
        }
      } else {
        if (mounted) setState(() => _isLoadingLocation = false);
      }
    } catch (e) {
      debugPrint("خطأ في الموقع: $e");
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _fetchNearbyDrivers() async {
    try {
      final supabase = Supabase.instance.client;
      final response = await supabase.rpc('get_nearby_drivers', params: {
        'p_lat': _currentPosition.latitude,
        'p_lng': _currentPosition.longitude,
        'p_radius_meters': 5000,
      });
      if (mounted) setState(() => _nearbyDrivers = List<Map<String, dynamic>>.from(response));
    } catch (e) {
      debugPrint("خطأ في جلب السائقين: $e");
    }
  }

  Future<void> _checkActiveRide() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;
    final supabase = Supabase.instance.client;
    final response = await supabase
        .from('rides')
        .select('*, driver:drivers(id, full_name, phone_number, car_model, car_plate, car_color, car_image_url, rating, vehicle_class)')
        .eq('passenger_id', userId)
        .inFilter('status', ['pending', 'accepted', 'started', 'scheduled', 'price_proposed', 'completed'])
        .maybeSingle();

    if (response != null && mounted) {
      setState(() {
        _currentRideId = response['id'].toString();
        _proposedPrice = response['price']?.toDouble();
        _currentPickup = response['pickup_location'] ?? '';
        _currentDropoff = response['dropoff_location'] ?? '';
        _currentPrice = (response['price'] ?? 0).toDouble();
        _rideStatus = response['status'];
        if (response['driver'] != null) {
          _currentDriver = response['driver'] as Map<String, dynamic>;
          _driverPosition = LatLng(
            response['driver_current_lat'] ?? _currentPosition.latitude,
            response['driver_current_lng'] ?? _currentPosition.longitude,
          );
        }
        if (response['status'] == 'completed') {
          _isRatingSubmitted = true;
        }
      });
      if (_currentDriver != null && _currentRideId != null) {
        _subscribeToDriverLocation(_currentRideId!);
        if (_driverPosition != null) {
          _fetchRoute(_driverPosition!, _currentPosition);
          _calculateDistanceAndTime(_driverPosition!, _currentPosition);
        }
      }
      if (response != null && response['status'] == 'completed' && !_isRatingSubmitted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showRatingDialog();
        });
      }
    }
  }

  Future<void> _requestRide(String pickup, String dropoff) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("الرجاء تسجيل الدخول أولاً")));
      return;
    }
    
    setState(() => _isProcessingPayment = true);
    
    try {
      String? voiceNoteUrl;
      
      if (_recordedFilePath != null) {
        voiceNoteUrl = await _uploadVoiceNote(userId);
      }

      final supabase = Supabase.instance.client;
      Map<String, dynamic> rideData = {
        'passenger_id': userId,
        'pickup_location': pickup,
        'dropoff_location': dropoff,
        'pickup_lat': _currentPosition.latitude,
        'pickup_lng': _currentPosition.longitude,
        'dropoff_lat': 0.0,
        'dropoff_lng': 0.0,
        'price': null,
        'status': 'pending',
        'is_shared': _isShared,
        'shared_seats': _sharedSeats,
        'payment_method': _paymentMethod,
        'requested_class': _selectedVehicleClass,
        'notes': _notesController.text.trim(),
        'voice_note_url': voiceNoteUrl, 
      };

      final response = await supabase.from('rides').insert(rideData).select().single();

      if (mounted) {
        setState(() {
          _currentRideId = response['id'].toString();
          _recordedFilePath = null; 
        });
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('تم إرسال طلب لسيارة ($_selectedVehicleClass)، بانتظار عرض السعر'), backgroundColor: _primaryColor),
        );
        _startPolling();
      }
    } catch (e) {
      debugPrint("خطأ في طلب الرحلة: $e");
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("حدث خطأ: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isProcessingPayment = false);
    }
  }

  Future<void> _acceptPrice(String rideId, double price, [String? transactionId]) async {
    try {
      final supabase = Supabase.instance.client;
      Map<String, dynamic> updates = {
        'status': 'accepted',
        'price': price,
      };
      if (transactionId != null && transactionId.isNotEmpty) {
        updates['transaction_id'] = transactionId;
      }

      await supabase.from('rides').update(updates).eq('id', rideId);
      if (mounted) {
        setState(() {
          _isWaitingForDriverPrice = false;
          _proposedPrice = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم قبول السعر وتأكيد الرحلة!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _cancelActiveRide() async {
    if (_currentRideId == null) return;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xff0F172A),
        title: const Text('إلغاء الطلب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد أنك تريد إلغاء الرحلة؟', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تراجع', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، أوقف الطلب', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await Supabase.instance.client.from('rides').update({
          'status': 'cancelled',
          'cancelled_by': 'passenger',
        }).eq('id', _currentRideId!);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إلغاء الرحلة بنجاح'), backgroundColor: Colors.orange));
        }
      } catch (e) {
        debugPrint("خطأ في إلغاء الرحلة: $e");
      }
    }
  }

  Future<void> _callDriver(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح تطبيق الاتصال 📞', style: TextStyle(color: Colors.white)), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _rejectPrice(String rideId) async {
    try {
      final supabase = Supabase.instance.client;
      await supabase.from('rides').update({
        'status': 'cancelled',
        'cancelled_by': 'passenger',
      }).eq('id', rideId);
      if (mounted) {
        setState(() {
          _currentRideId = null;
          _proposedPrice = null;
          _isWaitingForDriverPrice = false;
          _currentPickup = '';
          _currentDropoff = '';
          _currentPrice = 0.0;
          _rideStatus = '';
        });
        _pollingTimer?.cancel();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم رفض السعر وإلغاء الطلب')));
      }
    } catch (e) {
      debugPrint("خطأ في رفض السعر: $e");
    }
  }

  Future<void> _showRatingDialog() async {
    if (_isRatingSubmitted || _currentDriver == null) {
      setState(() {
        _currentRideId = null;
        _currentDriver = null;
        _driverPosition = null;
        _routePoints = [];
        _currentPickup = '';
        _currentDropoff = '';
        _currentPrice = 0.0;
        _rideStatus = '';
      });
      _pollingTimer?.cancel();
      return;
    }
    setState(() => _isRatingSubmitted = true);

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      isDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xff090D1A),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(Icons.star_rate, color: Color(0xFF00E5FF), size: 50),
              const SizedBox(height: 16),
              Text(
                'قيم تجربتك مع ${_currentDriver?['full_name'] ?? 'الكابتن'}',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    onPressed: () {
                      setStateDialog(() {
                        _driverRating = index + 1;
                      });
                    },
                    icon: Icon(
                      index < _driverRating ? Icons.star : Icons.star_border,
                      color: const Color(0xFF00E5FF),
                      size: 40,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _ratingCommentController,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'أضف تعليقاً (اختياري)',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xff1E293B),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _submitRating();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _driverRating > 0 ? Colors.green : Colors.grey,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('إرسال التقييم', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        setState(() => _isRatingSubmitted = false);
                        setState(() {
                          _currentRideId = null;
                          _currentDriver = null;
                          _driverPosition = null;
                          _routePoints = [];
                          _currentPickup = '';
                          _currentDropoff = '';
                          _currentPrice = 0.0;
                          _rideStatus = '';
                        });
                        _pollingTimer?.cancel();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent.withValues(alpha: 0.7),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('تخطي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitRating() async {
    if (_driverRating == 0 || _currentDriver == null || _currentRideId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار تقييم قبل الإرسال'), backgroundColor: Colors.orange),
      );
      return;
    }

    try {
      final supabase = Supabase.instance.client;
      final prefs = await SharedPreferences.getInstance();
      final passengerId = prefs.getString('user_id');

      await supabase.from('reviews').insert({
        'ride_id': _currentRideId,
        'driver_id': _currentDriver!['id'],
        'passenger_id': passengerId,
        'rating': _driverRating,
        'comment': _ratingCommentController.text.trim(),
      });

      final ratings = await supabase
          .from('reviews')
          .select('rating')
          .eq('driver_id', _currentDriver!['id']);

      double avgRating = 0;
      if (ratings.isNotEmpty) {
        double sum = 0;
        for (var r in ratings) {
          sum += (r['rating'] as num).toDouble();
        }
        avgRating = sum / ratings.length;
      }

      await supabase
          .from('drivers')
          .update({'rating': avgRating})
          .eq('id', _currentDriver!['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('شكراً لتقييمك! نتمنى لك رحلة سعيدة 🌟'), backgroundColor: Colors.green),
        );
        setState(() {
          _isRatingSubmitted = true;
          _driverRating = 0;
          _ratingCommentController.clear();
          _currentRideId = null;
          _currentDriver = null;
          _driverPosition = null;
          _routePoints = [];
          _currentPickup = '';
          _currentDropoff = '';
          _currentPrice = 0.0;
          _rideStatus = '';
        });
        _pollingTimer?.cancel();
      }
    } catch (e) {
      debugPrint("خطأ في إرسال التقييم: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء إرسال التقييم: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<Map<String, dynamic>?> _fetchDriverData() async {
    if (_currentRideId == null) return null;

    try {
      final supabase = Supabase.instance.client;

      final rideResponse = await supabase
          .from('rides')
          .select('driver_id, status')
          .eq('id', _currentRideId!)
          .maybeSingle();

      if (rideResponse == null || rideResponse['driver_id'] == null) return null;

      final driverId = rideResponse['driver_id'] as String;
      if (driverId.isEmpty) return null;

      final driverData = await supabase
          .from('drivers')
          .select('id, full_name, phone_number, car_model, car_plate, car_color, car_image_url, rating, vehicle_class')
          .eq('id', driverId)
          .maybeSingle();

      if (driverData == null) {
        return {'id': driverId, 'full_name': 'الكابتن'};
      }

      if (mounted) {
        setState(() {
          _currentDriver = driverData;
        });
      }
      return driverData;
    } catch (e) {
      debugPrint("❌ خطأ في جلب بيانات السائق: $e");
      return null;
    }
  }

  void _openChatInternal(String driverId, String driverName) {
    if (_currentRideId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد رحلة نشطة'), backgroundColor: Colors.orange),
      );
      return;
    }

    final prefs = SharedPreferences.getInstance();
    prefs.then((prefs) {
      final currentUserId = prefs.getString('user_id');
      if (currentUserId == driverId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لا يمكنك الدردشة مع نفسك'), backgroundColor: Colors.red),
        );
        return;
      }
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          rideId: _currentRideId!,
          otherUserId: driverId,
          otherUserName: driverName,
        ),
      ),
    );
  }

  void _openChat() async {
    if (_currentRideId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد رحلة نشطة'), backgroundColor: Colors.orange),
      );
      return;
    }

    if (_currentDriver != null) {
      final driverId = _currentDriver!['id'] as String?;
      final driverName = _currentDriver!['full_name'] ?? 'الكابتن';
      if (driverId != null && driverId.isNotEmpty) {
        _openChatInternal(driverId, driverName);
        return;
      }
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: _primaryColor),
            const SizedBox(height: 16),
            const Text('جاري تحميل بيانات السائق...', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );

    final driverData = await _fetchDriverData();
    if (context.mounted) Navigator.pop(context);

    if (driverData != null) {
      final driverId = driverData['id'] as String?;
      final driverName = driverData['full_name'] ?? 'الكابتن';
      if (driverId != null && driverId.isNotEmpty) {
        _openChatInternal(driverId, driverName);
        return;
      }
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('تعذر العثور على بيانات السائق. تأكد من قبول الرحلة.'),
          backgroundColor: Colors.red,
          action: SnackBarAction(
            label: 'إعادة المحاولة',
            onPressed: _openChat,
            textColor: Colors.white,
          ),
        ),
      );
    }
  }

  Future<void> _showDriverInfoBottomSheet() async {
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: const Color(0xff090D1A), borderRadius: const BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundImage: _currentDriver?['car_image_url'] != null
                      ? NetworkImage(_currentDriver!['car_image_url'])
                      : null,
                  child: const Icon(Icons.directions_car, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_currentDriver?['full_name'] ?? 'الكابتن', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                      Text("${_currentDriver?['car_model']} - ${_currentDriver?['car_plate']}", style: const TextStyle(color: Colors.white70)),
                      if (_currentDriver?['car_color'] != null)
                        Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: _getColorFromName(_currentDriver!['car_color']),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white24),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(_currentDriver!['car_color'] ?? '', style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      if (_currentDriver?['phone_number'] != null)
                        Row(
                          children: [
                            const Icon(Icons.phone, color: Color(0xFF00E5FF), size: 16),
                            const SizedBox(width: 4),
                            Text(_currentDriver!['phone_number'], style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      Row(children: [const Icon(Icons.star, color: Colors.amber, size: 16), Text(" ${_currentDriver?['rating'] ?? 4.5}", style: const TextStyle(color: Colors.white70))]),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _openChat();
                },
                icon: const Icon(Icons.chat, color: Colors.black),
                label: const Text('الدردشة مع الكابتن', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E5FF),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _subscribeToDriverLocation(String rideId) {
    final supabase = Supabase.instance.client;
    _driverLocationChannel = supabase.channel('driver_location_$rideId');
    _driverLocationChannel!
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'driver_locations',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'ride_id', value: rideId),
          callback: (payload) {
            final lat = payload.newRecord['lat'];
            final lng = payload.newRecord['lng'];
            if (lat != null && lng != null && mounted) {
              setState(() {
                _driverPosition = LatLng(lat.toDouble(), lng.toDouble());
              });
              _mapController.move(_driverPosition!, 15.0);
              if (_driverPosition != null) {
                _fetchRoute(_driverPosition!, _currentPosition);
                _calculateDistanceAndTime(_driverPosition!, _currentPosition);
              }
            }
          },
        )
        .subscribe();
  }

  Widget _buildGlassContainer({required Widget child, double radius = 24, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xff090D1A).withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildActionIcon(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), shape: BoxShape.circle),
            child: Icon(icon, color: _primaryColor, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _toggleMapMode() => setState(() => _isDarkMode = !_isDarkMode);

  // 🔥 ودجت الإعلانات المدمج (Carousel)
  Widget _buildAdsCarousel() {
    // نخفي الإعلان لو مافي إعلانات، أو لو في رحلة شغالة حالياً، أو شاشة سعر مفتوحة
    if (_adsList.isEmpty || _currentRideId != null || _isWaitingForDriverPrice) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 120, // ارتفاع الإعلان
      child: PageView.builder(
        controller: _adsPageController,
        onPageChanged: (index) => setState(() => _currentAdIndex = index),
        itemCount: _adsList.length,
        itemBuilder: (context, index) {
          final ad = _adsList[index];
          return GestureDetector(
            onTap: () async {
              if (ad['target_url'] != null && ad['target_url'].toString().isNotEmpty) {
                final Uri url = Uri.parse(ad['target_url']);
                if (await canLaunchUrl(url)) await launchUrl(url);
              }
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5))
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      ad['image_url'],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: const Color(0xff1E293B)),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 12, left: 12, right: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ad['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                          if (ad['description'] != null)
                            Text(ad['description'], style: const TextStyle(color: Colors.white70, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInstantPriceProposalCard() {
    return _buildGlassContainer(
      padding: const EdgeInsets.all(20),
      radius: 28,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.auto_awesome, color: _primaryColor, size: 20),
              const SizedBox(width: 8),
              const Text('وصلك عرض سعر جديد من الكابتن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          Text('${_proposedPrice!.toStringAsFixed(0)} ل.س', style: TextStyle(color: _primaryColor, fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: 1)),
          const SizedBox(height: 15),

          if (_paymentMethod == 'wallet') ...[
            TextField(
              controller: _transactionController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: "أدخل رقم عملية شام كاش للتأكيد",
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                prefixIcon: const Icon(Icons.receipt_long, color: Colors.greenAccent, size: 18),
                filled: true,
                fillColor: const Color(0xff1E293B),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 15),
          ],

          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
             onPressed: _isProcessingPayment ? null : () async {
                    String txId = '';
                    
                    // إذا كان الدفع عبر المحفظة الشخصية أو العائلية
                    if (_paymentMethod == 'wallet' || _paymentMethod == 'family_wallet') {
                      txId = _transactionController.text.trim();
                      if (txId.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("الرجاء إدخال رقم العملية أولاً")));
                        return;
                      }

                      // التحقق من الرصيد حسب طريقة الدفع
                      if (_paymentMethod == 'wallet' && _walletBalance < _proposedPrice!) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("رصيدك الشخصي لا يكفي ❌"), backgroundColor: Colors.redAccent));
                        return;
                      } else if (_paymentMethod == 'family_wallet' && _familyWalletBalance < _proposedPrice!) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("رصيد العائلة لا يكفي ❌"), backgroundColor: Colors.redAccent));
                        return;
                      }

                      setState(() => _isProcessingPayment = true);
                      
                      // التحقق من عملية شام كاش (إن وجدت)
                      final check = await ChamCashService.verifyTransaction(transactionId: txId, expectedAmount: _proposedPrice!);
                      if (!check['success']) {
                        setState(() => _isProcessingPayment = false);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(check['message']), backgroundColor: Colors.redAccent));
                        return;
                      }

                      final prefs = await SharedPreferences.getInstance();
                      final userId = prefs.getString('user_id');
                      
                      // 🔥 الخصم من المحفظة الصحيحة
                      if (userId != null) {
                        if (_paymentMethod == 'wallet') {
                          final newBalance = _walletBalance - _proposedPrice!;
                          await Supabase.instance.client.from('profiles').update({'balance': newBalance}).eq('id', userId);
                        } else if (_paymentMethod == 'family_wallet' && _sponsorId != null) {
                          final newBalance = _familyWalletBalance - _proposedPrice!;
                          await Supabase.instance.client.from('profiles').update({'balance': newBalance}).eq('id', _sponsorId!);
                        }
                      }
                    }
                    
                    await _acceptPrice(_currentRideId!, _proposedPrice!, txId);
                    setState(() => _isProcessingPayment = false);
                  },
                  child: _isProcessingPayment
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('موافق وتأكيد الحجز', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  onPressed: () => _rejectPrice(_currentRideId!),
                  child: const Text('رفض وإلغاء', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleClassCard(String value, String title, String subtitle, IconData icon, StateSetter setStateBottomSheet) {
    bool isSelected = _selectedVehicleClass == value;
    return GestureDetector(
      onTap: () {
        setStateBottomSheet(() {
          _selectedVehicleClass = value;
        });
      },
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? _primaryColor.withValues(alpha: 0.15) : const Color(0xff1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _primaryColor : Colors.white12,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? _primaryColor : Colors.white54, size: 36),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: isSelected ? _primaryColor : Colors.white38,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ).animate(target: isSelected ? 1 : 0).scaleXY(end: 1.05, duration: 200.ms),
    );
  }

  void _showSearchRideSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateBottomSheet) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20, left: 20, right: 20,
          ),
          decoration: const BoxDecoration(
            color: Color(0xff090D1A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 20),

                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setStateBottomSheet(() {
                            _isDeliveryMode = false;
                            _selectedVehicleClass = 'standard';
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !_isDeliveryMode ? _primaryColor : Colors.transparent,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.directions_car, color: !_isDeliveryMode ? Colors.black : Colors.white54, size: 20),
                                const SizedBox(width: 8),
                                Text("مشوار ركاب", style: TextStyle(color: !_isDeliveryMode ? Colors.black : Colors.white54, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setStateBottomSheet(() {
                            _isDeliveryMode = true;
                            _selectedVehicleClass = 'motorcycle'; 
                            _pickupController.clear(); 
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _isDeliveryMode ? Colors.amber : Colors.transparent,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shopping_bag, color: _isDeliveryMode ? Colors.black : Colors.white54, size: 20),
                                const SizedBox(width: 8),
                                Text("جيبلي غرض", style: TextStyle(color: _isDeliveryMode ? Colors.black : Colors.white54, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                TextField(
                  controller: _pickupController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: _isDeliveryMode ? "من وين نجيب الغرض؟ (اتركه فارغ إذا شراء من أي مكان)" : "من وين طالع؟",
                    prefixIcon: Icon(_isDeliveryMode ? Icons.storefront : Icons.my_location, color: _isDeliveryMode ? Colors.amber : _primaryColor),
                  ),
                  onChanged: (value) {
                    _searchLocation(value);
                    setStateBottomSheet(() {});
                  },
                ),
                if (_searchResults.isNotEmpty && _pickupController.text.isNotEmpty)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 150),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      itemBuilder: (context, index) {
                        final item = _searchResults[index];
                        final displayName = item['display_name'] ?? 'موقع غير معروف';
                        return Material(
                          color: Colors.transparent,
                          child: ListTile(
                            title: Text(displayName, style: const TextStyle(color: Colors.white, fontSize: 14)),
                            onTap: () {
                              setStateBottomSheet(() {
                                _pickupController.text = displayName;
                                _searchResults = [];
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                TextField(
                  controller: _dropoffController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: _isDeliveryMode ? "وين نسلمك الأغراض؟ (موقعك)" : "لوين واصل؟",
                    prefixIcon: const Icon(Icons.flag, color: Colors.redAccent),
                  ),
                  onChanged: (value) {
                    _searchLocation(value);
                    setStateBottomSheet(() {});
                  },
                ),
                if (_searchResults.isNotEmpty && _dropoffController.text.isNotEmpty)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 150),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      itemBuilder: (context, index) {
                        final item = _searchResults[index];
                        final displayName = item['display_name'] ?? 'موقع غير معروف';
                        return Material(
                          color: Colors.transparent,
                          child: ListTile(
                            title: Text(displayName, style: const TextStyle(color: Colors.white, fontSize: 14)),
                            onTap: () {
                              setStateBottomSheet(() {
                                _dropoffController.text = displayName;
                                _searchResults = [];
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ),
                
                const SizedBox(height: 24),
                
                const Text("اختر فئة الرحلة:", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
               const SizedBox(height: 12),
                SizedBox(
                  height: 145, 
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      // 👤 إذا كان الوضع "مشوار ركاب" نسيّر الدباب كمركبة نقل سريعة وبأقل سعر
                      if (!_isDeliveryMode) ...[
                        _buildVehicleClassCard('standard', 'تكسي عادي', 'أوفر خيار ويومي', Icons.local_taxi, setStateBottomSheet),
                        _buildVehicleClassCard('vip', 'سيارة VIP', 'راحة وفخامة سينمائية', Icons.directions_car, setStateBottomSheet),
                        _buildVehicleClassCard('family', 'سيارة عائلية', 'تتسع لـ 7 ركاب', Icons.airport_shuttle, setStateBottomSheet),
                        _buildVehicleClassCard('motorcycle', 'مشوار دباب', 'تجاوز الزحمة فوراً', Icons.two_wheeler, setStateBottomSheet),
                      ] 
                      // 📦 إذا كان الوضع "جيبلي غرض" نغير الفئات لتناسب الشحن والتوصيل
                      else ...[
                        _buildVehicleClassCard('motorcycle', 'توصيل ماتور', 'أسرع خيار للأغراض خفيفة الوزن', Icons.two_wheeler, setStateBottomSheet),
                        _buildVehicleClassCard('standard', 'توصيل تكسي', 'للأغراض الكبيرة والوزن الثقيل', Icons.local_taxi, setStateBottomSheet),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _notesController,
                        style: const TextStyle(color: Colors.white),
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: _isDeliveryMode ? "اكتب الأغراض أو سجلها بصوتك 🎙️..." : "تفاصيل إضافية (اختياري)...",
                          hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                          border: InputBorder.none,
                        ),
                      ),
                      const Divider(color: Colors.white12),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اضغط مطولاً على المايكروفون للتسجيل 🎙️')));
                            },
                            onLongPress: () async => await _startRecording(setStateBottomSheet),
                            onLongPressEnd: (_) async => await _stopRecording(setStateBottomSheet),
                            onLongPressCancel: () async => await _stopRecording(setStateBottomSheet),
                            child: CircleAvatar(
                              radius: 22,
                              backgroundColor: _isRecording ? Colors.redAccent : (_isDeliveryMode ? Colors.amber : _primaryColor).withValues(alpha: 0.2),
                              child: Icon(Icons.mic, color: _isRecording ? Colors.white : (_isDeliveryMode ? Colors.amber : _primaryColor)),
                            ).animate(target: _isRecording ? 1 : 0).scaleXY(end: 1.2, duration: 200.ms),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _isRecording
                                ? const Text("جاري التسجيل... أفلت للإيقاف", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))
                                : (_recordedFilePath != null
                                    ? const Text("✅ تم إرفاق تسجيل صوتي", style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold))
                                    : const Text("اضغط مطولاً لتسجيل طلبك بالصوت", style: TextStyle(color: Colors.white54, fontSize: 12))),
                          ),
                          if (!_isRecording && _recordedFilePath != null)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => setStateBottomSheet(() => _recordedFilePath = null),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
               // 🔥 خيارات الدفع الذكية
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _buildPaymentOption('wallet', 'محفظتي', Icons.account_balance_wallet, setStateBottomSheet),
                      if (_hasFamilySponsor)
                        _buildPaymentOption('family_wallet', 'محفظة العائلة', Icons.family_restroom, setStateBottomSheet),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),
                
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isDeliveryMode ? Colors.amber : _primaryColor, 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                    ),
                    onPressed: _isProcessingPayment ? null : () {
                      String finalPickup = _pickupController.text.trim();
                      
                      if (_isDeliveryMode && finalPickup.isEmpty) {
                        finalPickup = "طلب شراء أغراض (حسب الملاحظات المكتوبة)";
                      }

                      if (!_isDeliveryMode && finalPickup.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("يرجى تحديد مكان الانطلاق")));
                        return;
                      }
                      if (_dropoffController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("يرجى تحديد مكان الوصول")));
                        return;
                      }

                      if (_isDeliveryMode && _notesController.text.trim().isEmpty && _recordedFilePath == null) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("أرجوك اكتب الأغراض اللي بدك نشتريها أو سجلها بصوتك 🙏"), backgroundColor: Colors.orange));
                        return;
                      }

                      _requestRide(finalPickup, _dropoffController.text);
                      Navigator.pop(context);
                    },
                    child: _isProcessingPayment 
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5))
                        : Text(
                            _isDeliveryMode ? "إرسال الطلب للكابتن 📦" : "اطلب الكابتن الآن 🚀", 
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String method, String label, IconData icon, StateSetter setStateBottomSheet) {
    final isSelected = _paymentMethod == method;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: isSelected ? _primaryColor.withValues(alpha: 0.2) : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isSelected ? _primaryColor : Colors.white24),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: isSelected ? _primaryColor : Colors.white70, size: 20),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(color: isSelected ? _primaryColor : Colors.white70, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  void _showSharedOptions() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xff0F172A),
          title: const Text("رحلة مشاركة", style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("حدد عدد الأشخاص الذين تريد حجز مقاعد لهم:", style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 35), onPressed: () => setDialogState(() { if (_sharedSeats > 1) _sharedSeats--; })),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text("$_sharedSeats", style: const TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold))),
                  IconButton(icon: const Icon(Icons.add_circle_outline, color: Colors.greenAccent, size: 35), onPressed: () => setDialogState(() { if (_sharedSeats < 4) _sharedSeats++; })),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: _primaryColor), onPressed: () { setState(() => _isShared = true); Navigator.pop(ctx); }, child: const Text("تأكيد", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tileLayer = _isDarkMode
        ? 'https://{s}.basemaps.cartocdn.com/rastertiles/dark_all/{z}/{x}/{y}{r}.png'
        : 'https://{s}.basemaps.cartocdn.com/rastertiles/light_all/{z}/{x}/{y}{r}.png';

    Widget rideDetailsCard() {
      if (_currentRideId == null) return const SizedBox.shrink();

      final driverName = _currentDriver?['full_name'] ?? 'الكابتن';
      final driverPhone = _currentDriver?['phone_number'] ?? '';
      final carModel = _currentDriver?['car_model'] ?? '';
      final carPlate = _currentDriver?['car_plate'] ?? '';
      final carColor = _currentDriver?['car_color'] ?? '';
      final carImage = _currentDriver?['car_image_url'];
      final rating = _currentDriver?['rating'] ?? 4.5;
      
      final classType = _currentDriver?['vehicle_class'] ?? 'standard';
      final classDetails = _getClassDetails(classType);

      String statusText = '';
      Color statusColor = Colors.white;
      if (_rideStatus == 'accepted') {
         statusText = '🟡 الكابتن في الطريق إليك';
         statusColor = Colors.amber;
      } else if (_rideStatus == 'started') {
         statusText = '🟢 الرحلة بدأت، طريق السلامة!';
         statusColor = Colors.greenAccent;
      }

      return _buildGlassContainer(
        padding: const EdgeInsets.all(16),
        radius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (statusText.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Center(
                  child: Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ).animate().fade().scale(),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xff1E293B),
                        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
                      ),
                      child: carImage != null
                          ? ClipOval(
                              child: Image.network(
                                carImage,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => const Icon(Icons.directions_car, color: Colors.white54, size: 30),
                              ),
                            )
                          : const Icon(Icons.directions_car, color: Colors.white54, size: 30),
                    ),
                    Positioned(
                      bottom: -4, right: -4,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: classDetails['color'],
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xff090D1A), width: 2),
                        ),
                        child: Icon(classDetails['icon'], color: Colors.black, size: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driverName,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      if (carModel.isNotEmpty)
                        Text(
                          '$carModel • $carPlate',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      if (carColor.isNotEmpty)
                        Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: _getColorFromName(carColor),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white24),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              carColor,
                              style: const TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              children: [
                                const Icon(Icons.star, color: Colors.amber, size: 12),
                                Text(' $rating', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (_rideStatus != 'completed' && _rideStatus != 'cancelled' && _rideStatus.isNotEmpty)
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _openChat,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: _primaryColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                          child: Icon(Icons.chat, color: _primaryColor, size: 18),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (driverPhone.isNotEmpty)
                        GestureDetector(
                          onTap: () async {
                            final Uri launchUri = Uri(scheme: 'tel', path: driverPhone);
                            if (await canLaunchUrl(launchUri)) {
                              await launchUrl(launchUri);
                            } else {
                              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح تطبيق الاتصال')));
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Colors.greenAccent.withValues(alpha: 0.1), shape: BoxShape.circle),
                            child: const Icon(Icons.phone, color: Colors.greenAccent, size: 18),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: Colors.white12, height: 1)),
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.redAccent, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'من: $_currentPickup',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.flag, color: Colors.greenAccent, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'إلى: $_currentDropoff',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '💰 ${_currentPrice.toStringAsFixed(0)} ل.س',
                  style: TextStyle(color: _primaryColor, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                if (_driverPosition != null && _rideStatus != 'completed' && _rideStatus != 'cancelled')
                  Text(
                    '🚗 $_estimatedTime',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
              ],
            ),
            if (_driverPosition != null && _rideStatus != 'completed' && _rideStatus != 'cancelled')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '📍 الكابتن على بعد ${_distanceToDriver.toStringAsFixed(1)} كم',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
              
            if (_rideStatus == 'accepted' || _rideStatus == 'started')
              Container(
                margin: const EdgeInsets.only(top: 16),
                width: double.infinity,
                child: TextButton(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: const Color(0xff0F172A),
                        title: const Text('إلغاء الطلب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        content: const Text('هل أنت متأكد أنك تريد إلغاء الرحلة؟', style: TextStyle(color: Colors.white70)),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تراجع', style: TextStyle(color: Colors.white54))),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('نعم، أوقف الطلب', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && _currentRideId != null) {
                      try {
                        await Supabase.instance.client.from('rides').update({
                          'status': 'cancelled',
                          'cancelled_by': 'passenger',
                        }).eq('id', _currentRideId!);
                      } catch (e) {
                        debugPrint("خطأ في إلغاء الرحلة: $e");
                      }
                    }
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('إلغاء الرحلة ❌', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      drawer: const AppDrawer(),
      backgroundColor: const Color(0xff050914),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: _currentPosition, initialZoom: 14.5),
            children: [
              TileLayer(urlTemplate: tileLayer, subdomains: const ['a', 'b', 'c', 'd']),
              MarkerLayer(
                markers: _nearbyDrivers.map((driver) {
                  return Marker(
                    point: LatLng(driver['lat'], driver['lng']),
                    child: const Icon(Icons.directions_car, color: Colors.blue, size: 30),
                  );
                }).toList(),
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentPosition,
                    width: 60,
                    height: 60,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _primaryColor.withValues(alpha: 0.2),
                        border: Border.all(color: _primaryColor, width: 2),
                      ),
                      child: Icon(Icons.person_pin_circle, color: _primaryColor, size: 28),
                    ),
                  ),
                ],
              ),
              if (_driverPosition != null && _rideStatus != 'completed' && _rideStatus != 'cancelled')
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _driverPosition!,
                      width: 50,
                      height: 50,
                      child: const Icon(Icons.local_taxi, color: Colors.green, size: 40).animate(onPlay: (c) => c.repeat()).shimmer(duration: 2000.ms),
                    ),
                  ],
                ),
              if (_routePoints.isNotEmpty && _rideStatus != 'completed' && _rideStatus != 'cancelled')
                PolylineLayer(
                  polylines: [
                    Polyline(points: _routePoints, color: _primaryColor, strokeWidth: 4),
                  ],
                ),
              if (_isLoadingRoute)
                Center(child: Container(padding: const EdgeInsets.all(8), color: Colors.black54, child: CircularProgressIndicator(color: _primaryColor))),
            ],
          ),
          if (_isLoadingLocation) Center(child: CircularProgressIndicator(color: _primaryColor)),
          Positioned(
            top: 0, left: 0, right: 0, height: 120,
            child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent]))),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 20, right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () => _scaffoldKey.currentState?.openDrawer(),
                  child: _buildGlassContainer(padding: const EdgeInsets.all(10), radius: 16, child: const Icon(Icons.menu, color: Colors.white, size: 24)),
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _toggleMapMode,
                      child: _buildGlassContainer(padding: const EdgeInsets.all(8), radius: 16, child: Icon(_isDarkMode ? Icons.nightlight_round : Icons.wb_sunny, color: _primaryColor, size: 24)),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _openWalletScreen,
                      child: _buildGlassContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        radius: 20,
                        child: Row(children: [
                          Text("${_walletBalance.toStringAsFixed(0)} ل.س", style: TextStyle(color: _primaryColor, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 10),
                          const Icon(Icons.account_balance_wallet, color: Colors.white70, size: 20),
                        ]),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 🔥 زر تحديد الموقع (مرفوع للأعلى قليلاً لتجنب تغطية الإعلانات)
          Positioned(
            bottom: 245, right: 20,
            child: FloatingActionButton(
              backgroundColor: const Color(0xff1E293B),
              child: Icon(Icons.my_location, color: _primaryColor),
              onPressed: () => _mapController.move(_currentPosition, 15.5),
            ).animate().scale(delay: 300.ms),
          ),
          
          // 🔥 مكان ظهور الإعلانات الديناميكية
          if (_currentRideId == null && !_isWaitingForDriverPrice)
            Positioned(
              bottom: 120, 
              left: 0, 
              right: 0,
              child: _buildAdsCarousel().animate().fade(duration: 800.ms).slideY(begin: 0.5),
            ),

          if (_currentRideId == null && !_isWaitingForDriverPrice)
            Positioned(
              bottom: 30, left: 20, right: 20,
              child: _buildGlassContainer(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
                radius: 25,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionIcon(Icons.search, "بحث مسار", _showSearchRideSheet),
                    _buildActionIcon(Icons.account_balance_wallet, "المحفظة", _openWalletScreen),
                    _buildActionIcon(Icons.group, "مشاركة", _showSharedOptions),
                  ],
                ),
              ).animate().slideY(begin: 1, duration: 600.ms),
            ),
          if (_isWaitingForDriverPrice && _proposedPrice != null)
            Positioned(
              bottom: 30, left: 20, right: 20,
              child: _buildInstantPriceProposalCard().animate().fade().slideY(begin: 0.2, curve: Curves.easeOutBack),
            ),
          if (_currentRideId != null && !_isWaitingForDriverPrice)
            Positioned(
              bottom: 30, left: 20, right: 20,
              child: rideDetailsCard().animate().fade().slideY(begin: 0.2, curve: Curves.easeOutBack),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _dropoffController.dispose();
    _transactionController.dispose();
    _ratingCommentController.dispose();
    _notesController.dispose();
    _audioRecorder.dispose(); 
    _rideChannel?.unsubscribe();
    _driverLocationChannel?.unsubscribe();
    _pollingTimer?.cancel();
    _adsTimer?.cancel(); // إيقاف مؤقت الإعلانات
    _adsPageController.dispose();
    super.dispose();
  }
}