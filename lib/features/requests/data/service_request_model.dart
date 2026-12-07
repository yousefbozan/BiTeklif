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
}

class ServiceOfferModel {
  const ServiceOfferModel(
      {required this.id,
      required this.requestId,
      required this.mechanicId,
      required this.mechanicName,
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
}
