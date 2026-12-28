import 'package:cloud_firestore/cloud_firestore.dart';

enum ValetStatus {
  awaitingAssignment,
  assigned,
  onTheWay,
  arrived,
  pickedUp,
  goingToService,
  deliveredToService,
  serviceCompleted,
  awaitingReturn,
  returning,
  reachedCustomer,
  returned
}

class ValetReservation {
  const ValetReservation(
      {required this.id,
      required this.userUid,
      required this.vehicleId,
      this.requestId,
      required this.pickupAddress,
      this.pickupNote,
      this.contactPhone,
      required this.serviceAddress,
      required this.scheduledAt,
      required this.fee,
      required this.status,
      this.assigneeId,
      this.pickupMileage,
      this.returnMileage,
      this.pickupPhotos = const [],
      this.returnPhotos = const [],
      this.keyHandedOver = false,
      this.customerConfirmed = false});
  final String id, userUid, vehicleId, pickupAddress, serviceAddress;
  final String? requestId, pickupNote, contactPhone, assigneeId;
  final DateTime scheduledAt;
  final double fee;
  final ValetStatus status;
  final int? pickupMileage, returnMileage;
  final List<String> pickupPhotos, returnPhotos;
  final bool keyHandedOver, customerConfirmed;

  factory ValetReservation.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ValetReservation(
        id: doc.id,
        userUid: data['userUid'] as String? ?? '',
        vehicleId: data['vehicleId'] as String? ?? '',
        requestId: data['requestId'] as String?,
        pickupAddress: data['pickupAddress'] as String? ?? '',
        pickupNote: data['pickupNote'] as String?,
        contactPhone: data['contactPhone'] as String?,
        serviceAddress: data['serviceAddress'] as String? ?? '',
        scheduledAt:
            (data['scheduledAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        fee: (data['fee'] as num?)?.toDouble() ?? 0,
        status: ValetStatus.values.firstWhere(
            (item) => item.name == data['status'],
            orElse: () => ValetStatus.awaitingAssignment),
        assigneeId: data['assigneeId'] as String?,
        pickupMileage: (data['pickupMileage'] as num?)?.toInt(),
        returnMileage: (data['returnMileage'] as num?)?.toInt(),
        pickupPhotos: List<String>.from(data['pickupPhotos'] ?? const []),
        returnPhotos: List<String>.from(data['returnPhotos'] ?? const []),
        keyHandedOver: data['keyHandedOver'] as bool? ?? false,
        customerConfirmed: data['customerConfirmed'] as bool? ?? false);
  }

  Map<String, dynamic> toFirestore() => {
        'userUid': userUid,
        'vehicleId': vehicleId,
        'requestId': requestId,
        'pickupAddress': pickupAddress,
        'pickupNote': pickupNote,
        'contactPhone': contactPhone,
        'serviceAddress': serviceAddress,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'fee': fee,
        'status': status.name,
        'assigneeId': assigneeId,
        'pickupMileage': pickupMileage,
        'returnMileage': returnMileage,
        'pickupPhotos': pickupPhotos,
        'returnPhotos': returnPhotos,
        'keyHandedOver': keyHandedOver,
        'customerConfirmed': customerConfirmed,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp()
      };

  static ValetStatus statusFromSupabase(String? raw) => switch (raw) {
        'created' => ValetStatus.awaitingAssignment,
        'assigned' => ValetStatus.assigned,
        'picked_up' => ValetStatus.pickedUp,
        'inspection_started' => ValetStatus.goingToService,
        'passed' || 'failed' => ValetStatus.serviceCompleted,
        'returning' => ValetStatus.returning,
        'delivered' => ValetStatus.returned,
        _ => ValetStatus.awaitingAssignment,
      };

  factory ValetReservation.fromSupabaseMap(Map<String, dynamic> data) {
    final createdRaw = data['created_at'];
    return ValetReservation(
      id: data['id'] as String? ?? '',
      userUid: data['user_id'] as String? ?? '',
      vehicleId: data['vehicle_id'] as String? ?? '',
      pickupAddress: data['pickup_address'] as String? ?? '',
      serviceAddress: data['inspection_center'] as String? ?? '',
      scheduledAt:
          createdRaw is String ? (DateTime.tryParse(createdRaw) ?? DateTime.now()) : DateTime.now(),
      fee: (data['valet_fee'] as num?)?.toDouble() ?? 0,
      status: statusFromSupabase(data['status'] as String?),
    );
  }

  /// Serializes insert payload for `public.inspection_valet_requests`.
  /// [userId] must come from `auth.uid()`.
  Map<String, dynamic> toSupabaseInspectionInsertMap({
    required String userId,
    String? validatedVehicleId,
  }) {
    return {
      'user_id': userId,
      'vehicle_id': validatedVehicleId,
      'pickup_address': pickupAddress.trim(),
      'inspection_center': serviceAddress.trim(),
      'valet_fee': fee < 0 ? 0 : fee,
      'status': 'created',
    };
  }
}

class TransportReservation {
  const TransportReservation(
      {required this.id,
      required this.userUid,
      required this.valetReservationId,
      required this.destinationAddress,
      required this.scheduledAt,
      required this.estimatedFee,
      required this.status});
  final String id, userUid, valetReservationId, destinationAddress, status;
  final DateTime scheduledAt;
  final double estimatedFee;

  /// Serializes insert payload for `public.towing_requests`.
  /// [userId] must come from `auth.uid()`.
  Map<String, dynamic> toSupabaseTowingInsertMap({
    required String userId,
    String currentAddress = 'Mevcut Konum',
  }) {
    return {
      'user_id': userId,
      'current_address': currentAddress.trim().isEmpty
          ? 'Mevcut Konum'
          : currentAddress.trim(),
      'target_address': destinationAddress.trim(),
      'reason': 'valet_transport',
      'description':
          'valet_reservation_id=${valetReservationId.trim()};scheduled_at=${scheduledAt.toUtc().toIso8601String()}',
      'status': 'created',
    };
  }
}
