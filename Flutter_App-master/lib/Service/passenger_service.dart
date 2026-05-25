import 'package:supabase_flutter/supabase_flutter.dart';

class PassengerService {
  final SupabaseClient client;

  PassengerService(this.client);

                   /// Retrieve credentials ///
  Future<Map<String, dynamic>?> retrieveCredentials({
    required String email,
    required String password,
  }) async {
    try {
      final response = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
                       /// Return user ///
      return response.user?.toJson();
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

                       /// Save Signup data ///
  Future<Map<String, dynamic>?> saveSignupData({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    try {
      final response = await client.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await saveUserToDatabase(
          userId: response.user!.id,
          fullName: fullName,
          phone: phone,
        );
        return response.user?.toJson();
      }
      return null;
    } catch (e) {
      print('Signup error: $e');
      return null;
    }
  }

                                   /// Save user in database ///
  Future<void> saveUserToDatabase({
    required String userId,
    required String fullName,
    required String phone,
  }) async {
    try {
      await client.from('passengers').insert({
        'id': userId,
        'full_name': fullName,
        'phone': phone,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Save user to database error: $e');
    }
  }
}