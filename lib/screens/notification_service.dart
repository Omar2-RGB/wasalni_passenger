import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:googleapis_auth/auth_io.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static const String projectId = 'wasalni-60f04';

  static final Map<String, dynamic> _serviceAccountJson = {
    "type": "service_account",
    "project_id": "wasalni-60f04",
    "private_key_id": "fa693655c920218d4020a42bdb0896f8243437b0",
    
    // ⚠️ انسخ المفتاح الطويل الذي يبدأ بـ -----BEGIN PRIVATE KEY----- والصقه هنا بين علامتي التنصيص
    "private_key": "-----BEGIN PRIVATE KEY-----\nMIIEugIBADANBgkqhkiG9w0BAQEFAASCBKQwggSgAgEAAoIBAQC+xvIEoA7MD91e\nZAKbRW/B5b1WiGwVcK9Y8gnVRP7Y1uTsAhFV1d4Ju8EOzWkjw29JL1M3gm5hHWOl\n9eIe7+leDdTLHo//G3CZhMvfjmtaspDk66PWtFkhHCJq0cIPoQMcW+x+x16/7E2E\nohO9WtoewauCrx70ouchrXq5HVxLyS4P9O/KXMnCPozeGoGGbjGus3vcM3vUMC/E\n1QW2/q0jV08qVSsLO7mf0BsV32q1T2F2qJXAiXqoj+4MOIfL+9g3ZiwHUMx9lKLQ\n45k9T/U9O/CFKHimIEqnABEhpt+FLf3fG8JUlYVBGVT9I/hmIZnzXKD/5VboMG0N\nYxOyfM75AgMBAAECgf9jPMRSo5pkNocbEpWd2gDIW+P29KqZ0dlkldgyQtxORM/P\n9Ji6jbAdCrg3eve2IsiWHogAgq3oK+F/SD2CL59fzXy41q0Q3AqL0Qg8F1lrVHe1\nR4jHprNhBcGMJJCjO0ji95jjBH0aWKak16ptAAAg/51iiAsSNlWvWbj853ObTPpn\n/IpYQY6bh2ZXtijO04vwMTkcqbwZoKdUVUtj+PcSPTbmHvuyUHloyUYDPDt5i2PC\n42CrgB8W7/8ItDgcBIKBryxcQ1DngBVB1YkGKpgsj22De+15EjbbVgd4d3KzyLsl\n8Q2+8vJBIPlfD5RHrvM5948R9cJZhxQ7azQey0MCgYEA5bKsYc9OFVrFfwVIwd/i\nZIhVyKRqxDC32BL2HZhIOEXrOq0EZZkrqDAy3mXs/uH6elvSeiwXp5PhM7xY/i98\nVaCU7tHC1JqzulDbYoKNhKUSIxunN/WvhiWoata4hp/TeYrswVFMH351yM6IUsm7\n5FlAKiv73QpBUqobBc4wJqcCgYEA1J9amYTmheNNdy9vD7aX75CZoAy/uGoQC4Wu\nSbuEHFmqVE3kYdTQnvGENvyBfV02Z6Nu/f3FNZdK6xFUo0gZErkMKtxJEDxNjF7e\no/Ay/jKejYKqYH3RzzeNsjLovIlF0azsSvw7kjmu9o4FJ1vP9dr9zE2gwLiJWkn5\nW/6TsV8CgYBikhZfsvKzP0zZgY8Dg+xHcCo//C7FGpMKarirYpo7a+XSPEVSxDRz\n7JsnzV2y048Fyzm7rAhKpa9S4FTgX8hfhpXjFqkhS3ItVl2PHK9WaPArmMZdwVUd\noDNyBcsSGqxJ0FBhdV3RdhddoSPnQyMajyJ19oITDT+TFeSazSzkqQKBgHfP/Du6\nGjSkK4jX39uY5vEGKKt5w6dljPkRMW83DXD0TfkHk4RVaeHG8twRWd6M4hVwkSDr\nGW/je0IPGASSoh5czDByxXEyqfhJlWgH+JQpbhML6HpLLCl6goxCB8gGCqPmr5hp\nnh/+BUvGJ71QDVXbO10e+VDgK/YG7U8bm5o9AoGATgTPcS6ZQYeB8PKm91mTEHWb\nVZkJIkAPw907imhm3kjz2wVpo1XZ5B+WK6Tgwx2SYyD1Om1WpoAJ93wd4gOPMd5z\n/N2CH4tsdtIQ5KJ8pRIR47S9Kvc6AENt019VyNiUpfvpg0wIEo0lJ5yWs2bAN7jS\nIcvTe3z7MkZb6A0Q0rs=\n-----END PRIVATE KEY-----\n",    
    "client_email": "firebase-adminsdk-fbsvc@wasalni-60f04.iam.gserviceaccount.com",
    "client_id": "115923017238459955848",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
    "client_x509_cert_url": "https://www.googleapis.com/robot/v1/metadata/x509/firebase-adminsdk-fbsvc%40wasalni-60f04.iam.gserviceaccount.com",
    "universe_domain": "googleapis.com"
  };

  // دالة توليد التوكن المؤقت (v1 API)
  static Future<String> _getAccessToken() async {
    final accountCredentials = ServiceAccountCredentials.fromJson(_serviceAccountJson);
    final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
    final authClient = await clientViaServiceAccount(accountCredentials, scopes);
    return authClient.credentials.accessToken.data;
  }

  // دالة إرسال الإشعار
  static Future<void> sendNotificationToDriver(String driverToken, String title, String body) async {
    try {
      final String endpoint = 'https://fcm.googleapis.com/v1/projects/$projectId/messages:send';
      final String accessToken = await _getAccessToken();

      final Map<String, dynamic> payload = {
        'message': {
          'token': driverToken,
          'notification': {
            'title': title,
            'body': body,
          },
          'data': {
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            'type': 'new_ride'
          }
        }
      };

      final response = await http.post(
        Uri.parse(endpoint),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        debugPrint('✅ تم إرسال الإشعار بنجاح (v1 API)');
      } else {
        debugPrint('❌ فشل الإرسال: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ خطأ في إرسال الإشعار: $e');
    }
  }
}