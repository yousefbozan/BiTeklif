import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

enum ServiceRequestStatus {
  draft,
  submitted,
  offersReceived,
  accepted,
  closed,
  cancelled
}

enum DeliveryPreference { selfDropOff, valet }

class ServiceRequestModel {
  const ServiceRequestModel(
      {required this.id,
      required this.userUid,
      required this.vehicleId,
      required this.serviceCategory,
      this.categoryId,
      required this.description,
      this.photoUrls = const [],
      this.preferredDate,
      this.timeSlot,
      this.mechanicIds = const [],
      required this.deliveryPreference,
      required this.status,
      this.selectedOfferId,
      this.createdAt});
  final String id;
  final String userUid;
  final String vehicleId;
  final String serviceCategory;
  final String? categoryId;
  final String description;
  final List<String> photoUrls;
  final DateTime? preferredDate;
  final String? timeSlot;
  final List<String> mechanicIds;
  final DeliveryPreference deliveryPreference;
  final ServiceRequestStatus status;
  final String? selectedOfferId;
  final DateTime? createdAt;

  factory ServiceRequestModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return ServiceRequestModel(
        id: snapshot.id,
        userUid: data['userUid'] as String? ?? '',
        vehicleId: data['vehicleId'] as String? ?? '',
        serviceCategory: data['serviceCategory'] as String? ?? '',
        description: data['description'] as String? ?? '',
        photoUrls: List<String>.from(data['photoUrls'] ?? const []),
        preferredDate: (data['preferredDate'] as Timestamp?)?.toDate(),
        timeSlot: data['timeSlot'] as String?,
        mechanicIds: List<String>.from(data['mechanicIds'] ?? const []),
        deliveryPreference: data['deliveryPreference'] == 'valet'
            ? DeliveryPreference.valet
            : DeliveryPreference.selfDropOff,
        status: ServiceRequestStatus.values.firstWhere(
            (item) => item.name == data['status'],
            orElse: () => ServiceRequestStatus.submitted),
        selectedOfferId: data['selectedOfferId'] as String?,
        createdAt: (data['createdAt'] as Timestamp?)?.toDate());
  }

  Map<String, dynamic> toFirestore() => {
        'userUid': userUid,
        'vehicleId': vehicleId,
        'serviceCategory': serviceCategory,
        'description': description,
        'photoUrls': photoUrls,
        'preferredDate':
            preferredDate == null ? null : Timestamp.fromDate(preferredDate!),
        'timeSlot': timeSlot,
        'mechanicIds': mechanicIds,
        'deliveryPreference': deliveryPreference.name,
        'status': status.name,
        'selectedOfferId': selectedOfferId,
        'createdAt': FieldValue.serverTimestamp()
      };

  static ServiceRequestStatus statusFromSupabase(String? raw) => switch (raw) {
        'draft' => ServiceRequestStatus.draft,
        'submitted' => ServiceRequestStatus.submitted,
        'quotes_received' => ServiceRequestStatus.offersReceived,
        'accepted' => ServiceRequestStatus.accepted,
        'completed' => ServiceRequestStatus.closed,
        'cancelled' => ServiceRequestStatus.cancelled,
        _ => ServiceRequestStatus.submitted,
      };

  static String deliveryPreferenceToSupabase(DeliveryPreference pref) =>
      pref == DeliveryPreference.valet ? 'valet' : 'self_drop_off';

  factory ServiceRequestModel.fromSupabaseMap(Map<String, dynamic> data) {
    DateTime? parseDate(dynamic value) =>
        value is String ? DateTime.tryParse(value) : null;
    return ServiceRequestModel(
      id: data['id'] as String? ?? '',
      userUid: data['customer_id'] as String? ?? '',
      vehicleId: data['vehicle_id'] as String? ?? '',
      serviceCategory: (data['category_name'] ?? data['category_id']) as String? ?? '',
      categoryId: data['category_id'] as String?,
      description: data['description'] as String? ?? '',
      photoUrls: const [],
      preferredDate: parseDate(data['preferred_at']),
      deliveryPreference: data['delivery_preference'] == 'valet'
          ? DeliveryPreference.valet
          : DeliveryPreference.selfDropOff,
      status: statusFromSupabase(data['status'] as String?),
      createdAt: parseDate(data['created_at']),
    );
  }

  /// Serializes draft insert payload for Supabase. [customerId] must come from `auth.uid()`.
  Map<String, dynamic> toSupabaseDraftMap({
    required String customerId,
    required String categoryId,
  }) {
    return {
      'customer_id': customerId,
      'vehicle_id': vehicleId.trim(),
      'category_id': categoryId.trim(),
      'description': description.trim(),
      'preferred_at': preferredDate?.toUtc().toIso8601String(),
      'delivery_preference': deliveryPreferenceToSupabase(deliveryPreference),
      'status': 'draft',
    };
  }
}

class ServiceCategory {
  const ServiceCategory(
      {required this.id, required this.name, this.description});

  final String id;
  final String name;
  final String? description;

  factory ServiceCategory.fromMap(Map<String, dynamic> data) => ServiceCategory(
        id: data['id'] as String,
        name: data['name'] as String? ?? '',
        description: data['description'] as String?,
      );
}

/// A picked image, already read into memory and checked for type and size.
class RequestPhoto {
  const RequestPhoto(
      {required this.bytes, required this.extension, required this.mimeType});

  final Uint8List bytes;
  final String extension;
  final String mimeType;
}

class ServiceOfferModel {
  const ServiceOfferModel(
      {required this.id,
      required this.requestId,
      required this.mechanicId,
      required this.mechanicName,
      this.businessName,
      this.mechanicRating,
      this.reviewCount,
      required this.price,
      required this.durationMinutes,
      required this.description,
      this.validUntil,
      required this.status});
  final String id;
  final String requestId;
  final String mechanicId;
  final String mechanicName;
  final String? businessName;
  final double? mechanicRating;
  final int? reviewCount;
  final double price;
  final int durationMinutes;
  final String description;
  final DateTime? validUntil;
  final String status;

  factory ServiceOfferModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return ServiceOfferModel(
        id: snapshot.id,
        requestId: data['requestId'] as String? ?? '',
        mechanicId: data['mechanicId'] as String? ?? '',
        mechanicName: data['mechanicName'] as String? ?? '',
        mechanicRating: (data['mechanicRating'] as num?)?.toDouble(),
        reviewCount: (data['reviewCount'] as num?)?.toInt(),
        price: (data['price'] as num?)?.toDouble() ?? 0,
        durationMinutes: (data['durationMinutes'] as num?)?.toInt() ?? 0,
        description: data['description'] as String? ?? '',
        validUntil: (data['validUntil'] as Timestamp?)?.toDate(),
        status: data['status'] as String? ?? 'pending');
  }

  factory ServiceOfferModel.fromSupabaseMap(Map<String, dynamic> data) {
    final validUntilRaw = data['valid_until'];
    return ServiceOfferModel(
      id: data['id'] as String? ?? '',
      requestId: data['request_id'] as String? ?? '',
      mechanicId: data['mechanic_id'] as String? ?? '',
      mechanicName: (data['mechanic_name'] ?? data['business_name']) as String? ?? '',
      businessName: data['business_name'] as String?,
      mechanicRating: (data['mechanic_rating'] as num?)?.toDouble(),
      reviewCount: (data['review_count'] as num?)?.toInt(),
      price: (data['amount'] as num?)?.toDouble() ?? 0,
      durationMinutes: (data['duration_minutes'] as num?)?.toInt() ?? 0,
      description: data['description'] as String? ?? '',
      validUntil: validUntilRaw is String ? DateTime.tryParse(validUntilRaw) : null,
      status: data['status'] as String? ?? 'offered',
    );
  }
}

String requestStatusLabel(ServiceRequestStatus status) => switch (status) {
      ServiceRequestStatus.draft => 'Taslak, henüz gönderilmedi',
      ServiceRequestStatus.submitted => 'İşletmelerden teklif bekleniyor',
      ServiceRequestStatus.offersReceived => 'Teklifler hazır',
      ServiceRequestStatus.accepted => 'Teklif kabul edildi',
      ServiceRequestStatus.closed => 'Tamamlandı',
      ServiceRequestStatus.cancelled => 'İptal edildi',
    };
