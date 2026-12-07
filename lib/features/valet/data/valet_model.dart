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
}
