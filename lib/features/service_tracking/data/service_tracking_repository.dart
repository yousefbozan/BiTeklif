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
    try {
      await _client.rpc('advance_service_job', params: {
        'p_job_id': jobId,
        'p_new_status': status,
        'p_description': description,
      });
    } catch (error) {
      throw _mapRpcError(error);
    }
  }

  Future<void> confirmDelivery(String jobId) async {
    try {
      await _client.rpc('confirm_service_delivery', params: {
        'p_job_id': jobId,
      });
    } catch (error) {
      throw _mapRpcError(error);
    }
  }

  Future<void> decideApproval(String approvalId, bool approve) async {
    try {
      await _client.rpc('decide_service_job_approval', params: {
        'p_approval_id': approvalId,
        'p_approve': approve,
      });
    } catch (error) {
      throw _mapRpcError(error);
    }
  }

  StateError _mapRpcError(Object error) {
    final message = error.toString();
    if (message.contains('Authentication required') ||
        message.contains('Aktif Supabase oturumu')) {
      return StateError('Aktif Supabase oturumu bulunamadı.');
    }
    if (message.contains('Business membership required')) {
      return StateError('Bu servis kaydı için işletme yetkisi gerekli.');
    }
    if (message.contains('Invalid service-job status transition')) {
      return StateError('Bu durum geçişi geçerli değil.');
    }
    if (message.contains('Customer approval is required')) {
      return StateError('Onarım için müşteri onayı gerekli.');
    }
    if (message.contains('Customer rejection must be recorded')) {
      return StateError('Ek iş kapanmadan önce müşteri reddi kaydedilmeli.');
    }
    if (message.contains('Delivery cannot be confirmed') ||
        message.contains('Delivery record not found')) {
      return StateError('Teslim bu kullanıcı tarafından onaylanamaz.');
    }
    if (message.contains('Approval is not pending')) {
      return StateError('Onay bu müşteri için bekleyen durumda değil.');
    }
    return StateError(message);
  }
}
