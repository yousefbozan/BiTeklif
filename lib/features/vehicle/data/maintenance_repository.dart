import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import 'maintenance_record.dart';

class MaintenanceRepository {
  MaintenanceRepository({bool? useSupabase, SupabaseClient? supabaseClient})
      : useSupabase = useSupabase ?? SupabaseConfig.useSupabaseVehicles,
        _supabaseClientOverride = supabaseClient;

  final bool useSupabase;
  final SupabaseClient? _supabaseClientOverride;

  SupabaseClient? get _supabaseClient =>
      _supabaseClientOverride ?? SupabaseConfig.client;

  Stream<List<MaintenanceRecord>> watchRecords(String vehicleId) async* {
    if (useSupabase) {
      await _requireSupabaseOwner(vehicleId);
      yield* _supabaseClient!
          .from('maintenance_records')
          .stream(primaryKey: ['id'])
          .eq('vehicle_id', vehicleId)
          .order('serviced_at', ascending: false)
          .map((rows) => rows.map(MaintenanceRecord.fromSupabaseMap).toList());
      return;
    }
    await _requireOwner(vehicleId);
    yield* FirebaseFirestore.instance
        .collection('vehicles')
        .doc(vehicleId)
        .collection('maintenance_records')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(MaintenanceRecord.fromFirestore).toList());
  }

  /// Returns the id of the new record.
  Future<String> addRecord({
    required String vehicleId,
    required String category,
    required DateTime date,
    required int mileage,
    required String description,
    required String serviceName,
    required double cost,
    String? documentUrl,
  }) async {
    if (useSupabase) {
      final uid = await _requireSupabaseOwner(vehicleId);
      final client = _supabaseClient!;
      final record = await client.from('maintenance_records').insert(
            MaintenanceRecord.toSupabaseInsertMap(
              vehicleId: vehicleId,
              category: category,
              date: date,
              mileage: mileage,
              description: description,
              serviceName: serviceName,
              cost: cost,
            ),
          ).select('id').single();
      await client
          .from('vehicles')
          .update({
            'last_maintenance_at': date.toUtc().toIso8601String(),
            'last_maintenance_mileage': mileage < 0 ? 0 : mileage,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', vehicleId)
          .eq('owner_id', uid)
          // A back-dated record must not replace a more recent maintenance.
          .or('last_maintenance_at.is.null,'
              'last_maintenance_at.lte.${date.toUtc().toIso8601String()}');
      return record['id'] as String;
    }
    await _requireOwner(vehicleId);
    final vehicleRef = FirebaseFirestore.instance.collection('vehicles').doc(vehicleId);
    final record = await vehicleRef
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
    return record.id;
  }

  Future<String> _requireSupabaseOwner(String vehicleId) async {
    final client = _supabaseClient;
    if (client == null) {
      throw StateError('Supabase yapılandırması eksik.');
    }
    final uid = client.auth.currentUser?.id;
    if (uid == null) {
      throw StateError('Aktif Supabase oturumu bulunamadı.');
    }
    final vehicle = await client
        .from('vehicles')
        .select('id')
        .eq('id', vehicleId)
        .eq('owner_id', uid)
        .maybeSingle();
    if (vehicle == null) {
      throw StateError('Bu araca erişim yetkiniz yok.');
    }
    return uid;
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
