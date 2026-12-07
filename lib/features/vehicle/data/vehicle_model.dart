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
  final bool isDefault;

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
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
