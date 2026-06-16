// lib/services/cham_cash_service.dart
// نسخة مبسطة (بدون API حقيقي) – تعتبر أي رقم عملية صحيحاً
import 'package:flutter/material.dart';

class ChamCashService {
  /// دالة التحقق من صحة الدفعة (محاكاة، بدون اتصال بـ API)
  /// تقبل أي رقم عملية غير فارغ، وتعتبر الدفع ناجحاً دائماً
  static Future<Map<String, dynamic>> verifyTransaction({
    required String transactionId,
    required double expectedAmount,
  }) async {
    // محاكاة تأخير بسيط 1 ثانية (لإعطاء انطباع بالتحقق)
    await Future.delayed(const Duration(seconds: 1));

    // إذا كان رقم العملية فارغاً، نعتبره خطأ
    if (transactionId.isEmpty) {
      return {
        "success": false,
        "message": "الرجاء إدخال رقم العملية للتأكيد."
      };
    }

    // محاكاة: أي رقم عملية مقبول (نفترض أن الدفع تم بنجاح)
    // يمكن إضافة شرط بسيط مثلاً أن الرقم يحتوي على أرقام فقط، لكننا نجعله مقبولاً دائماً.
    return {
      "success": true,
      "message": "تم التحقق من الدفعة بنجاح (محاكاة).",
      "transactionId": transactionId,
      "amount": expectedAmount,
    };
  }
}