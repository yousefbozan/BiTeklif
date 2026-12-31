import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/supabase/supabase_config.dart';

class TowingRequest {
  const TowingRequest({
    required this.id,
    required this.status,
    required this.currentAddress,
    required this.targetAddress,
    this.description,
    this.createdAt,
  });

  final String id, status, currentAddress, targetAddress;
  final String? description;
  final DateTime? createdAt;

  factory TowingRequest.fromMap(Map<String, dynamic> data) => TowingRequest(
        id: data['id'] as String,
        status: data['status'] as String? ?? 'created',
        currentAddress: data['current_address'] as String? ?? '',
        targetAddress: data['target_address'] as String? ?? '',
        description: data['description'] as String?,
        createdAt: DateTime.tryParse(data['created_at'] as String? ?? ''),
      );
}

class TowingOffer {
  const TowingOffer({
    required this.id,
    required this.providerName,
    required this.price,
    required this.etaMinutes,
    required this.status,
    this.providerPhone,
  });

  final String id, providerName, status;
  final double price;
  final int etaMinutes;

  /// Only present once the offer has been accepted.
  final String? providerPhone;

  factory TowingOffer.fromMap(Map<String, dynamic> data) => TowingOffer(
        id: data['id'] as String,
        providerName: data['provider_name'] as String? ?? 'Çekici',
        price: (data['price'] as num?)?.toDouble() ?? 0,
        etaMinutes: (data['eta_minutes'] as num?)?.toInt() ?? 0,
        status: data['status'] as String? ?? 'pending',
        providerPhone: data['provider_phone'] as String?,
      );
}

/// A row of `list_towing_tasks()` for the caller's towing company.
class TowingTask {
  const TowingTask({
    required this.request,
    required this.isMine,
    this.vehicleLabel,
    this.reason,
    this.customerPhone,
    this.offerStatus,
    this.offerPrice,
  });

  final TowingRequest request;
  final bool isMine;
  final String? vehicleLabel, reason, customerPhone, offerStatus;
  final double? offerPrice;

  bool get canOffer => !isMine && offerStatus != 'pending';

  factory TowingTask.fromMap(Map<String, dynamic> data) => TowingTask(
        request: TowingRequest.fromMap(data),
        isMine: data['is_mine'] as bool? ?? false,
        vehicleLabel: data['vehicle_label'] as String?,
        reason: data['reason'] as String?,
        customerPhone: data['customer_phone'] as String?,
        offerStatus: data['offer_status'] as String?,
        offerPrice: (data['offer_price'] as num?)?.toDouble(),
      );
}

String towingStatusLabel(String status) => switch (status) {
      'created' || 'searching' => 'Çekici teklifi bekleniyor',
      'offer_received' => 'Teklif geldi',
      'offer_accepted' => 'Teklif kabul edildi',
      'on_the_way' => 'Çekici yolda',
      'picked_up' => 'Araç yüklendi',
      'arrived' => 'Varış noktasına ulaşıldı',
      'completed' => 'Tamamlandı',
      'cancelled' => 'İptal edildi',
      _ => 'Durum güncelleniyor',
    };

String? nextTowingStatus(String status) => switch (status) {
      'offer_accepted' => 'on_the_way',
      'on_the_way' => 'picked_up',
      'picked_up' => 'arrived',
      'arrived' => 'completed',
      _ => null,
    };

class TowingRepository {
  TowingRepository({SupabaseClient? client}) : _override = client;

  final SupabaseClient? _override;

  SupabaseClient get _client =>
      _override ??
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));

  String get _uid =>
      _client.auth.currentUser?.id ??
      (throw StateError('Aktif Supabase oturumu bulunamadı.'));

  Future<void> createRequest({
    required String vehicleId,
    required String currentAddress,
    required String targetAddress,
    required String reason,
    String? description,
  }) =>
      _guard(() => _client.from('towing_requests').insert({
            'user_id': _uid,
            'vehicle_id': vehicleId,
            'current_address': currentAddress.trim(),
            'target_address': targetAddress.trim(),
            'reason': reason,
            'description': (description ?? '').trim().isEmpty
                ? null
                : description!.trim(),
            'status': 'created',
          }));

  Stream<List<TowingRequest>> watchRequests() => _client
      .from('towing_requests')
      .stream(primaryKey: ['id'])
      .eq('user_id', _uid)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(TowingRequest.fromMap).toList());

  Stream<List<TowingOffer>> watchOffers(String requestId) => _client
      .from('towing_offers')
      .stream(primaryKey: ['id'])
      .eq('request_id', requestId)
      .asyncMap((_) async {
        final rows = await _client.rpc('get_towing_offers',
            params: {'p_request_id': requestId}) as List;
        return rows
            .cast<Map<String, dynamic>>()
            .map(TowingOffer.fromMap)
            .toList();
      });

  Future<void> acceptOffer(String offerId) => _guard(() =>
      _client.rpc('accept_towing_offer', params: {'p_offer_id': offerId}));

  Future<List<TowingTask>> fetchTasks() async {
    final rows = await _client.rpc('list_towing_tasks') as List;
    return rows.cast<Map<String, dynamic>>().map(TowingTask.fromMap).toList();
  }

  Future<void> submitOffer(
          {required String requestId,
          required double price,
          required int etaMinutes}) =>
      _guard(() => _client.rpc('submit_towing_offer', params: {
            'p_request_id': requestId,
            'p_price': price,
            'p_eta_minutes': etaMinutes,
          }));

  Future<void> advance(String requestId, String status) =>
      _guard(() => _client.rpc('advance_towing_request',
          params: {'p_request_id': requestId, 'p_new_status': status}));

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      throw StateError(friendlyError(error));
    }
  }
}
