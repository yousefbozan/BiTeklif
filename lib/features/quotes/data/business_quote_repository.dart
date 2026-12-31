import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/supabase/supabase_config.dart';

/// A customer request that was sent to one of the caller's businesses.
class BusinessServiceRequest {
  const BusinessServiceRequest({
    required this.id,
    required this.category,
    required this.description,
    required this.vehicleLabel,
    required this.status,
    this.vehicleMileage,
    this.preferredAt,
    this.deliveryPreference,
    this.createdAt,
    this.quoteStatus,
    this.quoteAmount,
  });

  final String id, category, description, vehicleLabel, status;
  final int? vehicleMileage;
  final DateTime? preferredAt, createdAt;
  final String? deliveryPreference, quoteStatus;
  final double? quoteAmount;

  bool get canQuote =>
      (status == 'submitted' || status == 'quotes_received') &&
      quoteStatus != 'offered';

  factory BusinessServiceRequest.fromMap(Map<String, dynamic> data) =>
      BusinessServiceRequest(
        id: data['id'] as String,
        category: data['category_name'] as String? ?? 'Servis',
        description: data['description'] as String? ?? '',
        vehicleLabel: data['vehicle_label'] as String? ?? '',
        status: data['status'] as String? ?? '',
        vehicleMileage: (data['vehicle_mileage'] as num?)?.toInt(),
        preferredAt: DateTime.tryParse(data['preferred_at'] as String? ?? ''),
        deliveryPreference: data['delivery_preference'] as String?,
        createdAt: DateTime.tryParse(data['created_at'] as String? ?? ''),
        quoteStatus: data['quote_status'] as String?,
        quoteAmount: (data['quote_amount'] as num?)?.toDouble(),
      );
}

class BusinessQuoteRepository {
  BusinessQuoteRepository({SupabaseClient? client}) : _override = client;

  final SupabaseClient? _override;

  SupabaseClient get _client =>
      _override ??
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));

  Future<List<BusinessServiceRequest>> fetchRequests(String businessId) async {
    final rows = await _client.rpc('list_business_service_requests',
        params: {'p_business_id': businessId}) as List;
    return rows
        .cast<Map<String, dynamic>>()
        .map(BusinessServiceRequest.fromMap)
        .toList();
  }

  /// The caller's own mechanic profile id, if any.
  Future<String?> fetchOwnMechanicId() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _client
        .from('mechanic_profiles')
        .select('id')
        .eq('user_id', uid)
        .eq('is_active', true)
        .maybeSingle();
    return row?['id'] as String?;
  }

  Future<void> sendQuote({
    required String requestId,
    required String businessId,
    required String mechanicId,
    required double amount,
    required int durationMinutes,
    required String description,
    required int validDays,
  }) async {
    try {
      await _client.from('service_quotes').insert({
        'request_id': requestId,
        'business_id': businessId,
        'mechanic_id': mechanicId,
        'amount': amount,
        'duration_minutes': durationMinutes,
        'description': description.trim(),
        'valid_until': DateTime.now()
            .add(Duration(days: validDays))
            .toUtc()
            .toIso8601String(),
        'status': 'offered',
      });
    } catch (error) {
      throw StateError(friendlyError(error));
    }
  }
}
