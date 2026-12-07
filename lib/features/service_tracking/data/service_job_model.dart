class ServiceJobModel {
  const ServiceJobModel(
      {required this.id,
      required this.vehicleId,
      required this.businessId,
      required this.status,
      this.vehicleLabel,
      this.businessName,
      this.estimatedDeliveryAt,
      this.acceptedPrice});
  final String id;
  final String vehicleId;
  final String businessId;
  final String status;
  final String? vehicleLabel;
  final String? businessName;
  final DateTime? estimatedDeliveryAt;
  final double? acceptedPrice;

  factory ServiceJobModel.fromMap(Map<String, dynamic> data) => ServiceJobModel(
      id: data['id'] as String,
      vehicleId: data['vehicle_id'] as String,
      businessId: data['business_id'] as String,
      status: data['status'] as String? ?? 'service_approved',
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
