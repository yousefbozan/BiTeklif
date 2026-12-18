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
}
