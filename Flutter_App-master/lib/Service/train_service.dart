import 'package:supabase_flutter/supabase_flutter.dart';

class TrainService {
  final SupabaseClient client;

  TrainService(this.client);

                  // Fetch all trains //
  Future<List<Map<String, dynamic>>> fetchAllTrains() async {
    final response = await client.from('trains').select();
    return List<Map<String, dynamic>>.from(response as List);
  }

                   // Fetch trains by ID //
  Future<Map<String, dynamic>?> fetchTrainById(String trainId) async {
    final response = await client
        .from('trains')
        .select()
        .eq('id', trainId)
        .maybeSingle();
    return response;
  }

                  // Fetch available trains //
  Future<List<Map<String, dynamic>>> fetchAvailableTrains({String? type}) async {
    var query = client.from('trains').select().eq('is_available', true);

    if (type != null) {
      query = query.eq('type', type);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response as List);
  }
}