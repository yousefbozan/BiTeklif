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
      this.createdAt,
      required this.fee,
      required this.status,
      this.rawStatus,
      this.assigneeId,
      this.pickupMileage,
      this.returnMileage,
      this.pickupPhotos = const [],
      this.returnPhotos = const [],
      this.keyHandedOver = false,
      this.customerConfirmed = false});
  final String id, userUid, vehicleId, pickupAddress, serviceAddress;
  final String? requestId, pickupNote, contactPhone, assigneeId;

  /// Null for older requests that were saved without a pickup time.
  final DateTime? scheduledAt;
  final DateTime? createdAt;
  final double fee;
  final ValetStatus status;

  /// The exact database status; several of them share one [status].
  final String? rawStatus;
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
            (data['scheduledAt'] as Timestamp?)?.toDate(),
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
        'scheduledAt':
            scheduledAt == null ? null : Timestamp.fromDate(scheduledAt!),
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
    DateTime? parseDate(dynamic value) =>
        value is String ? DateTime.tryParse(value) : null;
    return ValetReservation(
      id: data['id'] as String? ?? '',
      userUid: data['user_id'] as String? ?? '',
      vehicleId: data['vehicle_id'] as String? ?? '',
      pickupAddress: data['pickup_address'] as String? ?? '',
      serviceAddress: data['inspection_center'] as String? ?? '',
      requestId: data['service_request_id'] as String?,
      pickupNote: data['pickup_note'] as String?,
      contactPhone: data['contact_phone'] as String?,
      scheduledAt: parseDate(data['scheduled_at']),
      createdAt: parseDate(data['created_at']),
      // Fees are set by the operator on the server, never by the client.
      fee: [data['inspection_fee'], data['valet_fee'], data['extra_fee']]
          .whereType<num>()
          .fold<double>(0, (total, value) => total + value),
      status: statusFromSupabase(data['status'] as String?),
      rawStatus: data['status'] as String?,
    );
  }

  /// Serializes insert payload for `public.inspection_valet_requests`.
  /// [userId] must come from `auth.uid()`.
  Map<String, dynamic> toSupabaseInspectionInsertMap({
    required String userId,
    String? validatedVehicleId,
  }) {
    String? clean(String? value) =>
        (value ?? '').trim().isEmpty ? null : value!.trim();
    return {
      'user_id': userId,
      'vehicle_id': validatedVehicleId,
      'pickup_address': pickupAddress.trim(),
      'inspection_center': serviceAddress.trim(),
      'scheduled_at': scheduledAt?.toUtc().toIso8601String(),
      'contact_phone': clean(contactPhone),
      'pickup_note': clean(pickupNote),
      'service_request_id': requestId,
      'status': 'created',
    };
  }
}

/// Legacy Firestore `transportReservations` document, kept for the
/// `USE_SUPABASE_VALET=false` rollback. Live towing uses `TowingRepository`.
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

/// What the driver recorded at pickup or return.
class VehicleHandover {
  const VehicleHandover({
    required this.id,
    required this.isPickup,
    required this.requestId,
    required this.customerConfirmed,
    this.mileage,
    this.fuelLevel,
    this.damageNotes,
    this.staffName,
    this.createdAt,
  });

  final String id;
  final bool isPickup;
  final String? requestId;
  final bool customerConfirmed;
  final int? mileage;
  final String? fuelLevel;
  final String? damageNotes;
  final String? staffName;
  final DateTime? createdAt;

  factory VehicleHandover.fromMap(Map<String, dynamic> data) {
    final assignment = data['valet_assignments'];
    return VehicleHandover(
      id: data['id'] as String,
      isPickup: data['handover_type'] == 'pickup',
      requestId: assignment is Map
          ? assignment['inspection_request_id'] as String?
          : null,
      customerConfirmed: data['customer_confirmed'] as bool? ?? false,
      mileage: (data['mileage'] as num?)?.toInt(),
      fuelLevel: data['fuel_level'] as String?,
      damageNotes: data['damage_notes'] as String?,
      staffName: data['staff_name'] as String?,
      createdAt: DateTime.tryParse(data['created_at'] as String? ?? ''),
    );
  }
}

/// A row of `list_valet_tasks()`: an open request or one of the caller's own.
class ValetTask {
  const ValetTask({
    required this.id,
    required this.status,
    required this.pickupAddress,
    required this.destination,
    required this.isMine,
    this.scheduledAt,
    this.vehicleLabel,
    this.plate,
    this.contactPhone,
    this.pickupNote,
    this.pickupMileage,
  });

  /// The database status, e.g. `picked_up`.
  final String id, status, pickupAddress, destination;
  final bool isMine;
  final DateTime? scheduledAt;
  final String? vehicleLabel, plate, contactPhone, pickupNote;
  final int? pickupMileage;

  bool get isFinished => status == 'delivered' || status == 'cancelled';

  factory ValetTask.fromMap(Map<String, dynamic> data) => ValetTask(
        id: data['id'] as String,
        status: data['status'] as String? ?? 'created',
        pickupAddress: data['pickup_address'] as String? ?? '',
        destination: data['destination'] as String? ?? '',
        isMine: data['is_mine'] as bool? ?? false,
        scheduledAt: DateTime.tryParse(data['scheduled_at'] as String? ?? ''),
        vehicleLabel: data['vehicle_label'] as String?,
        plate: data['plate'] as String?,
        contactPhone: data['contact_phone'] as String?,
        pickupNote: data['pickup_note'] as String?,
        pickupMileage: (data['pickup_mileage'] as num?)?.toInt(),
      );
}

String valetStatusLabel(String status) => switch (status) {
      'created' => 'Vale bekleniyor',
      'assigned' => 'Vale görevlisi atandı',
      'picked_up' => 'Araç teslim alındı',
      'inspection_started' => 'Araç istasyonda / serviste',
      'passed' => 'İşlem olumlu tamamlandı',
      'failed' => 'İşlem tamamlandı, eksik bulundu',
      'returning' => 'Araç geri getiriliyor',
      'delivered' => 'Araç teslim edildi',
      'cancelled' => 'İptal edildi',
      _ => 'Durum güncelleniyor',
    };

/// Steps accepted by `advance_valet_request` (pickup and return have their own
/// confirmation forms).
List<String> nextValetStatuses(String status) => switch (status) {
      'picked_up' => const ['inspection_started', 'returning'],
      'inspection_started' => const ['passed', 'failed'],
      'passed' || 'failed' => const ['returning'],
      _ => const [],
    };
