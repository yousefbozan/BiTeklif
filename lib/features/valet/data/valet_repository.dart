import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/supabase/supabase_config.dart';
import 'valet_model.dart';

class ValetRepository {
  ValetRepository({bool? useSupabase, SupabaseClient? supabaseClient})
      : useSupabase = useSupabase ?? SupabaseConfig.useSupabaseValet,
        _supabaseClientOverride = supabaseClient;

  final bool useSupabase;
  final SupabaseClient? _supabaseClientOverride;

  SupabaseClient? get _supabaseClient =>
      _supabaseClientOverride ?? SupabaseConfig.client;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  String? get uid {
    if (useSupabase) {
      try {
        return _supabaseClient?.auth.currentUser?.id;
      } catch (_) {
        return null;
      }
    }
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  bool get isConfigured {
    if (useSupabase) return _supabaseClient != null;
    try {
      Firebase.app();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _ready() {
    if (useSupabase) {
      if (_supabaseClient == null) {
        throw StateError('Supabase yapılandırması eksik.');
      }
      if (uid == null) {
        throw StateError('Aktif Supabase oturumu bulunamadı.');
      }
      return;
    }
    if (!isConfigured) throw StateError('Firebase yapılandırması eksik.');
    if (uid == null) throw StateError('Aktif oturum bulunamadı.');
  }

  Future<ValetReservation> createReservation(
      ValetReservation reservation) async {
    _ready();
    if (reservation.fee < 0) throw StateError('Geçersiz vale ücreti.');
    if (useSupabase) {
      final client = _supabaseClient!;
      final activeUid = uid!;
      String? validatedVehicleId;
      final rawVehicleId = reservation.vehicleId.trim();
      if (rawVehicleId.isNotEmpty) {
        final vehicle = await client
            .from('vehicles')
            .select('id')
            .eq('id', rawVehicleId)
            .eq('owner_id', activeUid)
            .maybeSingle();
        if (vehicle == null) {
          throw StateError('Bu araca erişim yetkiniz yok.');
        }
        validatedVehicleId = rawVehicleId;
      }
      final inserted = await client
          .from('inspection_valet_requests')
          .insert(
            reservation.toSupabaseInspectionInsertMap(
              userId: activeUid,
              validatedVehicleId: validatedVehicleId,
            ),
          )
          .select()
          .single();
      return ValetReservation.fromSupabaseMap(inserted);
    }
    final ref = _db.collection('valetReservations').doc();
    final data = reservation.toFirestore()
      ..['userUid'] = uid
      ..['status'] = ValetStatus.awaitingAssignment.name;
    await ref.set(data);
    return ValetReservation.fromFirestore(await ref.get());
  }

  Stream<List<ValetReservation>> watchReservations() {
    if (useSupabase) {
      final client = _supabaseClient;
      final activeUid = uid;
      if (client == null || activeUid == null) {
        return Stream.value(const <ValetReservation>[]);
      }
      return client
          .from('inspection_valet_requests')
          .stream(primaryKey: ['id'])
          .eq('user_id', activeUid)
          .order('created_at', ascending: false)
          .map((rows) => rows.map(ValetReservation.fromSupabaseMap).toList());
    }
    if (!isConfigured || uid == null) return Stream.value(const []);
    return _db
        .collection('valetReservations')
        .where('userUid', isEqualTo: uid)
        .orderBy('scheduledAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ValetReservation.fromFirestore).toList());
  }

  Future<void> confirmPickup(String id,
      {required int mileage,
      required bool keyHandedOver,
      List<String> photos = const []}) async {
    _ready();
    if (useSupabase) {
      await _ownedSupabaseValetRequest(id, uid!);
      throw StateError(
        'Vale teslim alma onayı için sunucu RPC desteği henüz tanımlı değil.',
      );
    }
    final ref = _db.collection('valetReservations').doc(id);
    final doc = await ref.get();
    if (!doc.exists || doc.data()?['userUid'] != uid) {
      throw StateError('Bu rezervasyona erişim yetkiniz yok.');
    }
    await ref.update({
      'pickupMileage': mileage,
      'pickupPhotos': photos,
      'keyHandedOver': keyHandedOver,
      'customerConfirmed': true,
      'status': ValetStatus.pickedUp.name,
      'updatedAt': FieldValue.serverTimestamp()
    });
  }

  Future<void> confirmReturn(String id,
      {required int mileage, List<String> photos = const []}) async {
    _ready();
    if (useSupabase) {
      await _ownedSupabaseValetRequest(id, uid!);
      throw StateError(
        'Vale geri teslim onayı için sunucu RPC desteği henüz tanımlı değil.',
      );
    }
    final ref = _db.collection('valetReservations').doc(id);
    final doc = await ref.get();
    if (!doc.exists || doc.data()?['userUid'] != uid) {
      throw StateError('Bu rezervasyona erişim yetkiniz yok.');
    }
    await ref.update({
      'returnMileage': mileage,
      'returnPhotos': photos,
      'customerConfirmed': true,
      'status': ValetStatus.returned.name,
      'updatedAt': FieldValue.serverTimestamp()
    });
  }

  Future<void> createTransportRequest(TransportReservation reservation) async {
    _ready();
    if (reservation.estimatedFee < 0) {
      throw StateError('Geçersiz taşıma ücreti.');
    }
    if (useSupabase) {
      final client = _supabaseClient!;
      final activeUid = uid!;
      final rawValetId = reservation.valetReservationId.trim();
      if (rawValetId.isNotEmpty) {
        await _ownedSupabaseValetRequest(rawValetId, activeUid);
      }
      await client.from('towing_requests').insert(
            reservation.toSupabaseTowingInsertMap(userId: activeUid),
          );
      return;
    }
    await _db.collection('transportReservations').add({
      'userUid': uid,
      'valetReservationId': reservation.valetReservationId,
      'destinationAddress': reservation.destinationAddress,
      'scheduledAt': Timestamp.fromDate(reservation.scheduledAt),
      'estimatedFee': reservation.estimatedFee,
      'status': 'requested',
      'createdAt': FieldValue.serverTimestamp()
    });
  }

  Future<void> _ownedSupabaseValetRequest(String id, String activeUid) async {
    final row = await _supabaseClient!
        .from('inspection_valet_requests')
        .select('id')
        .eq('id', id)
        .eq('user_id', activeUid)
        .maybeSingle();
    if (row == null) {
      throw StateError('Bu rezervasyona erişim yetkiniz yok.');
    }
  }
}
