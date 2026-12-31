import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/friendly_error.dart';
import '../../../core/supabase/supabase_config.dart';
import 'service_job_model.dart';

class ServiceTrackingRepository {
  SupabaseClient get _client =>
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));
  String get _userId =>
      _client.auth.currentUser?.id ??
      (throw StateError('Aktif Supabase oturumu bulunamadı.'));

  String get userId => _userId;

  /// The caller's own jobs, or the jobs of [businessId] for its members.
  Stream<List<ServiceJobModel>> watchJobs({String? businessId}) => _client
      .from('service_jobs')
      .stream(primaryKey: ['id'])
      .eq(businessId == null ? 'customer_id' : 'business_id',
          businessId ?? _userId)
      .order('updated_at', ascending: false)
      .map((rows) => rows.map(ServiceJobModel.fromMap).toList());

  /// Newest first; the server only looks at the latest extra-work request.
  Stream<List<ServiceJobApproval>> watchApprovals(String jobId) => _client
      .from('service_job_approvals')
      .stream(primaryKey: ['id'])
      .eq('service_job_id', jobId)
      .order('requested_at', ascending: false)
      .map((rows) => rows.map(ServiceJobApproval.fromMap).toList());

  Future<void> requestApproval(
          {required String jobId,
          required String description,
          required double additionalCost}) =>
      _guard(() => _client.from('service_job_approvals').insert({
            'service_job_id': jobId,
            'requested_by': _userId,
            'description': description.trim(),
            'additional_cost': additionalCost,
            'status': 'pending',
          }));

  /// Opens the job's conversation, creating it on first use.
  Future<String> openConversation(String jobId) => _guard(() async =>
      await _client.rpc('create_service_conversation',
          params: {'p_service_job_id': jobId}) as String);

  Stream<ServiceJobModel?> watchJob(String id) => _client
      .from('service_jobs')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .map((rows) => rows.isEmpty ? null : ServiceJobModel.fromMap(rows.first));
  Stream<List<ServiceJobStatusEvent>> watchHistory(String jobId) => _client
      .from('service_job_status_history')
      .stream(primaryKey: ['id'])
      .eq('service_job_id', jobId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(ServiceJobStatusEvent.fromMap).toList());

  Future<void> updateStatus(String jobId, String status, String description) =>
      _guard(() => _client.rpc('advance_service_job', params: {
            'p_job_id': jobId,
            'p_new_status': status,
            'p_description': description,
          }));

  Future<void> confirmDelivery(String jobId) => _guard(() =>
      _client.rpc('confirm_service_delivery', params: {'p_job_id': jobId}));

  Future<void> decideApproval(String approvalId, bool approve) =>
      _guard(() => _client.rpc('decide_service_job_approval', params: {
            'p_approval_id': approvalId,
            'p_approve': approve,
          }));

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw StateError(friendlyError(error));
    }
  }
}
