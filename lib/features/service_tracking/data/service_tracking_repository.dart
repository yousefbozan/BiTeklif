import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase/supabase_config.dart';
import 'service_job_model.dart';

class ServiceTrackingRepository {
  SupabaseClient get _client =>
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));
  String get _userId =>
      _client.auth.currentUser?.id ??
      (throw StateError('Aktif Supabase oturumu bulunamadı.'));

  Stream<List<ServiceJobModel>> watchJobs() => _client
      .from('service_jobs')
      .stream(primaryKey: ['id'])
      .eq('customer_id', _userId)
      .map((rows) => rows.map(ServiceJobModel.fromMap).toList());
  Stream<ServiceJobModel?> watchJob(String id) => _client
      .from('service_jobs')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .map((rows) => rows.isEmpty ? null : ServiceJobModel.fromMap(rows.first));
  Stream<List<ServiceJobStatusEvent>> watchHistory(String jobId) => _client
      .from('service_job_status_history')
      .stream(primaryKey: ['id'])
      .eq('service_job_id', jobId)
      .order('created_at')
      .map((rows) => rows.map(ServiceJobStatusEvent.fromMap).toList());

  Future<void> updateStatus(
      String jobId, String status, String description) async {
    final job = await _client
        .from('service_jobs')
        .select('id')
        .eq('id', jobId)
        .single();
    if (job['id'] != jobId) throw StateError('Servis kaydı bulunamadı.');
    await _client.from('service_job_status_history').insert({
      'service_job_id': jobId,
      'status': status,
      'description': description,
      'actor_id': _userId
    });
    await _client.from('service_jobs').update({
      'status': status,
      'updated_at': DateTime.now().toIso8601String()
    }).eq('id', jobId);
  }

  Future<void> confirmDelivery(String jobId) async => _client
      .from('service_delivery_records')
      .update({
        'customer_confirmed': true,
        'confirmed_at': DateTime.now().toIso8601String()
      })
      .eq('service_job_id', jobId)
      .eq('customer_id', _userId);
}
