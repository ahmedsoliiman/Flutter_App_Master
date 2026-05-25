import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentService {
  final SupabaseClient client;

  PaymentService(this.client);

                       /// Create record ///
  Future<Map<String, dynamic>> createPayment({
    required String bookingId,
    required double amount,
    required String method, //  "credit_card", "paypal"
    String status = 'pending',
  }) async {
    final response = await client.from('payments').insert({
      'booking_id': bookingId,
      'amount': amount,
      'method': method,
      'status': status,
      'created_at': DateTime.now().toIso8601String(),
    }).select().maybeSingle();

    return response as Map<String, dynamic>;
  }

                            /// Get payment ///
  Future<List<Map<String, dynamic>>> getPayments(String userId) async {
    final response = await client
        .from('payments')
        .select('*, booking(*, trip(*))')
        .eq('booking.user_id', userId);

    return List<Map<String, dynamic>>.from(response as List);
  }

                             /// Payment details ///
  Future<Map<String, dynamic>?> getPaymentDetails(String paymentId) async {
    final response = await client
        .from('payments')
        .select('*, booking(*, trip(*))')
        .eq('id', paymentId)
        .maybeSingle();

    return response;
  }

                                /// Update status ///
  Future<Map<String, dynamic>> updatePaymentStatus({
    required String paymentId,
    required String status, // "completed", "failed", "pending"
  }) async {
    final response = await client
        .from('payments')
        .update({'status': status})
        .eq('id', paymentId)
        .select()
        .maybeSingle();

    return response as Map<String, dynamic>;
  }

                          /// Request refund ///
  Future<Map<String, dynamic>> requestRefund({
    required String paymentId,
    String refundReason = '',
  }) async {
    final response = await client
        .from('payments')
        .update({
      'status': 'refund_requested',
      'refund_reason': refundReason,
      'refund_requested_at': DateTime.now().toIso8601String(),
    })
        .eq('id', paymentId)
        .select()
        .maybeSingle();

    return response as Map<String, dynamic>;
  }

                            /// Refund Confirmation ///
  Future<Map<String, dynamic>> confirmRefund({
    required String paymentId,
  }) async {
    final response = await client
        .from('payments')
        .update({
      'status': 'refunded',
      'refund_completed_at': DateTime.now().toIso8601String(),
    })
        .eq('id', paymentId)
        .select()
        .maybeSingle();

    return response as Map<String, dynamic>;
  }

  /// 3️⃣ الغاء طلب الاسترجاع (Refund Cancel)
  Future<Map<String, dynamic>> cancelRefund({
    required String paymentId,
  }) async {
    final response = await client
        .from('payments')
        .update({
      'status': 'completed', // أو الحالة الأصلية قبل طلب الاسترجاع
      'refund_reason': null,
      'refund_requested_at': null,
    })
        .eq('id', paymentId)
        .select()
        .maybeSingle();

    return response as Map<String, dynamic>;
  }
}