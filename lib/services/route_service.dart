// lib/services/route_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteService {
  static const String baseUrl = 'https://router.project-osrm.org/route/v1/driving/';

  /// جلب المسار بين نقطتين
  /// [start] نقطة البداية (LatLng)
  /// [end] نقطة النهاية (LatLng)
  /// يعيد قائمة من الإحداثيات (LatLng) التي تشكل المسار، أو null في حالة الخطأ
  static Future<List<LatLng>?> getRoute(LatLng start, LatLng end) async {
    final url = '$baseUrl${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
        '?overview=full&geometries=polyline';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final String encodedPolyline = data['routes'][0]['geometry'];
          return _decodePolyline(encodedPolyline);
        }
      } else {
        print('فشل في جلب المسار: ${response.statusCode}');
      }
    } catch (e) {
      print('خطأ في الاتصال بـ OSRM: $e');
    }
    return null;
  }

  /// فك تشفير الـ polyline إلى قائمة LatLng
  static List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }
}