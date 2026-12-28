import 'package:cloud_firestore/cloud_firestore.dart';

class MaintenanceRecord {
  const MaintenanceRecord({
    required this.id,
    required this.category,
    required this.date,
    required this.mileage,
    required this.description,
    required this.serviceName,
    required this.cost,
    this.documentUrl,
  });

  final String id;
  final String category;
  final DateTime date;
  final int mileage;
  final String description;
  final String serviceName;
  final double cost;
  final String? documentUrl;

  factory MaintenanceRecord.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return MaintenanceRecord(
      id: doc.id,
      category: data['category'] as String? ?? 'Periyodik bakım',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      mileage: (data['mileage'] as num?)?.toInt() ?? 0,
      description: data['description'] as String? ?? '',
      serviceName: data['serviceName'] as String? ?? '',
      cost: (data['cost'] as num?)?.toDouble() ?? 0,
      documentUrl: data['documentUrl'] as String?,
    );
  }

  factory MaintenanceRecord.fromSupabaseMap(Map<String, dynamic> data) {
    return MaintenanceRecord(
      id: data['id'] as String? ?? '',
      category: data['category'] as String? ?? 'Periyodik bakım',
      date: DateTime.tryParse(data['serviced_at'] as String? ?? '') ??
          DateTime.now(),
      mileage: (data['mileage'] as num?)?.toInt() ?? 0,
      description: data['description'] as String? ?? '',
      serviceName: data['service_provider_name'] as String? ?? '',
      cost: (data['cost'] as num?)?.toDouble() ?? 0,
      documentUrl: null,
    );
  }

  static Map<String, dynamic> toSupabaseInsertMap({
    required String vehicleId,
    required String category,
    required DateTime date,
    required int mileage,
    required String description,
    required String serviceName,
    required double cost,
  }) {
    final cleanProvider = serviceName.trim();
    return {
      'vehicle_id': vehicleId,
      'category': category.trim(),
      'serviced_at': date.toUtc().toIso8601String(),
      'mileage': mileage < 0 ? 0 : mileage,
      'description': description.trim(),
      'service_provider_name': cleanProvider.isEmpty ? null : cleanProvider,
      'cost': cost < 0 ? 0 : cost,
      'currency': 'TRY',
    };
  }
}
