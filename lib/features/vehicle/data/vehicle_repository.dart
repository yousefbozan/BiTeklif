import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase/supabase_config.dart';
import 'vehicle_model.dart';

class VehicleRepository {
  VehicleRepository({bool? useSupabase, SupabaseClient? supabaseClient})
      : useSupabase = useSupabase ?? SupabaseConfig.useSupabaseVehicles,
        _supabaseClientOverride = supabaseClient;

  final bool useSupabase;
  final SupabaseClient? _supabaseClientOverride;

  SupabaseClient? get _supabaseClient =>
      _supabaseClientOverride ?? SupabaseConfig.client;

  bool get isConfigured {
    if (useSupabase) return _supabaseClient != null;
    try { Firebase.app(); return true; } catch (_) { return false; }
  }

  String? get currentUid {
    if (useSupabase) {
      try { return _supabaseClient?.auth.currentUser?.id; } catch (_) { return null; }
    }
    try { return FirebaseAuth.instance.currentUser?.uid; } catch (_) { return null; }
  }

  Future<List<VehicleModel>> fetchVehicles() async {
    _requireReady();
    if (useSupabase) {
      final uid = currentUid!;
      final rows = await _supabaseClient!
          .from('vehicles')
          .select()
          .eq('owner_id', uid)
          .order('is_default', ascending: false)
          .order('brand', ascending: true);
      return (rows as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(VehicleModel.fromSupabaseMap)
          .toList();
    }
    final snapshot = await FirebaseFirestore.instance.collection('vehicles').where('ownerUid', isEqualTo: currentUid).get();
    final vehicles = snapshot.docs.map(VehicleModel.fromFirestore).toList();
    vehicles.sort((a, b) => a.isDefault != b.isDefault ? (a.isDefault ? -1 : 1) : a.brand.compareTo(b.brand));
    return vehicles;
  }

  /// Null when the vehicle does not exist or belongs to someone else.
  Future<VehicleModel?> fetchVehicle(String id) async {
    for (final vehicle in await fetchVehicles()) {
      if (vehicle.id == id) return vehicle;
    }
    return null;
  }

  Future<VehicleModel> addVehicle(VehicleModel vehicle) async {
    _requireReady();
    final uid = currentUid!;
    if (useSupabase) {
      final client = _supabaseClient!;
      if (vehicle.isDefault) {
        await client
            .from('vehicles')
            .update({'is_default': false})
            .eq('owner_id', uid)
            .eq('is_default', true);
      }
      final payload = vehicle.toSupabaseMap(ownerId: uid);
      final inserted = await client
          .from('vehicles')
          .insert(payload)
          .select()
          .single();
      return VehicleModel.fromSupabaseMap(inserted);
    }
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
    if (useSupabase) {
      await _ownedSupabaseVehicle(vehicle.id, uid);
      final client = _supabaseClient!;
      if (vehicle.isDefault) {
        await client
            .from('vehicles')
            .update({'is_default': false})
            .eq('owner_id', uid)
            .eq('is_default', true)
            .neq('id', vehicle.id);
      }
      final payload = vehicle.toSupabaseMap(ownerId: uid)
        ..['updated_at'] = DateTime.now().toUtc().toIso8601String();
      await client
          .from('vehicles')
          .update(payload)
          .eq('id', vehicle.id)
          .eq('owner_id', uid);
      return;
    }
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
    if (useSupabase) {
      final uid = currentUid!;
      await _ownedSupabaseVehicle(vehicleId, uid);
      final client = _supabaseClient!;
      await client
          .from('vehicles')
          .update({'is_default': false})
          .eq('owner_id', uid)
          .eq('is_default', true)
          .neq('id', vehicleId);
      await client
          .from('vehicles')
          .update({
            'is_default': true,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', vehicleId)
          .eq('owner_id', uid);
      return;
    }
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
    if (useSupabase) {
      final uid = currentUid!;
      await _ownedSupabaseVehicle(vehicleId, uid);
      await _supabaseClient!
          .from('vehicles')
          .update({
            'mileage': mileage < 0 ? 0 : mileage,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', vehicleId)
          .eq('owner_id', uid);
      return;
    }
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
    if (useSupabase) {
      final uid = currentUid!;
      await _ownedSupabaseVehicle(vehicleId, uid);
      await _supabaseClient!
          .from('vehicles')
          .update({
            'next_maintenance_at': nextMaintenanceDate?.toUtc().toIso8601String(),
            'next_maintenance_mileage': nextMaintenanceMileage,
            'inspection_due_at': inspectionDueDate?.toUtc().toIso8601String(),
            'insurance_due_at': insuranceDueDate?.toUtc().toIso8601String(),
            'casco_due_at': cascoDueDate?.toUtc().toIso8601String(),
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', vehicleId)
          .eq('owner_id', uid);
      return;
    }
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
    if (useSupabase) {
      final uid = currentUid!;
      await _ownedSupabaseVehicle(vehicleId, uid);
      await _supabaseClient!
          .from('vehicles')
          .delete()
          .eq('id', vehicleId)
          .eq('owner_id', uid);
      return;
    }
    await _ownedVehicle(vehicleId);
    await FirebaseFirestore.instance.collection('vehicles').doc(vehicleId).delete();
  }

  void _requireReady() {
    if (useSupabase) {
      if (_supabaseClient == null) {
        throw StateError('Supabase yapılandırması eksik.');
      }
      if (currentUid == null) {
        throw StateError('Aktif Supabase oturumu bulunamadı.');
      }
      return;
    }
    if (!isConfigured) throw StateError('Firebase yapılandırması eksik.');
    if (currentUid == null) throw StateError('Aktif oturum bulunamadı.');
  }

  Future<void> _ownedSupabaseVehicle(String vehicleId, String uid) async {
    final row = await _supabaseClient!
        .from('vehicles')
        .select('id')
        .eq('id', vehicleId)
        .eq('owner_id', uid)
        .maybeSingle();
    if (row == null) throw StateError('Bu araca erişim yetkiniz yok.');
  }

  Future<void> _ownedVehicle(String vehicleId) async {
    final snapshot = await FirebaseFirestore.instance.collection('vehicles').doc(vehicleId).get();
    if (!snapshot.exists || snapshot.data()?['ownerUid'] != currentUid) throw StateError('Bu araca erişim yetkiniz yok.');
  }
}
