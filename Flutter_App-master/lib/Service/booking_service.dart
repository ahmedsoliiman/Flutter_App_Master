import 'package:supabase_flutter/supabase_flutter.dart';

class BookingService {
  final SupabaseClient client;
  BookingService(this.client);

                       /// Create new record ///
  Future<Map<String, dynamic>> createBooking({
    required String userId,
    required String tripId,
    required int seatNumber,
    required double price,
  }) async {
    final response = await client.from('bookings').insert({
      'user_id': userId,
      'trip_id': tripId,
      'seat_number': seatNumber,
      'price': price,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    }).select().maybeSingle();

    return response as Map<String, dynamic>;
  }

                       /// Get booked trips ///
  Future<List<Map<String, dynamic>>> getBookedTrips(String userId) async {
    final response = await client
        .from('bookings')
        .select('*, trip(*), seat(*)')
        .eq('user_id', userId);

    return List<Map<String, dynamic>>.from(response as List);
  }

                          /// Get booking details ///
  Future<Map<String, dynamic>?> getBookingDetails(String bookingId) async {
    final response = await client
        .from('bookings')
        .select('*, trip(*), seat(*)')
        .eq('id', bookingId)
        .maybeSingle();

    return response;
  }

                          /// Update booking status ///
  Future<Map<String, dynamic>> updateBookingStatus({
    required String bookingId,
    required String status, // مثل "confirmed", "canceled"
  }) async {
    final response = await client
        .from('bookings')
        .update({'status': status})
        .eq('id', bookingId)
        .select()
        .maybeSingle();

    return response as Map<String, dynamic>;
  }
}