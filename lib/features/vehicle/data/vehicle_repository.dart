import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'vehicle_model.dart';

class VehicleRepository {
  bool get isConfigured {
    try { Firebase.app(); return true; } catch (_) { return false; }
  }

  String? get currentUid {
    try { return FirebaseAuth.instance.currentUser?.uid; } catch (_) { return null; }
  }

  Future<List<VehicleModel>> fetchVehicles() async {
    _requireReady();
    final snapshot = await FirebaseFirestore.instance.collection('vehicles').where('ownerUid', isEqualTo: currentUid).get();
    final vehicles = snapshot.docs.map(VehicleModel.fromFirestore).toList();
    vehicles.sort((a, b) => a.isDefault != b.isDefault ? (a.isDefault ? -1 : 1) : a.brand.compareTo(b.brand));
    return vehicles;
  }

  Future<VehicleModel> addVehicle(VehicleModel vehicle) async {
    _requireReady();
    final uid = currentUid!;
    final collection = FirebaseFirestore.instance.collection('vehicles');
    final doc = collection.doc();
    final data = vehicle.copyWith(ownerUid: uid).toFirestore()
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();
    final batch = FirebaseFirestore.instance.batch();
    if (vehicle.isDefault) {
      final defaults = await collection.where('ownerUid', isEqualTo: uid).where('isDefault', isEqualTo: true).get();
      for (final existing in defaults.docs) {
        batch.update(existing.reference, {'isDefault': false, 'updatedAt': FieldValue.serverTimestamp()});
      }
    }
    batch.set(doc, data);
    await batch.commit();
    return vehicle.copyWith(id: doc.id, ownerUid: uid);
  }

  Future<void> updateVehicle(VehicleModel vehicle) async {
    _requireReady();
    final uid = currentUid!;
    await _ownedVehicle(vehicle.id);
    final collection = FirebaseFirestore.instance.collection('vehicles');
    final batch = FirebaseFirestore.instance.batch();
    if (vehicle.isDefault) {
      final defaults = await collection.where('ownerUid', isEqualTo: uid).where('isDefault', isEqualTo: true).get();
      for (final existing in defaults.docs) {
        if (existing.id != vehicle.id) batch.update(existing.reference, {'isDefault': false, 'updatedAt': FieldValue.serverTimestamp()});
      }
    }
    batch.update(collection.doc(vehicle.id), {...vehicle.toFirestore(), 'ownerUid': uid, 'updatedAt': FieldValue.serverTimestamp()});
    await batch.commit();
  }

  Future<void> setDefaultVehicle(String vehicleId) async {
    _requireReady();
    await _ownedVehicle(vehicleId);
    final collection = FirebaseFirestore.instance.collection('vehicles');
    final defaults = await collection.where('ownerUid', isEqualTo: currentUid).where('isDefault', isEqualTo: true).get();
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in defaults.docs) {
      batch.update(doc.reference, {'isDefault': false});
    }
    batch.update(collection.doc(vehicleId), {'isDefault': true, 'updatedAt': FieldValue.serverTimestamp()});
    await batch.commit();
  }

  Future<void> updateMileage(String vehicleId, int mileage) async {
    _requireReady();
    await _ownedVehicle(vehicleId);
    await FirebaseFirestore.instance.collection('vehicles').doc(vehicleId).update({'mileage': mileage, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> updateHealthSchedule({
    required String vehicleId,
    DateTime? nextMaintenanceDate,
    int? nextMaintenanceMileage,
    DateTime? inspectionDueDate,
    DateTime? insuranceDueDate,
    DateTime? cascoDueDate,
  }) async {
    _requireReady();
    await _ownedVehicle(vehicleId);
    await FirebaseFirestore.instance.collection('vehicles').doc(vehicleId).update({
      'nextMaintenanceDate': nextMaintenanceDate == null ? null : Timestamp.fromDate(nextMaintenanceDate),
      'nextMaintenanceMileage': nextMaintenanceMileage,
      'inspectionDueDate': inspectionDueDate == null ? null : Timestamp.fromDate(inspectionDueDate),
      'insuranceDueDate': insuranceDueDate == null ? null : Timestamp.fromDate(insuranceDueDate),
      'cascoDueDate': cascoDueDate == null ? null : Timestamp.fromDate(cascoDueDate),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteVehicle(String vehicleId) async {
    _requireReady();
    await _ownedVehicle(vehicleId);
    await FirebaseFirestore.instance.collection('vehicles').doc(vehicleId).delete();
  }

  void _requireReady() {
    if (!isConfigured) throw StateError('Firebase yapılandırması eksik.');
    if (currentUid == null) throw StateError('Aktif oturum bulunamadı.');
  }

  Future<void> _ownedVehicle(String vehicleId) async {
    final snapshot = await FirebaseFirestore.instance.collection('vehicles').doc(vehicleId).get();
    if (!snapshot.exists || snapshot.data()?['ownerUid'] != currentUid) throw StateError('Bu araca erişim yetkiniz yok.');
  }
}
