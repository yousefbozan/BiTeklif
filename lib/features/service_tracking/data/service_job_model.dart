class ServiceJobModel {
  const ServiceJobModel(
      {required this.id,
      required this.vehicleId,
      required this.businessId,
      required this.status,
      this.customerId = '',
      this.mechanicProfileId,
      this.vehicleLabel,
      this.businessName,
      this.estimatedDeliveryAt,
      this.acceptedPrice});
  final String id;
  final String vehicleId;
  final String businessId;
  final String status;
  final String customerId;
  final String? mechanicProfileId;
  final String? vehicleLabel;
  final String? businessName;
  final DateTime? estimatedDeliveryAt;
  final double? acceptedPrice;

  factory ServiceJobModel.fromMap(Map<String, dynamic> data) => ServiceJobModel(
      id: data['id'] as String,
      vehicleId: data['vehicle_id'] as String,
      businessId: data['business_id'] as String,
      status: data['status'] as String? ?? 'service_approved',
      customerId: data['customer_id'] as String? ?? '',
      mechanicProfileId: data['mechanic_profile_id'] as String?,
      vehicleLabel: data['vehicle_label'] as String?,
      businessName: data['business_name'] as String?,
      estimatedDeliveryAt: data['estimated_delivery_at'] == null
          ? null
          : DateTime.tryParse(data['estimated_delivery_at'].toString()),
      acceptedPrice: (data['accepted_price'] as num?)?.toDouble());
}

class ServiceJobStatusEvent {
  const ServiceJobStatusEvent(
      {required this.id,
      required this.status,
      required this.description,
      required this.createdAt,
      this.actorName,
      this.photoUrls = const []});
  final String id;
  final String status;
  final String description;
  final DateTime createdAt;
  final String? actorName;
  final List<String> photoUrls;
  factory ServiceJobStatusEvent.fromMap(Map<String, dynamic> data) =>
      ServiceJobStatusEvent(
          id: data['id'] as String,
          status: data['status'] as String,
          description: data['description'] as String? ?? '',
          createdAt: DateTime.tryParse(data['created_at'].toString()) ??
              DateTime.now(),
          actorName: data['actor_name'] as String?,
          photoUrls: List<String>.from(data['photo_urls'] ?? const []));
}

class ServiceJobApproval {
  const ServiceJobApproval(
      {required this.id,
      required this.description,
      required this.additionalCost,
      required this.status});

  final String id;
  final String description;
  final double additionalCost;
  final String status;

  bool get isPending => status == 'pending';

  factory ServiceJobApproval.fromMap(Map<String, dynamic> data) =>
      ServiceJobApproval(
          id: data['id'] as String,
          description: data['description'] as String? ?? '',
          additionalCost: (data['additional_cost'] as num?)?.toDouble() ?? 0,
          status: data['status'] as String? ?? 'pending');
}

String serviceJobStatusLabel(String status) => switch (status) {
      'service_approved' => 'Servis onaylandı',
      'arrived_at_service' => 'Araç servise ulaştı',
      'vehicle_checked_in' => 'Araç kabul edildi',
      'initial_inspection' => 'İlk inceleme yapılıyor',
      'diagnosis_complete' => 'Arıza tespiti tamamlandı',
      'approval_required' => 'Ek işlem için müşteri onayı bekleniyor',
      'repair_started' => 'Onarım başladı',
      'parts_waiting' => 'Parça bekleniyor',
      'repair_complete' => 'Onarım tamamlandı',
      'final_check' => 'Son kontrol yapılıyor',
      'ready_for_delivery' => 'Teslime hazır',
      'delivered_to_customer' => 'Müşteriye teslim edildi',
      _ => 'Durum güncelleniyor',
    };

/// The next steps `advance_service_job` accepts from [status]. The final
/// hand-over is left to the customer's own confirmation.
List<String> nextServiceJobStatuses(String status, {String? approval}) =>
    switch (status) {
      'service_approved' => const ['arrived_at_service'],
      'arrived_at_service' => const ['vehicle_checked_in'],
      'vehicle_checked_in' => const ['initial_inspection'],
      'initial_inspection' => const ['diagnosis_complete'],
      'diagnosis_complete' => const ['repair_started', 'approval_required'],
      'approval_required' => switch (approval) {
          'approved' => const ['repair_started'],
          'rejected' => const ['repair_complete'],
          _ => const [],
        },
      'repair_started' => const ['repair_complete', 'parts_waiting'],
      'parts_waiting' => const ['repair_started'],
      'repair_complete' => const ['final_check'],
      'final_check' => const ['ready_for_delivery'],
      _ => const [],
    };
