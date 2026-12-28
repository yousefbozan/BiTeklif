import 'package:cloud_firestore/cloud_firestore.dart';

class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.ownerUid,
    required this.brand,
    required this.model,
    required this.modelYear,
    required this.plate,
    required this.fuelType,
    required this.transmission,
    required this.mileage,
    this.engineSize,
    this.imageUrl,
    this.createdAt,
    this.updatedAt,
    this.lastMaintenanceDate,
    this.lastMaintenanceMileage,
    this.nextMaintenanceDate,
    this.nextMaintenanceMileage,
    this.inspectionDueDate,
    this.insuranceDueDate,
    this.cascoDueDate,
    required this.isDefault,
  });

  final String id;
  final String ownerUid;
  final String brand;
  final String model;
  final String modelYear;
  final String plate;
  final String fuelType;
  final String transmission;
  final int mileage;
  final String? engineSize;
  final String? imageUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastMaintenanceDate;
  final int? lastMaintenanceMileage;
  final DateTime? nextMaintenanceDate;
  final int? nextMaintenanceMileage;
  final DateTime? inspectionDueDate;
  final DateTime? insuranceDueDate;
  final DateTime? cascoDueDate;
  final bool isDefault;

  String get title {
    final text = '$brand $model'.trim();
    return text.isEmpty ? 'Araç bilgisi eksik' : text;
  }

  String get plateLabel => plate.trim().isEmpty ? 'Plaka yok' : plate.trim();

  factory VehicleModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};
    return VehicleModel(
      id: snapshot.id,
      ownerUid: data['ownerUid'] as String? ?? '',
      brand: data['brand'] as String? ?? '',
      model: data['model'] as String? ?? '',
      modelYear: data['modelYear'] as String? ?? '',
      plate: data['plate'] as String? ?? '',
      fuelType: data['fuelType'] as String? ?? '',
      transmission: data['transmission'] as String? ?? '',
      mileage: (data['mileage'] as num?)?.toInt() ?? 0,
      engineSize: data['engineSize'] as String?,
      imageUrl: data['imageUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      lastMaintenanceDate: (data['lastMaintenanceDate'] as Timestamp?)?.toDate(),
      lastMaintenanceMileage: (data['lastMaintenanceMileage'] as num?)?.toInt(),
      nextMaintenanceDate: (data['nextMaintenanceDate'] as Timestamp?)?.toDate(),
      nextMaintenanceMileage: (data['nextMaintenanceMileage'] as num?)?.toInt(),
      inspectionDueDate: (data['inspectionDueDate'] as Timestamp?)?.toDate(),
      insuranceDueDate: (data['insuranceDueDate'] as Timestamp?)?.toDate(),
      cascoDueDate: (data['cascoDueDate'] as Timestamp?)?.toDate(),
      isDefault: data['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ownerUid': ownerUid,
      'brand': brand,
      'model': model,
      'modelYear': modelYear,
      'plate': plate,
      'fuelType': fuelType,
      'transmission': transmission,
      'mileage': mileage,
      'engineSize': engineSize,
      'imageUrl': imageUrl,
      'isDefault': isDefault,
      'lastMaintenanceDate': lastMaintenanceDate == null ? null : Timestamp.fromDate(lastMaintenanceDate!),
      'lastMaintenanceMileage': lastMaintenanceMileage,
      'nextMaintenanceDate': nextMaintenanceDate == null ? null : Timestamp.fromDate(nextMaintenanceDate!),
      'nextMaintenanceMileage': nextMaintenanceMileage,
      'inspectionDueDate': inspectionDueDate == null ? null : Timestamp.fromDate(inspectionDueDate!),
      'insuranceDueDate': insuranceDueDate == null ? null : Timestamp.fromDate(insuranceDueDate!),
      'cascoDueDate': cascoDueDate == null ? null : Timestamp.fromDate(cascoDueDate!),
    };
  }

  factory VehicleModel.fromSupabaseMap(Map<String, dynamic> data) {
    DateTime? parseDate(dynamic value) =>
        value is String ? DateTime.tryParse(value) : null;
    return VehicleModel(
      id: data['id'] as String? ?? '',
      ownerUid: data['owner_id'] as String? ?? '',
      brand: data['brand'] as String? ?? '',
      model: data['model'] as String? ?? '',
      modelYear: data['model_year']?.toString() ?? '',
      plate: data['plate'] as String? ?? '',
      fuelType: data['fuel_type'] as String? ?? '',
      transmission: data['transmission'] as String? ?? '',
      mileage: (data['mileage'] as num?)?.toInt() ?? 0,
      engineSize: data['engine'] as String?,
      createdAt: parseDate(data['created_at']),
      updatedAt: parseDate(data['updated_at']),
      lastMaintenanceDate: parseDate(data['last_maintenance_at']),
      lastMaintenanceMileage: (data['last_maintenance_mileage'] as num?)?.toInt(),
      nextMaintenanceDate: parseDate(data['next_maintenance_at']),
      nextMaintenanceMileage: (data['next_maintenance_mileage'] as num?)?.toInt(),
      inspectionDueDate: parseDate(data['inspection_due_at']),
      insuranceDueDate: parseDate(data['insurance_due_at']),
      cascoDueDate: parseDate(data['casco_due_at']),
      isDefault: data['is_default'] as bool? ?? false,
    );
  }

  /// Serializes vehicle fields for Supabase. [ownerId] must come from `auth.uid()`.
  Map<String, dynamic> toSupabaseMap({required String ownerId}) {
    final parsedYear = int.tryParse(modelYear.trim());
    final validYear =
        parsedYear != null && parsedYear >= 1886 && parsedYear <= 2200
            ? parsedYear
            : null;
    final cleanPlate = plate.trim();
    final cleanFuel = fuelType.trim();
    final cleanTransmission = transmission.trim();
    final cleanEngine = engineSize?.trim();
    return {
      'owner_id': ownerId,
      'brand': brand.trim(),
      'model': model.trim(),
      'model_year': validYear,
      'plate': cleanPlate.isEmpty ? null : cleanPlate,
      'fuel_type': cleanFuel.isEmpty ? null : cleanFuel,
      'transmission': cleanTransmission.isEmpty ? null : cleanTransmission,
      'engine': (cleanEngine == null || cleanEngine.isEmpty) ? null : cleanEngine,
      'mileage': mileage < 0 ? 0 : mileage,
      'is_default': isDefault,
      'last_maintenance_at': lastMaintenanceDate?.toUtc().toIso8601String(),
      'last_maintenance_mileage': lastMaintenanceMileage,
      'next_maintenance_at': nextMaintenanceDate?.toUtc().toIso8601String(),
      'next_maintenance_mileage': nextMaintenanceMileage,
      'inspection_due_at': inspectionDueDate?.toUtc().toIso8601String(),
      'insurance_due_at': insuranceDueDate?.toUtc().toIso8601String(),
      'casco_due_at': cascoDueDate?.toUtc().toIso8601String(),
    };
  }

  VehicleModel copyWith({
    String? id,
    String? ownerUid,
    String? brand,
    String? model,
    String? modelYear,
    String? plate,
    String? fuelType,
    String? transmission,
    int? mileage,
    String? engineSize,
    String? imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastMaintenanceDate,
    int? lastMaintenanceMileage,
    DateTime? nextMaintenanceDate,
    int? nextMaintenanceMileage,
    DateTime? inspectionDueDate,
    DateTime? insuranceDueDate,
    DateTime? cascoDueDate,
    bool? isDefault,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      modelYear: modelYear ?? this.modelYear,
      plate: plate ?? this.plate,
      fuelType: fuelType ?? this.fuelType,
      transmission: transmission ?? this.transmission,
      mileage: mileage ?? this.mileage,
      engineSize: engineSize ?? this.engineSize,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMaintenanceDate: lastMaintenanceDate ?? this.lastMaintenanceDate,
      lastMaintenanceMileage: lastMaintenanceMileage ?? this.lastMaintenanceMileage,
      nextMaintenanceDate: nextMaintenanceDate ?? this.nextMaintenanceDate,
      nextMaintenanceMileage: nextMaintenanceMileage ?? this.nextMaintenanceMileage,
      inspectionDueDate: inspectionDueDate ?? this.inspectionDueDate,
      insuranceDueDate: insuranceDueDate ?? this.insuranceDueDate,
      cascoDueDate: cascoDueDate ?? this.cascoDueDate,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
