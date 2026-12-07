import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase/supabase_config.dart';

class PartnerServiceRepository {
  SupabaseClient get _client =>
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));
  String get _userId =>
      _client.auth.currentUser?.id ??
      (throw StateError('Aktif Supabase oturumu bulunamadı.'));

  Future<List<Map<String, dynamic>>> carWashBusinesses() async => _client
      .from('car_wash_businesses')
      .select('*, car_wash_services(*)')
      .eq('is_active', true);
  Future<void> createTowingRequest(Map<String, dynamic> values) async => _client
      .from('towing_requests')
      .insert({...values, 'user_id': _userId, 'status': 'created'});
  Future<void> createCarWashReservation(Map<String, dynamic> values) async =>
      _client
          .from('car_wash_reservations')
          .insert({...values, 'user_id': _userId, 'status': 'pending'});
  Future<void> createInspectionRequest(Map<String, dynamic> values) async =>
      _client
          .from('inspection_valet_requests')
          .insert({...values, 'user_id': _userId, 'status': 'created'});
  Stream<List<Map<String, dynamic>>> watchTowing(String requestId) => _client
      .from('towing_requests')
      .stream(primaryKey: ['id']).eq('id', requestId);
}
