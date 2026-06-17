// lib/screens/driver_ride_details_screen.dart
// نسخة محسّنة لدعم (الملاحظات، التسجيل الصوتي، وخرائط جوجل)
import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart'; // 👈 لفتح خرائط جوجل
import 'package:just_audio/just_audio.dart'; // 👈 لتشغيل التسجيل الصوتي

import 'chat_screen.dart';

class DriverRideDetailsScreen extends StatefulWidget {
  final String rideId;
  final Map<String, dynamic> rideData;
  const DriverRideDetailsScreen({super.key, required this.rideId, required this.rideData});

  @override
  State<DriverRideDetailsScreen> createState() => _DriverRideDetailsScreenState();
}

class _DriverRideDetailsScreenState extends State<DriverRideDetailsScreen> {
  late Map<String, dynamic> _ride;
  bool _isUpdating = false;
  RealtimeChannel? _rideChannel;

  final MapController _mapController = MapController();
  LatLng? _driverPosition;
  LatLng? _pickupPoint;
  LatLng? _dropoffPoint;
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = true;

  // ✅ اللون الأساسي (أزرق سماوي)
  final Color _primaryColor = const Color(0xFF00E5FF);
  
  String? _passengerId;
  String? _passengerName;
  String? _passengerPhone;

  String _pickupLocation = '';
  String _dropoffLocation = '';
  double _price = 0.0;
  String _paymentMethod = 'cash';
  String _transactionId = '';
  String _status = '';
  
  // 🔥 متغيرات الملاحظات والصوت
  String _notes = '';
  String? _voiceNoteUrl;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlayingAudio = false;

  @override
  void initState() {
    super.initState();
    _ride = widget.rideData;
    _extractData();
    _fetchPassengerData();
    _listenToRideUpdates();
    _loadLocationsAndRoute();

    // استماع لانتهاء المقطع الصوتي
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        if (mounted) {
          setState(() => _isPlayingAudio = false);
          _audioPlayer.stop();
          _audioPlayer.seek(Duration.zero);
        }
      }
    });
  }

  void _extractData() {
    _pickupLocation = _ride['pickup_location'] ?? 'غير محدد';
    _dropoffLocation = _ride['dropoff_location'] ?? 'غير محدد';
    _price = (_ride['price'] ?? 0).toDouble();
    _paymentMethod = _ride['payment_method'] ?? 'cash';
    _transactionId = _ride['transaction_id'] ?? '';
    _status = _ride['status'] ?? '';
    
    // 🔥 استخراج الملاحظات والصوت
    _notes = _ride['notes']?.toString().trim() ?? '';
    _voiceNoteUrl = _ride['voice_note_url']?.toString();

    final passenger = _ride['passenger'] as Map?;
    if (passenger != null) {
      _passengerId = passenger['id'] as String?;
      _passengerName = passenger['full_name'] ?? 'راكب';
      _passengerPhone = passenger['phone_number'] ?? 'غير متوفر';
    } else {
      _passengerId = _ride['passenger_id'] as String?;
      _passengerName = _ride['passenger_name'] ?? 'راكب';
      _passengerPhone = _ride['passenger_phone'] ?? 'غير متوفر';
    }
  }

  // 🔥 دالة تشغيل/إيقاف الصوت
  Future<void> _toggleAudio() async {
    if (_voiceNoteUrl == null) return;
    try {
      if (_isPlayingAudio) {
        await _audioPlayer.pause();
        setState(() => _isPlayingAudio = false);
      } else {
        if (_audioPlayer.processingState == ProcessingState.idle || 
            _audioPlayer.processingState == ProcessingState.completed) {
          await _audioPlayer.setUrl(_voiceNoteUrl!);
        }
        await _audioPlayer.play();
        setState(() => _isPlayingAudio = true);
      }
    } catch (e) {
      debugPrint("خطأ في الصوت: $e");
    }
  }

  // 🔥 دالة فتح خرائط جوجل للتوجه للراكب
  Future<void> _openGoogleMaps() async {
    // إذا الرحلة مقبولة لسه ما بدأت، بنوجهه لنقطة الانطلاق (أو الاستلام).
    // وإذا بدأت، بنوجهه لنقطة الوصول (التسليم).
    LatLng? targetPoint = (_status == 'accepted' && _pickupPoint != null && _pickupPoint!.latitude != 0) 
        ? _pickupPoint 
        : _dropoffPoint;

    if (targetPoint == null || (targetPoint.latitude == 0 && targetPoint.longitude == 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عذراً، إحداثيات الموقع غير متوفرة لفتح الخرائط 🗺️'), backgroundColor: Colors.orange),
      );
      return;
    }

    final url = 'https://www.google.com/maps/dir/?api=1&destination=${targetPoint.latitude},${targetPoint.longitude}';
    final uri = Uri.parse(url);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح تطبيق خرائط جوجل'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _fetchPassengerData() async {
    final passengerId = _passengerId;
    if (passengerId != null) {
      if (_passengerName == 'راكب' || _passengerName == '') {
        try {
          final supabase = Supabase.instance.client;
          final profile = await supabase.from('profiles').select('full_name, phone_number').eq('id', passengerId).maybeSingle();
          if (profile != null && mounted) {
            setState(() {
              _passengerName = profile['full_name'] ?? 'راكب';
              _passengerPhone = profile['phone_number'] ?? 'غير متوفر';
            });
          }
        } catch (e) {
          debugPrint('خطأ: $e');
        }
      }
      return;
    }

    try {
      final supabase = Supabase.instance.client;
      final ride = await supabase.from('rides').select('passenger_id, passenger:passenger_id(full_name, phone_number)').eq('id', widget.rideId).maybeSingle();
      if (ride != null && mounted) {
        final passengerData = ride['passenger'] as Map?;
        if (passengerData != null) {
          setState(() {
            _passengerId = ride['passenger_id'] as String?;
            _passengerName = passengerData['full_name'] ?? 'راكب';
            _passengerPhone = passengerData['phone_number'] ?? 'غير متوفر';
          });
        }
      }
    } catch (e) {
      debugPrint('خطأ: $e');
    }
  }

  Future<void> _loadLocationsAndRoute() async {
    final prefs = await SharedPreferences.getInstance();
    final driverId = prefs.getString('user_id');
    if (driverId != null) {
      final supabase = Supabase.instance.client;
      final driverData = await supabase.from('drivers').select('current_lat, current_lng').eq('id', driverId).maybeSingle();
      if (driverData != null && driverData['current_lat'] != null && driverData['current_lng'] != null && mounted) {
        setState(() {
          _driverPosition = LatLng(driverData['current_lat'].toDouble(), driverData['current_lng'].toDouble());
        });
      }
    }

    final pickupLat = (_ride['pickup_lat'] ?? 0.0).toDouble();
    final pickupLng = (_ride['pickup_lng'] ?? 0.0).toDouble();
    if (pickupLat != 0.0 && pickupLng != 0.0) _pickupPoint = LatLng(pickupLat, pickupLng);

    final dropoffLat = (_ride['dropoff_lat'] ?? 0.0).toDouble();
    final dropoffLng = (_ride['dropoff_lng'] ?? 0.0).toDouble();
    if (dropoffLat != 0.0 && dropoffLng != 0.0) _dropoffPoint = LatLng(dropoffLat, dropoffLng);

    await _fetchFullRoute();
  }

  Future<void> _fetchFullRoute() async {
    if (_driverPosition == null || _pickupPoint == null) {
      if (mounted) setState(() => _isLoadingRoute = false);
      return;
    }

    setState(() => _isLoadingRoute = true);

    List<LatLng> waypoints = [_driverPosition!, _pickupPoint!];
    if (_dropoffPoint != null) waypoints.add(_dropoffPoint!);

    final coordinates = waypoints.map((p) => '${p.longitude},${p.latitude}').join(';');
    final url = 'https://router.project-osrm.org/route/v1/driving/$coordinates?overview=full&geometries=geojson';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final geometry = data['routes'][0]['geometry']['coordinates'] as List;
          final points = geometry.map<LatLng>((coord) => LatLng(coord[1], coord[0])).toList();
          if (mounted) {
            setState(() => _routePoints = points);
            if (points.isNotEmpty) {
              double minLat = points.first.latitude;
              double maxLat = points.first.latitude;
              double minLng = points.first.longitude;
              double maxLng = points.first.longitude;
              for (var p in points) {
                minLat = min(minLat, p.latitude); maxLat = max(maxLat, p.latitude);
                minLng = min(minLng, p.longitude); maxLng = max(maxLng, p.longitude);
              }
              if ((maxLat - minLat).abs() > 0.00001 && (maxLng - minLng).abs() > 0.00001) {
                _mapController.fitCamera(CameraFit.bounds(
                  bounds: LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng)),
                  padding: const EdgeInsets.all(60),
                ));
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint("خطأ: $e");
    } finally {
      if (mounted) setState(() => _isLoadingRoute = false);
    }
  }

  void _listenToRideUpdates() {
    final supabase = Supabase.instance.client;
    _rideChannel = supabase.channel('ride_${widget.rideId}');
    _rideChannel!
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'rides',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: widget.rideId),
          callback: (payload) {
            if (mounted) {
              setState(() {
                _ride = Map<String, dynamic>.from(payload.newRecord);
                _extractData();
                _fetchPassengerData();
                _loadLocationsAndRoute();
              });
            }
          },
        )
        .subscribe();
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isUpdating = true);
    final supabase = Supabase.instance.client;
    try {
      await supabase.from('rides').update({'status': newStatus}).eq('id', widget.rideId);
      if (newStatus == 'completed' || newStatus == 'cancelled') {
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  void _openChat() {
    final passengerId = _passengerId;
    if (passengerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا يمكن فتح الدردشة الآن'), backgroundColor: Colors.orange));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          rideId: widget.rideId,
          otherUserId: passengerId,
          otherUserName: _passengerName ?? 'الراكب',
        ),
      ),
    );
  }

  Widget _buildGlassContainer({required Widget child, double radius = 24, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xff090D1A).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final passengerName = _passengerName ?? 'راكب';
    final passengerPhone = _passengerPhone ?? 'غير متوفر';
    final pickup = _pickupLocation;
    final dropoff = _dropoffLocation;
    final price = _price;
    final status = _status;
    final paymentMethod = _paymentMethod;
    final txId = _transactionId;
    final bool isPaidViaWallet = paymentMethod == 'wallet' && txId.isNotEmpty;
    final bool canChat = _passengerId != null && status != 'completed' && status != 'cancelled';

    return Scaffold(
      backgroundColor: const Color(0xff050914),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('تفاصيل الرحلة الحالية', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: _pickupPoint ?? const LatLng(34.7304, 36.7136), initialZoom: 13.5),
            children: [
              TileLayer(urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/dark_all/{z}/{x}/{y}{r}.png', subdomains: const ['a', 'b', 'c', 'd']),
              if (_driverPosition != null)
                MarkerLayer(markers: [
                  Marker(point: _driverPosition!, width: 45, height: 45, child: Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: _primaryColor.withValues(alpha: 0.2), border: Border.all(color: _primaryColor, width: 2)),
                    child: Icon(Icons.directions_car, color: _primaryColor, size: 24),
                  ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 2000.ms))
                ]),
              if (_pickupPoint != null)
                MarkerLayer(markers: [
                  Marker(point: _pickupPoint!, width: 50, height: 50, child: const Icon(Icons.location_on, color: Colors.redAccent, size: 40).animate(onPlay: (c) => c.repeat(reverse: true)).slideY(begin: -0.2, end: 0, duration: 500.ms, curve: Curves.easeOut))
                ]),
              if (_dropoffPoint != null)
                MarkerLayer(markers: [
                  Marker(point: _dropoffPoint!, width: 40, height: 40, child: const Icon(Icons.flag, color: Colors.greenAccent, size: 35))
                ]),
              if (_routePoints.isNotEmpty)
                PolylineLayer(polylines: [Polyline(points: _routePoints, color: _primaryColor, strokeWidth: 5)]),
            ],
          ),
          if (_isLoadingRoute) Center(child: CircularProgressIndicator(color: _primaryColor)),

          // زر خرائط جوجل العائم
          Positioned(
            top: MediaQuery.of(context).padding.top + 70,
            right: 20,
            child: FloatingActionButton(
              heroTag: "maps_btn",
              backgroundColor: Colors.white,
              onPressed: _openGoogleMaps,
              child: Image.network('https://upload.wikimedia.org/wikipedia/commons/thumb/a/aa/Google_Maps_icon_%282020%29.svg/512px-Google_Maps_icon_%282020%29.svg.png', width: 30, height: 30),
            ).animate().scale(delay: 400.ms),
          ),

          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _buildGlassContainer(
              radius: 35,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)))),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: _primaryColor.withValues(alpha: 0.15), shape: BoxShape.circle),
                            child: Icon(Icons.person, color: _primaryColor, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(passengerName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(passengerPhone, style: const TextStyle(color: Colors.white54, fontSize: 14)),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${price.toStringAsFixed(0)} ل.س', style: TextStyle(color: _primaryColor, fontSize: 20, fontWeight: FontWeight.bold)),
                          const Text('السعر المتفق عليه', style: TextStyle(color: Colors.white38, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 🔥 أزرار الدردشة والملاحة
                  Row(
                    children: [
                      if (canChat)
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _openChat,
                            icon: const Icon(Icons.chat, color: Colors.white, size: 20),
                            label: const Text('مراسلة الراكب', style: TextStyle(color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent.withValues(alpha: 0.8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      if (canChat) const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _openGoogleMaps,
                          icon: const Icon(Icons.navigation, color: Colors.black, size: 20),
                          label: const Text('فتح الخرائط', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ).animate().fade().slideY(delay: 100.ms),

                  const SizedBox(height: 20),

                  // 🔥 قسم عرض الملاحظات والصوت (إن وُجد)
                  if (_notes.isNotEmpty || (_voiceNoteUrl != null && _voiceNoteUrl!.isNotEmpty))
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_notes.isNotEmpty)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.info_outline, color: Colors.amber, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    "طلبات الراكب:\n$_notes",
                                    style: const TextStyle(color: Colors.amber, fontSize: 14, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          if (_notes.isNotEmpty && _voiceNoteUrl != null) const Divider(color: Colors.white12, height: 20),
                          if (_voiceNoteUrl != null && _voiceNoteUrl!.isNotEmpty)
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: _toggleAudio,
                                  child: CircleAvatar(
                                    backgroundColor: Colors.greenAccent,
                                    radius: 20,
                                    child: Icon(_isPlayingAudio ? Icons.pause : Icons.play_arrow, color: Colors.black, size: 24),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Text("استمع للتسجيل الصوتي", style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                              ],
                            ),
                        ],
                      ),
                    ).animate().fade().scale(delay: 200.ms),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isPaidViaWallet ? Colors.greenAccent.withValues(alpha: 0.1) : Colors.orangeAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isPaidViaWallet ? Colors.greenAccent.withValues(alpha: 0.3) : Colors.orangeAccent.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(isPaidViaWallet ? Icons.check_circle : Icons.money, color: isPaidViaWallet ? Colors.greenAccent : Colors.orangeAccent, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isPaidViaWallet ? "تم الدفع مسبقاً (شام كاش)" : "الدفع نقداً (كاش) عند الوصول",
                                style: TextStyle(color: isPaidViaWallet ? Colors.greenAccent : Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              if (isPaidViaWallet) ...[
                                const SizedBox(height: 4),
                                Text("رقم العملية: $txId", style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'monospace')),
                              ]
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: const Color(0xff1E293B).withValues(alpha: 0.5), borderRadius: BorderRadius.circular(20)),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.my_location, color: Colors.white54, size: 18),
                            const SizedBox(width: 12),
                            Expanded(child: Text(pickup, style: const TextStyle(color: Colors.white, fontSize: 14))),
                          ],
                        ),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8), child: Align(alignment: Alignment.centerLeft, child: Icon(Icons.more_vert, color: Colors.white24, size: 16))),
                        Row(
                          children: [
                            const Icon(Icons.flag, color: Colors.redAccent, size: 18),
                            const SizedBox(width: 12),
                            Expanded(child: Text(dropoff, style: const TextStyle(color: Colors.white, fontSize: 14))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (status == 'accepted')
                    SizedBox(
                      width: double.infinity, height: 55,
                      child: ElevatedButton(
                        onPressed: _isUpdating ? null : () => _updateStatus('started'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: _isUpdating ? const CircularProgressIndicator(color: Colors.white) : const Text('بدء الرحلة (تحرك السائق)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))
                      ),
                    ).animate().slideY(begin: 0.5),

                  if (status == 'started')
                    SizedBox(
                      width: double.infinity, height: 55,
                      child: ElevatedButton(
                        onPressed: _isUpdating ? null : () => _updateStatus('completed'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: _isUpdating ? const CircularProgressIndicator(color: Colors.white) : const Text('إكمال الرحلة (الوصول)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))
                      ),
                    ).animate().slideY(begin: 0.5),

                  const SizedBox(height: 16),

                  if (status != 'completed' && status != 'cancelled')
                    Center(
                      child: TextButton(
                        onPressed: _isUpdating ? null : () => _updateStatus('cancelled'),
                        child: const Text('إلغاء الرحلة', style: TextStyle(color: Colors.redAccent, fontSize: 14))
                      ),
                    ),

                  if (status == 'completed')
                    const Center(child: Text('✓ تمت الرحلة بنجاح', style: TextStyle(color: Colors.greenAccent, fontSize: 16, fontWeight: FontWeight.bold))),
                  if (status == 'cancelled')
                    const Center(child: Text('✗ تم إلغاء الرحلة', style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold))),
                ],
              ),
            ).animate().slideY(begin: 1, duration: 600.ms, curve: Curves.easeOutExpo),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _rideChannel?.unsubscribe();
    _audioPlayer.dispose(); // 🔥 إغلاق المشغل لتفريغ الذاكرة
    super.dispose();
  }
}