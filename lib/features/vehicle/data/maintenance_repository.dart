import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'maintenance_record.dart';

class MaintenanceRepository {
  Stream<List<MaintenanceRecord>> watchRecords(String vehicleId) async* {
    await _requireOwner(vehicleId);
    yield* FirebaseFirestore.instance
        .collection('vehicles')
        .doc(vehicleId)
        .collection('maintenance_records')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(MaintenanceRecord.fromFirestore).toList());
  }

  Future<void> addRecord({
    required String vehicleId,
    required String category,
    required DateTime date,
    required int mileage,
    required String description,
    required String serviceName,
    required double cost,
    String? documentUrl,
  }) async {
    await _requireOwner(vehicleId);
    final vehicleRef = FirebaseFirestore.instance.collection('vehicles').doc(vehicleId);
    await vehicleRef
        .collection('maintenance_records')
        .add({
      'category': category,
      'date': Timestamp.fromDate(date),
      'mileage': mileage,
      'description': description,
      'serviceName': serviceName,
      'cost': cost,
      'documentUrl': documentUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await vehicleRef.update({
      'lastMaintenanceDate': Timestamp.fromDate(date),
      'lastMaintenanceMileage': mileage,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _requireOwner(String vehicleId) async {
    try {
      Firebase.app();
    } catch (_) {
      throw StateError('Firebase yapılandırması bulunamadı.');
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Aktif oturum bulunamadı.');
    final vehicle = await FirebaseFirestore.instance.collection('vehicles').doc(vehicleId).get();
    if (!vehicle.exists || vehicle.data()?['ownerUid'] != uid) {
      throw StateError('Bu araca erişim yetkiniz yok.');
    }
  }
}
