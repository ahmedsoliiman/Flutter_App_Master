import 'package:supabase_flutter/supabase_flutter.dart';

class TripService {
  final SupabaseClient client;

  TripService(this.client);

                      /// Fetch available trips ///
  Future<List<Map<String, dynamic>>> fetchAvailableTrips() async {
    final response = await client
        .from('trips')
        .select()
        .eq('is_available', true);

    return List<Map<String, dynamic>>.from(response as List);
  }

                    /// Fetch matching trips ///
  Future<List<Map<String, dynamic>>> fetchMatchingTrips({
    required String from,
    required String to,
    required String date,
  }) async {
    final response = await client
        .from('trips')
        .select()
        .eq('from', from)
        .eq('to', to)
        .eq('date', date)
        .eq('is_available', true);

    return List<Map<String, dynamic>>.from(response as List);
  }

                          /// Fetch trip details ///
  Future<Map<String, dynamic>?> fetchTripDetails(String tripId) async {
    final response = await client
        .from('trips')
        .select('*, train(*), carriages(*)') // جلب بيانات القطار والعربيات المرتبطة
        .eq('id', tripId)
        .maybeSingle();

    return response;
  }

                                 /// Trip INFO ///
  Future<Map<String, dynamic>?> tripInfo(String tripId) async {
    final response = await client
        .from('trips')
        .select('id, train_id, from, to, date, departure_time, arrival_time, price')
        .eq('id', tripId)
        .maybeSingle();

    return response;
  }
}